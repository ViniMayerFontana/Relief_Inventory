<?php

use App\Models\Category;
use App\Models\ItemType;
use App\Models\PackageType;
use App\Models\Unit;
use App\Models\Control\Warehouse;
use App\Services\Warehouses\WarehouseContext;
use Tests\SecondWarehouse;

// Integration: who may act, and in which warehouse — authentication, permission
// middleware on /json endpoints, warehouse context resolution (ResolveWarehouse)
// and the tab guard (GuardWarehouseTab) once more than one warehouse exists.

/** An item type to point new items at (self-contained, like ItemMoveTest's fixture). */
function warehouseAccessItemtype(): ItemType
{
    $category = Category::firstOrCreate(['name' => 'Access Cat']);
    $unit = Unit::first() ?? Unit::create(['abbreviation' => 'ea', 'name' => 'each-access', 'type' => 'each']);

    return ItemType::firstOrCreate(['name' => 'Access Type'], [
        'family' => '9201', 'variant' => '00', 'category_id' => $category->id,
        'unit_id' => $unit->id, 'active' => true,
    ]);
}

function warehouseAccessItemPayload(): array
{
    PackageType::firstOrCreate(['singular' => 'Each', 'plural' => 'Eaches'], ['singular' => 'Each', 'plural' => 'Eaches']);

    return ['itemtype_id' => warehouseAccessItemtype()->id, 'description' => 'Guard test item'];
}

test('unauthenticated requests are kept out of the JSON API', function () {
    $this->getJson('/json/items')->assertStatus(401);
    $this->postJson('/json/items', warehouseAccessItemPayload())->assertStatus(401);
});

test('a signed-in user without the permission is refused, and one with it gets through', function () {
    $this->actingAs(userWithPermissions('general-access'))->getJson('/json/items')->assertForbidden();

    $this->actingAs(userWithPermissions('manage-items'))->getJson('/json/items')
        ->assertOk()->assertJsonStructure(['records']);
});

test('a GET ?w= chooses the warehouse via cookie, and the context follows the selection', function () {
    $other = SecondWarehouse::make($this, ['display_name' => 'Elsewhere']);
    $user = userWithPermissions('general-access');

    // Choosing by ?w= sets the selector cookie and lands on the clean URL.
    $this->actingAs($user)->get('/dashboard?w='.$other->id)
        ->assertRedirect('/dashboard')
        ->assertCookie(WarehouseContext::SELECTOR_COOKIE);

    // The machine-surface prefix routes under the named warehouse: the context switches to it...
    $this->get('/w/'.$other->id.'/.well-known/ri-instance.json')->assertOk();
    expect(app(WarehouseContext::class)->current()->is($other))->toBeTrue();

    // ...and without any selection the default warehouse answers again.
    $this->get('/.well-known/ri-instance.json')->assertOk();
    expect(app(WarehouseContext::class)->current()->is(Warehouse::default()))->toBeTrue();
});

test('the tab guard refuses a request that names another warehouse', function () {
    SecondWarehouse::make($this, ['display_name' => 'Elsewhere']);
    $admin = userWithPermissions('manage-items');
    $defaultId = Warehouse::default()->id;

    // Mismatch (another warehouse's id on a mutating request) → 409, nothing created.
    $this->actingAs($admin)->postJson('/json/items', ['_w' => 'ZZZZZZZZ'] + warehouseAccessItemPayload())
        ->assertStatus(409)->assertJsonPath('warehouse_switched', true);
    // The right id passes.
    $this->actingAs($admin)->postJson('/json/items', ['_w' => $defaultId] + warehouseAccessItemPayload())
        ->assertStatus(201);
});

test('while several warehouses exist, unnamed mutating and Inertia requests fail closed', function () {
    SecondWarehouse::make($this, ['display_name' => 'Elsewhere']);
    $admin = userWithPermissions('manage-items');

    // A POST that names no warehouse is refused...
    $this->actingAs($admin)->postJson('/json/items', warehouseAccessItemPayload())->assertStatus(409);
    // ...but a read-only GET without one is fine.
    $this->actingAs($admin)->getJson('/json/items')->assertOk();

    // An Inertia visit that names no warehouse is refused and pointed at the switch screen
    // (Inertia::location, not a redirect).
    $response = $this->actingAs($admin)->get('/dashboard', ['X-Inertia' => 'true']);
    expect($response->status())->toBe(409)
        ->and($response->headers->get('X-Inertia-Location'))->toContain('/warehouse-switched');
});
