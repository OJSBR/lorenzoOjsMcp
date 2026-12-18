<?php

/**
 * @file plugins/generic/lorenzoOjsMcp/tests/LegacyImportTest.php
 *
 * Copyright (c) 2026 OJSBR (https://ojsbr.com)
 * Distributed under the GNU GPL v3. For full terms see the file docs/COPYING.
 *
 * @class LegacyImportTest
 *
 * @brief Upgrading from the plugin's former name (ojsbrMcp): its tables, with their rows, and its
 *  settings pass to Lorenzo OJS MCP, and the old plugin is turned off. Needs the plugin's tables
 *  (tests/ci/setup.php install) and a journal; leaves the database as it found it. plugin_settings
 *  has a foreign key to the journals, so the settings written here belong to a real journal, under
 *  names no code reads.
 */

namespace APP\plugins\generic\lorenzoOjsMcp\tests;

use APP\plugins\generic\lorenzoOjsMcp\classes\migration\SchemaMigration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use PHPUnit\Framework\Attributes\CoversClass;
use PKP\tests\PKPTestCase;

#[CoversClass(SchemaMigration::class)]
class LegacyImportTest extends PKPTestCase
{
    /** Setting names only this test writes. */
    protected const COPIED = 'legacyImportTestCopied';
    protected const KEPT = 'legacyImportTestKept';

    protected int $contextId;

    /** The legacy "enabled" flag of the journal before the test (null: none). */
    protected ?string $legacyEnabled;

    protected function setUp(): void
    {
        parent::setUp();
        if (!SchemaMigration::installed()) {
            $this->markTestSkipped('The tables of the plugin are not installed.');
        }
        $contextId = DB::table('journals')->min('journal_id');
        if ($contextId === null) {
            $this->markTestSkipped('No journal.');
        }
        $this->contextId = (int) $contextId;
        $this->legacyEnabled = $this->legacy()->where('setting_name', 'enabled')->value('setting_value');
    }

    protected function tearDown(): void
    {
        if (isset($this->contextId)) {
            foreach (SchemaMigration::LEGACY_TABLES as $table => $legacy) {
                if (Schema::hasTable($legacy) && !Schema::hasTable($table)) {
                    Schema::rename($legacy, $table);
                }
            }
            DB::table('plugin_settings')
                ->whereIn('plugin_name', [SchemaMigration::PLUGIN_NAME, SchemaMigration::LEGACY_PLUGIN_NAME])
                ->where('context_id', $this->contextId)
                ->whereIn('setting_name', [self::COPIED, self::KEPT])
                ->delete();
            if ($this->legacyEnabled === null) {
                $this->legacy()->where('setting_name', 'enabled')->delete();
            } else {
                $this->legacy()->where('setting_name', 'enabled')->update(['setting_value' => $this->legacyEnabled]);
            }
        }
        parent::tearDown();
    }

    public function testTablesRowsAndSettingsOfOjsbrMcpPassToTheNewName(): void
    {
        $credentials = DB::table(SchemaMigration::TABLE_CREDENTIALS)->count();
        $audit = DB::table(SchemaMigration::TABLE_AUDIT)->count();

        // An OJS with ojsbrMcp: its tables and settings under the former names.
        foreach (SchemaMigration::LEGACY_TABLES as $table => $legacy) {
            Schema::rename($table, $legacy);
        }
        $this->legacy()->where('setting_name', 'enabled')->delete();
        foreach (['enabled' => '1', self::COPIED => 'from ojsbrMcp', self::KEPT => 'from ojsbrMcp'] as $name => $value) {
            $this->insertSetting(SchemaMigration::LEGACY_PLUGIN_NAME, $name, $value);
        }
        // A setting already saved under the new name wins.
        $this->insertSetting(SchemaMigration::PLUGIN_NAME, self::KEPT, 'already new');
        $this->assertFalse(SchemaMigration::installed());

        (new SchemaMigration())->up();

        $this->assertTrue(SchemaMigration::installed());
        foreach (SchemaMigration::LEGACY_TABLES as $legacy) {
            $this->assertFalse(Schema::hasTable($legacy), $legacy);
        }
        $this->assertSame($credentials, DB::table(SchemaMigration::TABLE_CREDENTIALS)->count());
        $this->assertSame($audit, DB::table(SchemaMigration::TABLE_AUDIT)->count());

        $settings = DB::table('plugin_settings')
            ->where('plugin_name', SchemaMigration::PLUGIN_NAME)
            ->where('context_id', $this->contextId)
            ->pluck('setting_value', 'setting_name')
            ->all();
        $this->assertSame('from ojsbrMcp', $settings[self::COPIED] ?? null);
        $this->assertSame('already new', $settings[self::KEPT] ?? null);
        $this->assertSame('0', $this->legacy()->where('setting_name', 'enabled')->value('setting_value'));
    }

    public function testNothingHappensWithoutOjsbrMcp(): void
    {
        $before = DB::table('plugin_settings')->where('plugin_name', SchemaMigration::PLUGIN_NAME)->count();
        (new SchemaMigration())->importLegacy();
        $this->assertTrue(SchemaMigration::installed());
        $this->assertSame($before, DB::table('plugin_settings')->where('plugin_name', SchemaMigration::PLUGIN_NAME)->count());
    }

    protected function legacy(): \Illuminate\Database\Query\Builder
    {
        return DB::table('plugin_settings')
            ->where('plugin_name', SchemaMigration::LEGACY_PLUGIN_NAME)
            ->where('context_id', $this->contextId);
    }

    protected function insertSetting(string $plugin, string $name, string $value): void
    {
        DB::table('plugin_settings')->insert([
            'plugin_name' => $plugin,
            'context_id' => $this->contextId,
            'setting_name' => $name,
            'setting_value' => $value,
            'setting_type' => 'string',
        ]);
    }
}
