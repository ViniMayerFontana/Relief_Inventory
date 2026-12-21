<?php

// This file is part of the Relief Inventory Project (https://reliefinventory.app)
// Licensed under the GNU GPL v. 3. See LICENSE.md for details

use Illuminate\Database\Migrations\Migration;

/**
 * LEGACY NAME STUB — intentionally a no-op.
 *
 * The original English seed (extra default ordering units: case/bag/pallet/jug)
 * was renamed to database/migrations/disabled_en/backup_en_add_more_default_ordering_units.php
 * during the 2026-11-19 pt-BR rework and replaced by
 * 2026_11_19_000003_seed_ordering_units_extra_pt_br.php. A migration's filename is
 * its identity in the `migrations` table: databases that had already applied the
 * English version (and every backup made from them) still list this name, and
 * `migrate:check-downgrade` (run by the Docker entrypoint) would refuse to start,
 * reporting a bogus "newer version" downgrade.
 *
 * Keeping the name as a no-op stub makes those databases start again (the row is
 * already applied, so the migrator skips it) while fresh installs seed the pt-BR
 * units via 2026_11_19_000003. Never delete or rename this file again.
 */
return new class extends Migration
{
    public function up(): void
    {
        // Superseded by 2026_11_19_000003_seed_ordering_units_extra_pt_br.php.
    }

    public function down(): void
    {
        // The pt-BR replacement owns the data; nothing to undo here.
    }
};
