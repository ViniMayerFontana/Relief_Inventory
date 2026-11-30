<?php

use App\Models\Category;
use App\Models\Item;
use App\Models\ItemLedger;
use App\Models\ItemType;
use App\Models\PackageType;
use App\Models\Person;
use App\Models\Unit;
use App\Models\Transaction;

// Integration: the inventory flow end to end — quick-add an item (ItemController@store),
// list it (ItemController@index), put stock on it through a real order ledger
// (Transaction + ItemLedger) and read what a move would touch (ItemController@moveImpact).

/** An item created through the real quick-add endpoint. */
function inventoryFlowItem(array $over = []): Item
{
    $category = Category::firstOrCreate(['name' => 'Flow Cat']);
    $unit = Unit::first() ?? Unit::create(['abbreviation' => 'ea', 'name' => 'each-flow', 'type' => 'each']);
    PackageType::firstOrCreate(['singular' => 'Each', 'plural' => 'Eaches'], ['singular' => 'Each', 'plural' => 'Eaches']);
    $type = ItemType::create([
        'family' => '9301', 'variant' => '00', 'category_id' => $category->id,
        'unit_id' => $unit->id, 'name' => 'Flow Type', 'active' => true,
    ]);

    $response = test()->actingAs(userWithPermissions('manage-items'))
        ->postJson('/json/items', $over + ['itemtype_id' => $type->id, 'description' => 'Flow item'])->assertStatus(201);

    return Item::findOrFail($response->json('record.id'));
}

test('quick-add creates an item with sensible defaults and index lists it', function () {
    $item = inventoryFlowItem(['description' => 'Blankets']);

    expect($item->description)->toBe('Blankets')
        ->and($item->active)->toBeTrue()
        ->and($item->size)->toBe('1.00')
        ->and($item->itemtype_id)->toBe(ItemType::where('name', 'Flow Type')->first()->id);

    $records = $this->actingAs(userWithPermissions('manage-items'))->getJson('/json/items')
        ->assertOk()->json('records');
    expect(collect($records)->pluck('id'))->toContain($item->id);
});

test('quick-add validates the payload and the catalog gate holds', function () {
    // No permission, no creation.
    $this->actingAs(userWithPermissions('general-access'))->postJson('/json/items', ['description' => 'x'])
        ->assertForbidden();
    // Bad payloads are rejected with no row.
    $this->actingAs(userWithPermissions('manage-items'))->postJson('/json/items', ['itemtype_id' => 999999, 'description' => 'x'])
        ->assertStatus(422);
    $this->actingAs(userWithPermissions('manage-items'))->postJson('/json/items', ['itemtype_id' => ItemType::min('id')])
        ->assertStatus(422)->assertJsonValidationErrors('description');
    expect(Item::count())->toBe(0);
});

test('stock arrives through a real order ledger and moveImpact counts it', function () {
    $item = inventoryFlowItem();
    $partner = Person::create(['organization' => 'Flow Partner']);
    $order = Transaction::create([
        'type' => 'order', 'person_id' => $partner->id,
        'status_id' => Transaction::statusId(Transaction::STATUS_NEW_ORDER), 'order_date' => '2026-11-29',
    ]);
    $order->itemLedgers()->create([
        'item_id' => $item->id, 'qty_subtracted' => 5, 'disposition' => 'usable',
    ]);

    $impact = $this->actingAs(userWithPermissions('admin-system'))
        ->getJson("/json/items/{$item->id}/move-impact")->assertOk()->json();

    expect($impact['ledger_rows'])->toBe(1)
        ->and($impact['item']['id'])->toBe($item->id)
        ->and($impact['item']['description'])->toBe('Flow item');
});

test('re-pointing an item to another ACS # needs admin-system and moves its ledger with it', function () {
    $item = inventoryFlowItem();
    $partner = Person::create(['organization' => 'Flow Partner']);
    $order = Transaction::create([
        'type' => 'order', 'person_id' => $partner->id,
        'status_id' => Transaction::statusId(Transaction::STATUS_NEW_ORDER), 'order_date' => '2026-11-29',
    ]);
    $order->itemLedgers()->create(['item_id' => $item->id, 'qty_subtracted' => 2, 'disposition' => 'usable']);
    $other = ItemType::create([
        'family' => '9302', 'variant' => '00', 'category_id' => $item->itemtype->category_id,
        'unit_id' => $item->itemtype->unit_id, 'name' => 'Flow Type B', 'active' => true,
    ]);

    // manage-items alone is not enough for a retroactive move.
    $this->actingAs(userWithPermissions('manage-items'))
        ->postJson("/json/items/{$item->id}/move", ['itemtype_id' => $other->id])->assertForbidden();

    $this->actingAs(userWithPermissions('admin-system'))
        ->postJson("/json/items/{$item->id}/move", ['itemtype_id' => $other->id])->assertOk();

    expect($item->fresh()->itemtype_id)->toBe($other->id)
        // The ledger (and so the stock history) followed the item.
        ->and(ItemLedger::where('item_id', $item->id)->count())->toBe(1);
});
