<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- Setup/TrainingProducts.vue

	Setup > Training Warehouse > Scan Training Products (TrainingProductController, manage-training): the trainer scans
	the real goods that start out "already in the warehouse" — Stations 3–5 (sorting area, table-spot trays, loads to
	ship) — one unit per scan. Receiving's goods are the trainer's own and are not scanned. A barcode the catalog already knows just counts; an
	unknown one opens the shared Add New Item box (NewItemModal) and counts once saved. The list is not stock —
	Prepare Training spreads it over the stations (App\Services\TrainingPreparer) and the progress line shows how
	many items that needs. The scan bar keeps focus (see SCANNING_INTERFACE_NOTES.md).
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import NewItemModal from '@/Components/NewItemModal.vue';
import ScanButton from '@/Components/ScanButton.vue';
import SearchSelect from '@/Components/SearchSelect.vue';
import { Head, Link } from '@inertiajs/vue3';
import { ref, computed, nextTick, onMounted, onBeforeUnmount } from 'vue';
import axios from 'axios';
import {
    playScanCarton,
    playScanError,
    playScanMatched,
    playScanUnknown,
    scanSoundsEnabled,
    setScanSoundsEnabled,
} from '@/scanSounds';
import { t } from '@/i18n';

defineProps({
    breadcrumb: { type: Array },
});

const STATION_NAMES = computed(() => ({
    1: t('Commons.text.receiving'),
    2: t('Commons.text.sorting_2'),
    3: t('Commons.text.inventory'),
    4: t('Commons.text.picking'),
    5: t('Commons.text.shipping'),
    6: t('Pages.Setup.text.delivery_ordering'),
}));

const data = ref(null);
const error = ref(null);
const scanText = ref('');
const scanInput = ref(null);
const scanMessage = ref(null);
const busy = ref(false);
const sounds = ref(scanSoundsEnabled());
const lastId = ref(null);
const modalInit = ref(null);
const manual = ref({ item_id: null, qty: 1 });
const manualSelect = ref(null);
const confirmingClear = ref(false);

const plan = computed(() => data.value?.plan);
const percent = computed(() =>
    plan.value ? Math.min(100, Math.round((data.value.units / plan.value.target) * 100)) : 0,
);

async function load() {
    try {
        data.value = (await axios.get('/json/training/products')).data;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.could_not_load_the_2');
    }
}

function focusScan() {
    nextTick(() => scanInput.value?.focus());
}

// After any click, put focus back on the scan bar — unless they are typing in a field or the Add New Item box is open.
function onPageClick() {
    setTimeout(() => {
        if (modalInit.value) return;
        const el = document.activeElement;
        if (el === scanInput.value || ['INPUT', 'TEXTAREA', 'SELECT'].includes(el?.tagName)) return;
        scanInput.value?.focus();
    }, 0);
}

function counted(name, added, total) {
    scanMessage.value = {
        ok: true,
        text: `Counted ${name}${added > 1 ? ' (+' + added + ')' : ''} — ${total} scanned.`,
    };
}

async function submitScan() {
    const code = scanText.value.trim();
    scanText.value = '';
    if (!code || busy.value) return;
    error.value = null;
    busy.value = true;
    try {
        const response = (await axios.post('/json/training/products/scan', { code })).data;
        const scan = response.scan;
        if (scan.status === 'matched') {
            data.value = response;
            lastId.value = response.product_id;
            const record = response.records.find((r) => r.id === response.product_id);
            counted(record?.name || 'item', scan.qty || 1, record?.qty);
            scan.kind === 'carton' ? playScanCarton() : playScanMatched();
        } else if (scan.kind === 'carton') {
            playScanUnknown();
            scanMessage.value = { ok: false, text: t('Pages.Setup.text.that_is_a_case') };
        } else {
            playScanUnknown();
            scanMessage.value = { ok: false, text: t('Pages.Setup.text.new_barcode_add_the') };
            modalInit.value = { scan: { code: scan.code, online: scan.online, suggestion: scan.suggestion } };
        }
    } catch (e) {
        playScanError();
        scanMessage.value = { ok: false, text: e.response?.data?.message || t('Pages.Setup.text.could_not_look_up') };
    } finally {
        busy.value = false;
        if (!modalInit.value) focusScan();
    }
}

async function addItem(itemId, qty) {
    const response = (await axios.post('/json/training/products', { item_id: itemId, qty })).data;
    data.value = response;
    lastId.value = response.product_id;
    const record = response.records.find((r) => r.id === response.product_id);
    counted(record?.name || 'item', qty, record?.qty);
}

async function onItemSaved(item) {
    modalInit.value = null;
    try {
        await addItem(item.id, 1);
        playScanMatched();
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.the_item_was_added');
    }
    focusScan();
}

function onModalClose() {
    modalInit.value = null;
    scanMessage.value = null;
    focusScan();
}

async function addManual() {
    if (!manual.value.item_id) return;
    error.value = null;
    try {
        await addItem(manual.value.item_id, Math.max(1, parseInt(manual.value.qty, 10) || 1));
        manual.value = { item_id: null, qty: 1 };
        manualSelect.value?.clearSelection?.();
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.could_not_add_that');
    }
    focusScan();
}

async function setQty(record, value) {
    const qty = Math.max(0, parseInt(value, 10) || 0);
    if (qty === record.qty) return;
    error.value = null;
    try {
        data.value = (await axios.patch('/json/training/products/' + record.id, { qty })).data;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.could_not_change_that');
    }
}

async function remove(record) {
    error.value = null;
    try {
        data.value = (await axios.delete('/json/training/products/' + record.id)).data;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.could_not_remove_that');
    }
    focusScan();
}

async function clearAll() {
    if (!confirmingClear.value) {
        confirmingClear.value = true;
        return;
    }
    confirmingClear.value = false;
    try {
        data.value = (await axios.delete('/json/training/products')).data;
        scanMessage.value = null;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.Setup.text.could_not_clear_the');
    }
    focusScan();
}

function toggleSounds() {
    sounds.value = !sounds.value;
    setScanSoundsEnabled(sounds.value);
    if (sounds.value) playScanMatched();
    focusScan();
}

onMounted(async () => {
    await load();
    focusScan();
    document.addEventListener('click', onPageClick);
});
onBeforeUnmount(() => document.removeEventListener('click', onPageClick));
</script>

<template>
    <Head :title="$t('Pages.Setup.title.scan_training_products')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <div class="flex flex-wrap items-center justify-between gap-2">
                <h1 class="text-2xl font-bold">{{ $t('Pages.Setup.heading.scan_training_products', {}) }}</h1>
                <Link href="/setup/training" class="ri_formbutton">{{
                    $t('Pages.Setup.link.back_to_training_warehouse', {})
                }}</Link>
            </div>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <p v-if="!data && !error" class="text-gray-500">{{ $t('Commons.button.loading', {}) }}</p>

            <template v-if="data">
                <!-- ======================= PROGRESS ======================= -->
                <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                    <p class="text-sm text-gray-700">
                        {{ $t('Pages.Setup.text.scan_the_goods_that', {}) }}
                        <strong>{{ plan.min_products }} {{ $t('Commons.text.different_products') }}</strong
                        >. Goods for Receiving are not scanned here: put them out yourself, and the teams receive and
                        sort them. Prepare Training decides which scanned items go where, and the setup packet tells you
                        where to put each one. Items scanned here are not stock until Prepare Training.
                    </p>
                    <div class="flex flex-wrap items-baseline gap-x-6 gap-y-1">
                        <div>
                            <span class="text-3xl font-bold">{{ data.units }}</span>
                            <span class="text-gray-600">of {{ plan.target }} items</span>
                        </div>
                        <div>
                            <span class="text-3xl font-bold">{{ data.distinct }}</span>
                            <span class="text-gray-600"
                                >of {{ plan.min_products }} {{ $t('Commons.text.different_products') }}</span
                            >
                        </div>
                    </div>
                    <div class="h-3 rounded bg-gray-200">
                        <div
                            class="h-3 rounded"
                            :class="data.units >= plan.target ? 'bg-green-600' : 'bg-blue-600'"
                            :style="{ width: percent + '%' }"
                        ></div>
                    </div>
                    <table class="ri_datatable w-full text-sm" border="1">
                        <thead>
                            <tr>
                                <th>{{ $t('Commons.text.station', {}) }}</th>
                                <th>{{ $t('Commons.text.items_needed', {}) }}</th>
                            </tr>
                        </thead>
                        <tbody>
                            <tr v-for="(n, station) in plan.stations" :key="station">
                                <td>{{ station }} {{ STATION_NAMES[station] }}</td>
                                <td>{{ n }}</td>
                            </tr>
                        </tbody>
                    </table>
                    <p class="text-xs text-gray-500">
                        {{ $t('Pages.Setup.text.prepare_training_needs_at') }} {{ plan.target }}
                        {{ $t('Pages.Setup.text.items_scanning_more_is') }}
                    </p>
                </section>

                <!-- ======================= SCAN ======================= -->
                <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                    <div class="flex flex-wrap items-center gap-2">
                        <input
                            ref="scanInput"
                            v-model="scanText"
                            type="text"
                            autocomplete="off"
                            inputmode="numeric"
                            class="ri_forminput min-w-[14rem] flex-1 text-lg"
                            :placeholder="$t('Pages.Setup.placeholder.scan_an_item_s')"
                            @keydown.enter.prevent="submitScan"
                        />
                        <button type="button" class="ri_defaultbutton" :disabled="busy" @click="submitScan">
                            {{ $t('Commons.button.count', {}) }}
                        </button>
                        <ScanButton :target="() => scanInput" />
                        <button
                            type="button"
                            class="ri_formbutton"
                            :title="sounds ? 'Scan sounds on. Click to mute.' : 'Scan sounds off. Click to turn on.'"
                            @click="toggleSounds"
                        >
                            {{ sounds ? '🔊' : '🔇' }}
                        </button>
                    </div>
                    <p
                        v-if="scanMessage"
                        :class="scanMessage.ok ? 'font-semibold text-green-700' : 'font-semibold text-amber-700'"
                    >
                        {{ scanMessage.text }}
                    </p>

                    <details class="text-sm">
                        <summary class="cursor-pointer text-gray-700">
                            {{ $t('Pages.Setup.text.add_by_hand_no', {}) }}
                        </summary>
                        <div class="mt-2 flex flex-wrap items-center gap-2">
                            <div class="min-w-[16rem] flex-1">
                                <SearchSelect
                                    ref="manualSelect"
                                    v-model="manual.item_id"
                                    optionsource="/json/items"
                                    display="name"
                                    :searchfields="['name', 'upc']"
                                    :placeholder="$t('Commons.placeholder.search_items')"
                                />
                            </div>
                            <input v-model="manual.qty" type="number" min="1" class="ri_forminput w-20" />
                            <button
                                type="button"
                                class="ri_defaultbutton"
                                :disabled="!manual.item_id"
                                @click="addManual"
                            >
                                {{ $t('Commons.button.add', {}) }}
                            </button>
                        </div>
                    </details>
                </section>

                <!-- ======================= LIST ======================= -->
                <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                    <div class="flex flex-wrap items-center justify-between gap-2">
                        <h2 class="text-lg font-semibold">{{ $t('Commons.heading.scanned_products', {}) }}</h2>
                        <div v-if="data.records.length" class="flex items-center gap-2">
                            <button
                                type="button"
                                class="ri_formbutton"
                                :class="{ 'text-red-700': confirmingClear }"
                                @click="clearAll"
                            >
                                {{
                                    confirmingClear
                                        ? $t('Pages.Setup.button.confirm_clear_the_whole')
                                        : $t('Commons.button.clear_list')
                                }}
                            </button>
                            <button
                                v-if="confirmingClear"
                                type="button"
                                class="text-sm underline"
                                @click="confirmingClear = false"
                            >
                                {{ $t('Commons.button.cancel', {}) }}
                            </button>
                        </div>
                    </div>
                    <p v-if="!data.records.length" class="text-sm text-gray-400">
                        {{ $t('Pages.Setup.text.nothing_scanned_yet', {}) }}
                    </p>
                    <table v-else class="ri_datatable w-full text-sm" border="1">
                        <thead>
                            <tr>
                                <th>{{ $t('Commons.text.product', {}) }}</th>
                                <th>{{ $t('Pages.Setup.text.acs_item_type', {}) }}</th>
                                <th>{{ $t('Commons.placeholder.upc', {}) }}</th>
                                <th>{{ $t('Commons.button.count', {}) }}</th>
                                <th></th>
                            </tr>
                        </thead>
                        <tbody>
                            <tr v-for="r in data.records" :key="r.id" :class="{ 'bg-green-50': r.id === lastId }">
                                <td>{{ r.name }}</td>
                                <td>{{ r.number }} {{ r.type }}</td>
                                <td class="font-mono text-xs">{{ r.upc }}</td>
                                <td>
                                    <input
                                        type="number"
                                        min="0"
                                        :value="r.qty"
                                        class="ri_forminput w-20"
                                        @change="setQty(r, $event.target.value)"
                                    />
                                </td>
                                <td>
                                    <button type="button" class="text-sm underline" @click="remove(r)">
                                        {{ $t('Commons.button.remove', {}) }}
                                    </button>
                                </td>
                            </tr>
                        </tbody>
                    </table>
                    <p class="text-xs text-gray-500">
                        {{ $t('Pages.Setup.text.removing_a_product_here', {}) }}
                    </p>
                </section>
            </template>
        </div>

        <NewItemModal
            v-if="modalInit"
            :initial="modalInit"
            :allow-carton="false"
            @saved="onItemSaved"
            @close="onModalClose"
        />
    </AuthenticatedLayout>
</template>
