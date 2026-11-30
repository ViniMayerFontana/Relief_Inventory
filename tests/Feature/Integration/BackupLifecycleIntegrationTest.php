<?php

use App\Models\Backup;
use App\Services\BackupService;
use Illuminate\Support\Facades\Process;
use Illuminate\Support\Facades\Storage;

// Integration: the backup lifecycle through its HTTP endpoints (BackupController),
// with every zip artifact confined to a fake disk — nothing is ever written to the
// real backups/ directory. Process::fake() keeps the detached runner from starting.

beforeEach(function () {
    // A fake local disk holds every backup artifact the endpoints touch.
    Storage::fake('backups');
    config([
        'backup.dir' => Storage::disk('backups')->path(''),
    ]);
});

test('listing backups reports the schedule and never touches the real backup directory', function () {
    $this->actingAs(userWithPermissions('manage-backups'))->getJson('/json/backups')
        ->assertOk()
        ->assertJsonStructure(['records', 'keep_days', 'schedule'])
        ->assertJsonPath('schedule.timezone', config('app.timezone'));

    expect(Backup::count())->toBe(0)
        ->and(Storage::disk('backups')->allFiles())->toBe([]);
});

test('starting a backup queues it, records who asked, and blocks a second one', function () {
    Process::fake();
    $admin = userWithPermissions('manage-backups');

    $started = $this->actingAs($admin)->postJson('/json/backups', ['scope' => 'database'])->assertStatus(202);
    expect($started->json('record.status'))->toBe('queued')
        ->and($started->json('record.scope'))->toBe('database')
        ->and(Backup::first()->requested_by)->toBe($admin->id);

    // While one is queued/running, another start is refused.
    $this->actingAs($admin)->postJson('/json/backups', ['scope' => 'full'])->assertStatus(409);
    expect(Backup::count())->toBe(1);

    // The artifact path lives on the fake disk (storage/framework/testing), never the repo's backups/.
    expect(str_replace('\\', '/', app(BackupService::class)->dir()))->toContain('framework/testing');
});

test('only manage-backups holders reach the lifecycle endpoints', function () {
    $this->getJson('/json/backups')->assertStatus(401);
    $this->actingAs(userWithPermissions('general-access'))->getJson('/json/backups')->assertForbidden();
    $this->actingAs(userWithPermissions('general-access'))->postJson('/json/backups', ['scope' => 'database'])->assertForbidden();
});

test('a completed backup can be listed, downloaded and deleted on the fake disk', function () {
    $admin = userWithPermissions('manage-backups');

    $backup = Backup::create(['status' => 'complete', 'scope' => 'database', 'requested_by' => $admin->id]);
    $name = "relief-backup-20261129-000000-database-{$backup->id}.zip";
    $backup->update(['filename' => $name]);
    $path = $backup->path();                       // inside the fake disk (see beforeEach)
    @mkdir(dirname($path), 0770, true);
    file_put_contents($path, 'zip-bytes');

    $records = $this->actingAs($admin)->getJson('/json/backups')->assertOk()->json('records');
    expect(collect($records)->pluck('id'))->toContain($backup->id);

    // A running backup cannot be deleted...
    $backup->update(['status' => 'running']);
    $this->actingAs($admin)->deleteJson("/json/backups/{$backup->id}")->assertStatus(409);

    // ...a finished one is streamed and then removed with its file.
    $backup->update(['status' => 'complete']);
    $this->actingAs($admin)->get("/json/backups/{$backup->id}/download")
        ->assertOk()->assertDownload($name);
    expect(is_file($path))->toBeTrue();

    $this->actingAs($admin)->deleteJson("/json/backups/{$backup->id}")->assertOk();
    expect(Backup::find($backup->id))->toBeNull()
        ->and(is_file($path))->toBeFalse();
});
