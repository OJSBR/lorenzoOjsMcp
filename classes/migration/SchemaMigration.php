<?php

/**
 * @file plugins/generic/lorenzoOjsMcp/classes/migration/SchemaMigration.php
 *
 * Copyright (c) 2026 OJSBR (https://ojsbr.com)
 * Distributed under the GNU GPL v3. For full terms see the file docs/COPYING.
 *
 * @class SchemaMigration
 *
 * @brief The tables of the plugin: the credentials (only a SHA-256 hash of each token is kept),
 *  the journals each credential may use, and the audit log. The audit log has no foreign keys:
 *  it must outlive the credentials, users and journals it mentions.
 *
 *  The plugin was called ojsbrMcp before 5.3.0.0. On a site that had it, the first install (or
 *  enabling) of Lorenzo OJS MCP takes over its tables, with every credential and the whole audit
 *  log, and its settings (journals where it was on, rate limit...), and turns the old plugin off,
 *  so that only one plugin answers at /api/v1/mcp.
 */

namespace APP\plugins\generic\lorenzoOjsMcp\classes\migration;

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class SchemaMigration extends Migration
{
    public const TABLE_CREDENTIALS = 'lorenzo_ojs_mcp_credentials';
    public const TABLE_CREDENTIAL_CONTEXTS = 'lorenzo_ojs_mcp_credential_contexts';
    public const TABLE_AUDIT = 'lorenzo_ojs_mcp_audit';

    /** plugin_settings name of the plugin (lowercase class name, as OJS stores it). */
    public const PLUGIN_NAME = 'lorenzoojsmcpplugin';

    /** The former name of the plugin: its plugin_settings name and its tables. */
    public const LEGACY_PLUGIN_NAME = 'ojsbrmcpplugin';
    public const LEGACY_TABLES = [
        self::TABLE_CREDENTIALS => 'ojsbr_mcp_credentials',
        self::TABLE_CREDENTIAL_CONTEXTS => 'ojsbr_mcp_credential_contexts',
        self::TABLE_AUDIT => 'ojsbr_mcp_audit',
    ];

    /** The tables exist (a plugin folder copied by hand never ran the migration). */
    public static function installed(): bool
    {
        return Schema::hasTable(self::TABLE_CREDENTIALS)
            && Schema::hasTable(self::TABLE_CREDENTIAL_CONTEXTS)
            && Schema::hasTable(self::TABLE_AUDIT);
    }

    public function up(): void
    {
        $this->importLegacy();

        if (!Schema::hasTable(self::TABLE_CREDENTIALS)) {
            Schema::create(self::TABLE_CREDENTIALS, function (Blueprint $table) {
                $table->comment('Lorenzo OJS MCP: named credentials of AI agents, each bound to one OJS account.');
                $table->bigIncrements('credential_id');
                $table->bigInteger('user_id')->comment('The OJS account the credential acts as.');
                $table->string('name', 255);
                $table->char('token_hash', 64)->unique()->comment('SHA-256 of the token; the token itself is never stored.');
                $table->string('token_hint', 32)->comment('First and last characters of the token, to recognise it.');
                $table->text('tools')->comment('JSON array of the tool names the credential may use.');
                $table->boolean('confirm_writes')->default(true)->comment('Write tools need a second call with confirm=true.');
                $table->dateTime('expires_at')->nullable();
                $table->dateTime('created_at');
                $table->bigInteger('created_by');
                $table->dateTime('last_used_at')->nullable();
                $table->string('last_used_ip', 64)->nullable();
                $table->dateTime('revoked_at')->nullable();
                $table->bigInteger('revoked_by')->nullable();
                $table->index(['user_id'], 'lorenzo_ojs_mcp_credentials_user_id');
            });
        }

        if (!Schema::hasTable(self::TABLE_CREDENTIAL_CONTEXTS)) {
            Schema::create(self::TABLE_CREDENTIAL_CONTEXTS, function (Blueprint $table) {
                $table->comment('Lorenzo OJS MCP: the journals each credential may use.');
                $table->bigInteger('credential_id');
                $table->bigInteger('context_id');
                $table->primary(['credential_id', 'context_id']);
                $table->index(['context_id'], 'lorenzo_ojs_mcp_credential_contexts_context_id');
            });
        }

        if (!Schema::hasTable(self::TABLE_AUDIT)) {
            Schema::create(self::TABLE_AUDIT, function (Blueprint $table) {
                $table->comment('Lorenzo OJS MCP: every tool call, refused access and failure, and every change to a credential. Never holds tokens or editorial content.');
                $table->bigIncrements('audit_id');
                $table->dateTime('created_at');
                $table->bigInteger('credential_id')->nullable();
                $table->bigInteger('user_id')->nullable()->comment('Account bound to the credential.');
                $table->bigInteger('actor_id')->nullable()->comment('Manager who changed a credential (credential events).');
                $table->bigInteger('context_id')->nullable();
                $table->string('event', 32)->comment('tool, auth, credential.create, credential.revoke, credential.journal_removed');
                $table->string('tool', 64)->nullable();
                $table->bigInteger('submission_id')->nullable();
                $table->string('result', 16)->comment('success, preview, denied, error, invalid, unauthenticated, limited');
                $table->string('error_code', 64)->nullable();
                $table->string('message', 255)->nullable();
                $table->text('details')->nullable()->comment('JSON of identifiers and options only.');
                $table->string('ip', 64)->nullable();
                $table->string('user_agent', 255)->nullable();
                $table->integer('duration_ms')->nullable();
                $table->index(['context_id', 'created_at'], 'lorenzo_ojs_mcp_audit_context');
                $table->index(['credential_id', 'created_at'], 'lorenzo_ojs_mcp_audit_credential');
                $table->index(['created_at'], 'lorenzo_ojs_mcp_audit_created');
            });
        }
    }

    /**
     * Take over the tables and settings of the plugin's former name (ojsbrMcp), once: the tables
     * only while the new ones do not exist yet; a setting already saved under the new name wins.
     */
    public function importLegacy(): void
    {
        $tookTables = false;
        foreach (self::LEGACY_TABLES as $table => $legacy) {
            if (!Schema::hasTable($legacy)) {
                continue;
            }
            // New tables created empty before the old ones were taken over (the OJS installer
            // installs every plugin found in the folder) give way to the old ones.
            if (Schema::hasTable($table) && !DB::table($table)->exists() && DB::table($legacy)->exists()) {
                Schema::drop($table);
            }
            if (!Schema::hasTable($table)) {
                Schema::rename($legacy, $table);
                $tookTables = true;
            }
        }

        $legacySettings = DB::table('plugin_settings')->where('plugin_name', self::LEGACY_PLUGIN_NAME)->get();
        if ($legacySettings->isEmpty()) {
            return;
        }
        if ($tookTables) {
            foreach ($legacySettings as $row) {
                DB::table('plugin_settings')->insertOrIgnore([
                    'plugin_name' => self::PLUGIN_NAME,
                    'context_id' => $row->context_id,
                    'setting_name' => $row->setting_name,
                    'setting_value' => $row->setting_value,
                    'setting_type' => $row->setting_type,
                ]);
            }
        }
        DB::table('plugin_settings')
            ->where('plugin_name', self::LEGACY_PLUGIN_NAME)
            ->where('setting_name', 'enabled')
            ->update(['setting_value' => '0']);
    }

    public function down(): void
    {
        Schema::dropIfExists(self::TABLE_AUDIT);
        Schema::dropIfExists(self::TABLE_CREDENTIAL_CONTEXTS);
        Schema::dropIfExists(self::TABLE_CREDENTIALS);
    }
}
