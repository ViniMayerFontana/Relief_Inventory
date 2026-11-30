<?php

use App\Models\SetupState;
use App\Models\Status;

// Integration: instance health/setup surfaces — the first-run redirect (RedirectToSetup)
// and the signed-in shared lookups (StatusController at /json/statuses).

test('an unset instance sends page loads to the first-run wizard and refuses JSON/posts', function () {
    SetupState::current()->forceFill(['completed_at' => null])->save();

    // A safe GET is redirected to the wizard...
    $this->get('/dashboard')->assertRedirect(route('setup.show'));
    // ...but anything that could write is refused instead, so the open
    // registration form can't sneak an account in beside the wizard.
    $this->postJson('/json/items', ['description' => 'x'])->assertStatus(403);
    $this->getJson('/json/statuses')->assertStatus(403);
});

test('a set-up instance no longer redirects and statuses serve to any signed-in user', function () {
    // Pest's beforeEach marks setup complete; prove the flag really clears the guard.
    expect(SetupState::current()->completed_at)->not->toBeNull();

    Status::create(['name' => 'Requested']);
    $user = userWithPermissions('general-access');

    $this->actingAs($user)->get('/json/statuses')
        ->assertOk()
        ->assertJsonPath('records.0.name', 'Requested');
});

test('statuses need authentication', function () {
    $this->getJson('/json/statuses')->assertStatus(401);
});
