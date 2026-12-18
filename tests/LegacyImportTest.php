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
 *  (tests/ci/setup.php install); leaves the database as it found it.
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
    /** A context id no journal has, so the settings written here touch nothing real. */
    protected const CONTEXT_ID = 987654;

    protected function setUp(): void
    {
        parent::setUp();
        if (!SchemaMigration::installed()) {
            $this->markTestSkipped('The tables of the plugin are not installed.');
        }
    }

    protected function tearDown(): void
    {
        foreach (SchemaMigration::LEGACY_TABLES as $table => $legacy) {
            if (Schema::hasTable($legacy) && !Schema::hasTable($table)) {
                Schema::rename($legacy, $table);
            }
        }
        DB::table('plugin_settings')
            ->whereIn('plugin_name', [SchemaMigration::PLUGIN_NAME, SchemaMigration::LEGACY_PLUGIN_NAME])
            ->where('context_id', self::CONTEXT_ID)
            ->delete();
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
        foreach (['enabled' => ['1', 'bool'], 'allowEditors' => ['1', 'bool'], 'rateLimit' => ['30', 'int']] as $name => [$value, $type]) {
            DB::table('plugin_settings')->insert([
                'plugin_name' => SchemaMigration::LEGACY_PLUGIN_NAME,
                'context_id' => self::CONTEXT_ID,
                'setting_name' => $name,
                'setting_value' => $value,
                'setting_type' => $type,
            ]);
        }
        // A setting already saved under the new name wins.
        DB::table('plugin_settings')->insert([
            'plugin_name' => SchemaMigration::PLUGIN_NAME,
            'context_id' => self::CONTEXT_ID,
            'setting_name' => 'rateLimit',
            'setting_value' => '60',
            'setting_type' => 'int',
        ]);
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
            ->where('context_id', self::CONTEXT_ID)
            ->pluck('setting_value', 'setting_name')
            ->all();
        $this->assertSame('1', $settings['enabled']);
        $this->assertSame('1', $settings['allowEditors']);
        $this->assertSame('60', $settings['rateLimit']);

        $this->assertSame('0', DB::table('plugin_settings')
            ->where('plugin_name', SchemaMigration::LEGACY_PLUGIN_NAME)
            ->where('context_id', self::CONTEXT_ID)
            ->where('setting_name', 'enabled')
            ->value('setting_value'));
    }

    public function testNothingHappensWithoutOjsbrMcp(): void
    {
        (new SchemaMigration())->importLegacy();
        $this->assertTrue(SchemaMigration::installed());
        $this->assertFalse(DB::table('plugin_settings')->where('context_id', self::CONTEXT_ID)->exists());
    }
}
