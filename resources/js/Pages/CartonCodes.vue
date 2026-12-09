<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- CartonCodes.vue

	Carton Barcodes (/setup/carton-codes, manage-items) — review and remove the carton barcode -> item
	mappings sorters confirmed on the Sorting page ("New Carton Barcode"). A mapping is only ever
	created there; removing one here just means the next scan of that carton asks again. Panel-style
	page (see admin-page-style); data from GET /json/carton-codes, delete via DELETE /json/carton-codes/{id}.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import axios from 'axios';
import { computed, onMounted, ref } from 'vue';
import { t } from '@/i18n';

defineProps({ breadcrumb: { type: Array } });

const records = ref(null);
const total = ref(0);
const search = ref('');
const error = ref(null);
const notice = ref(null);
const confirmingId = ref(null);
const busyId = ref(null);

function displayCode(code) {
    return code.startsWith('00') ? code.slice(2) : code.startsWith('0') ? code.slice(1) : code;
}

function contents(record) {
    if (record.inner_packs && record.items_per_pack) {
        return record.inner_packs + ' × ' + record.items_per_pack + ' = ' + record.qty_per_carton;
    }
    return String(record.qty_per_carton);
}

function dateOf(value) {
    const date = new Date(value);
    return isNaN(date) ? '' : date.toLocaleDateString();
}

const filtered = computed(() => {
    const text = search.value.trim().toLowerCase();
    if (!text) return records.value || [];
    return (records.value || []).filter((record) =>
        [record.code, record.item?.name, record.item?.upc, record.entered_by_name].some(
            (field) => field && String(field).toLowerCase().includes(text),
        ),
    );
});

async function load() {
    try {
        const response = await axios.get('/json/carton-codes');
        records.value = response.data.records;
        total.value = response.data.total;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_load_the');
    }
}

async function remove(record) {
    error.value = null;
    notice.value = null;
    if (confirmingId.value !== record.id) {
        confirmingId.value = record.id; // first click arms it; the second removes
        return;
    }
    busyId.value = record.id;
    try {
        await axios.delete('/json/carton-codes/' + record.id);
        records.value = records.value.filter((entry) => entry.id !== record.id);
        total.value -= 1;
        notice.value = t('Pages.text.removed_carton_placeholder_its', { placeholder: displayCode(record.code) });
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_remove_that');
    } finally {
        busyId.value = null;
        confirmingId.value = null;
    }
}

onMounted(load);
</script>

<template>
    <Head :title="$t('Commons.title.carton_barcodes')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Commons.heading.carton_barcodes', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>

            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.confirmed_cartons', {}) }}</h2>

                <p v-if="records === null && !error" class="text-gray-500">
                    {{ $t('Pages.text.loading_carton_barcodes', {}) }}
                </p>

                <template v-else-if="records">
                    <label class="block text-sm">
                        <span class="text-gray-700">{{ $t('Commons.text.search', {}) }}</span>
                        <input
                            v-model="search"
                            type="text"
                            :placeholder="$t('Pages.placeholder.barcode_item_or_who')"
                            class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                        />
                    </label>

                    <p v-if="!records.length" class="text-gray-400">{{ $t('Pages.text.none_yet_they_are', {}) }}</p>
                    <p v-else-if="!filtered.length" class="text-gray-400">
                        {{ $t('Pages.text.no_carton_matches_that', {}) }}
                    </p>

                    <div v-else class="overflow-x-auto">
                        <table class="w-full text-left text-sm">
                            <thead class="border-b text-gray-600">
                                <tr>
                                    <th class="py-2 pr-3">{{ $t('Commons.text.carton_barcode', {}) }}</th>
                                    <th class="py-2 pr-3">{{ $t('Commons.text.contains', {}) }}</th>
                                    <th class="py-2 pr-3">{{ $t('Pages.text.items_per_carton', {}) }}</th>
                                    <th class="py-2 pr-3">{{ $t('Commons.text.added', {}) }}</th>
                                    <th class="py-2"></th>
                                </tr>
                            </thead>
                            <tbody>
                                <tr v-for="record in filtered" :key="record.id" class="border-b align-top">
                                    <td class="py-2 pr-3 font-mono">{{ displayCode(record.code) }}</td>
                                    <td class="py-2 pr-3">
                                        {{ record.item?.name }}
                                        <div v-if="record.item?.upc" class="font-mono text-xs text-gray-500">
                                            {{ record.item.upc }}
                                        </div>
                                    </td>
                                    <td class="py-2 pr-3">{{ contents(record) }}</td>
                                    <td class="py-2 pr-3 text-gray-600">
                                        {{ dateOf(record.created_at) }}
                                        <div v-if="record.entered_by_name" class="text-xs text-gray-500">
                                            {{ record.entered_by_name }}
                                        </div>
                                    </td>
                                    <td class="whitespace-nowrap py-2 text-right">
                                        <template v-if="confirmingId === record.id">
                                            <button
                                                type="button"
                                                :disabled="busyId === record.id"
                                                class="inline-flex items-center rounded-md bg-red-600 px-3 py-1.5 text-xs font-semibold uppercase tracking-widest text-white hover:bg-red-500"
                                                @click="remove(record)"
                                            >
                                                {{
                                                    busyId === record.id
                                                        ? $t('Commons.button.removing')
                                                        : $t('Commons.button.confirm_remove')
                                                }}
                                            </button>
                                            <button
                                                type="button"
                                                class="ml-2 text-xs text-gray-600 underline"
                                                @click="confirmingId = null"
                                            >
                                                {{ $t('Commons.button.cancel', {}) }}
                                            </button>
                                        </template>
                                        <button
                                            v-else
                                            type="button"
                                            class="inline-flex items-center rounded-md bg-amber-600 px-3 py-1.5 text-xs font-semibold uppercase tracking-widest text-white hover:bg-amber-500"
                                            @click="remove(record)"
                                        >
                                            {{ $t('Commons.button.remove', {}) }}
                                        </button>
                                    </td>
                                </tr>
                            </tbody>
                        </table>
                    </div>

                    <p v-if="total > records.length" class="text-xs text-gray-500">
                        Showing the newest {{ records.length }} of {{ total }}.
                    </p>
                </template>

                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.removing_a_carton_barcode', {}) }}
                </p>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
