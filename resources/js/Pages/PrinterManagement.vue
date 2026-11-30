<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- PrinterManagement.vue

	Every printer on every print server at a glance (permission: manage-devices): live
	status (idle / printing / error / offline / unavailable) and how many jobs are waiting,
	with a Clear Queue action for people who also hold manage-print-queue, and the order
	printers appear in Print menus — set by dragging a printer within its site (or with the
	up/down buttons, for keyboards and touch), saved as sort_order. Also holds the label size
	settings (pallet and inventory labels) (LabelSetting; PrinterAdminController::saveLabelSettings). A "Print a PDF"
	card (manage-print-queue) uploads any PDF to a chosen printer (PrintController::storeUpload). Printers are set up
	(name, site, paper, on/off) on the R Station Devices page. Server half:
	PrinterAdminController::overview/reorder.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import axios from 'axios';
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { t } from '@/i18n';

defineProps({
    breadcrumb: {
        type: Array,
    },
    canClearQueue: {
        type: Boolean,
        default: false,
    },
    canUploadPdf: {
        type: Boolean,
        default: false,
    },
});

const REFRESH_MS = 5000;

const printers = ref([]);
const error = ref('');
const notice = ref('');
const dragging = ref(null); // printer id being dragged
const dragOver = ref(null); // printer id it is hovering over
const confirmingClear = ref(null);
const labelSettings = ref(null); // { pallet_label_media, options: [{ key, label }] }, loaded once so the 5 s refresh can't undo a pick
const savingLabelSize = ref(false);

// "Print a PDF": upload any PDF to one of the printers. It prints at its own page size, so the paper has to match.
const pdfFile = ref(null);
const pdfPrinterId = ref('');
const pdfCopies = ref(1);
const pdfInput = ref(null);
const sendingPdf = ref(false);
let timer = null;

// Printers grouped by site, in the order the server sent them (site, then sort_order).
const groups = computed(() => {
    const map = new Map();
    for (const printer of printers.value) {
        const key = printer.site_id ?? t('Commons.text.none_2');
        if (!map.has(key)) map.set(key, { key, site: printer.site || t('Pages.text.no_site_assigned'), printers: [] });
        map.get(key).printers.push(printer);
    }
    return [...map.values()];
});

async function load() {
    if (dragging.value !== null) return; // don't pull the list out from under a drag
    try {
        const { data } = await axios.get('/json/printer-overview');
        printers.value = data.printers;
        if (!labelSettings.value) labelSettings.value = data.label_settings;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_load_the_5');
    }
}

function dot(printer) {
    if (printer.status === 'idle' || printer.status === 'printing') return 'bg-green-500';
    if (printer.status === 'error') return 'bg-red-500';
    return 'bg-amber-500';
}

function statusText(printer) {
    if (printer.status === 'unavailable') return printer.status_message || 'unavailable';
    return printer.status_message ? `${printer.status}: ${printer.status_message}` : printer.status;
}

// ---- Ordering ----
async function saveOrder(group, ids) {
    error.value = '';
    notice.value = '';
    try {
        await axios.post('/json/printers/reorder', { ids });
        notice.value = t('Pages.text.saved_the_order_for', { p0: group.site });
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_save_the_5');
    }
    dragging.value = null;
    dragOver.value = null;
    await load();
}

function moveWithin(group, printer, delta) {
    const ids = group.printers.map((p) => p.id);
    const from = ids.indexOf(printer.id);
    const to = from + delta;
    if (to < 0 || to >= ids.length) return;
    ids.splice(to, 0, ids.splice(from, 1)[0]);
    saveOrder(group, ids);
}

function onDragStart(event, printer) {
    dragging.value = printer.id;
    event.dataTransfer.effectAllowed = 'move';
    event.dataTransfer.setData('text/plain', String(printer.id)); // Firefox needs data to start a drag
}

function onDrop(group, target) {
    const ids = group.printers.map((p) => p.id);
    const from = ids.indexOf(dragging.value);
    const to = ids.indexOf(target.id);
    if (from === -1 || to === -1 || from === to) {
        dragging.value = dragOver.value = null;
        return;
    }
    ids.splice(to, 0, ids.splice(from, 1)[0]);
    saveOrder(group, ids);
}

function onDragEnd() {
    dragging.value = null;
    dragOver.value = null;
}

// ---- Print a PDF (manage-print-queue) ----
// Printers that can take a job: switched on, with paper and a site (the same rule as the Print menus).
const usablePrinters = computed(() => printers.value.filter((p) => p.active && p.media_label && p.site_id));
const pdfPrinter = computed(() => usablePrinters.value.find((p) => p.id === Number(pdfPrinterId.value)) || null);

function onPdfPicked(event) {
    pdfFile.value = event.target.files?.[0] || null;
}

async function sendPdf() {
    error.value = '';
    notice.value = '';
    if (!pdfFile.value || !pdfPrinter.value) return;
    sendingPdf.value = true;
    try {
        const form = new FormData();
        form.append('file', pdfFile.value);
        form.append('printer_id', pdfPrinter.value.id);
        form.append('copies', Math.max(1, Math.min(99, Number(pdfCopies.value) || 1)));
        const { data } = await axios.post('/json/print-upload', form);
        notice.value = data.message;
        pdfFile.value = null;
        if (pdfInput.value) pdfInput.value.value = '';
        await load();
    } catch (e) {
        const errors = e.response?.data?.errors;
        error.value =
            (errors && Object.values(errors).flat()[0]) ||
            e.response?.data?.message ||
            t('Pages.text.could_not_send_the');
    } finally {
        sendingPdf.value = false;
    }
}

// ---- Pallet label size ----
async function saveLabelSize() {
    savingLabelSize.value = true;
    error.value = '';
    notice.value = '';
    try {
        const { data } = await axios.put('/json/printers/label-settings', {
            pallet_label_media: labelSettings.value.pallet_label_media,
            inventory_label_media: labelSettings.value.inventory_label_media,
        });
        labelSettings.value = data;
        notice.value = t('Pages.text.saved_the_label_sizes');
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_save_the_6');
    } finally {
        savingLabelSize.value = false;
    }
}

// ---- Clearing a queue (manage-print-queue) ----
async function clearQueue(printer) {
    if (confirmingClear.value !== printer.id) {
        confirmingClear.value = printer.id;
        return;
    }
    confirmingClear.value = null;
    error.value = '';
    notice.value = '';
    try {
        const { data } = await axios.post('/json/print-jobs/clear', { printer_id: printer.id });
        notice.value = t('Pages.text.cleared_p0_waiting_job', {
            p0: data.cleared,
            p1: data.cleared === 1 ? '' : 's',
            p2: printer.name || printer.queue_name,
        });
        await load();
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_clear_that');
    }
}

onMounted(() => {
    load();
    timer = setInterval(load, REFRESH_MS);
});
onUnmounted(() => clearInterval(timer));
</script>

<template>
    <Head :title="$t('Commons.title.printers')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Commons.heading.printers', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>

            <section v-if="labelSettings" class="space-y-3 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.label_sizes', {}) }}</h2>
                <p class="text-sm text-gray-600">
                    {{ __('Commons.text.labels_laid_out_a') }}
                    <a href="/setup/devices" class="underline">{{ $t('Pages.heading.r_station_devices') }}</a>{{
                        __('Commons.text.labels_laid_out_b')
                    }}
                </p>
                <div class="flex flex-wrap items-center gap-x-6 gap-y-3">
                    <label class="flex items-center gap-2 text-sm">
                        {{ $t('Commons.label.pallet_labels', {}) }}
                        <select
                            v-model="labelSettings.pallet_label_media"
                            class="rounded border px-2 py-1"
                            :disabled="savingLabelSize"
                            @change="saveLabelSize"
                        >
                            <option
                                v-for="option in labelSettings.pallet_options"
                                :key="option.key"
                                :value="option.key"
                            >
                                {{ option.label }}
                            </option>
                        </select>
                    </label>
                    <label class="flex items-center gap-2 text-sm">
                        {{ $t('Commons.label.inventory_labels', {}) }}
                        <select
                            v-model="labelSettings.inventory_label_media"
                            class="rounded border px-2 py-1"
                            :disabled="savingLabelSize"
                            @change="saveLabelSize"
                        >
                            <option
                                v-for="option in labelSettings.inventory_options"
                                :key="option.key"
                                :value="option.key"
                            >
                                {{ option.label }}
                            </option>
                        </select>
                    </label>
                    <span v-if="savingLabelSize" class="text-sm text-gray-500">{{
                        $t('Commons.button.saving', {})
                    }}</span>
                </div>
            </section>

            <section v-if="canUploadPdf" class="space-y-3 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Pages.text.print_a_pdf') }}</h2>
                <p class="text-sm text-gray-600">
                    {{ $t('Pages.text.upload_any_pdf_and', {}) }}
                </p>
                <p v-if="!usablePrinters.length" class="text-sm text-gray-500">
                    {{ $t('Pages.text.no_printer_is_ready', {}) }}
                    <a href="/setup/devices" class="underline">{{ $t('Pages.heading.r_station_devices', {}) }}</a> page.
                </p>
                <form v-else class="flex flex-wrap items-end gap-x-4 gap-y-3" @submit.prevent="sendPdf">
                    <label class="text-sm">
                        <span class="block text-gray-600">{{ $t('Commons.text.pdf_file', {}) }}</span>
                        <input
                            ref="pdfInput"
                            type="file"
                            accept="application/pdf,.pdf"
                            class="block text-sm"
                            :disabled="sendingPdf"
                            @change="onPdfPicked"
                        />
                    </label>
                    <label class="text-sm">
                        <span class="block text-gray-600">{{ $t('Commons.text.printer', {}) }}</span>
                        <select v-model="pdfPrinterId" class="rounded border px-2 py-1" :disabled="sendingPdf">
                            <option value="" disabled>{{ $t('Pages.text.choose_a_printer', {}) }}</option>
                            <option v-for="printer in usablePrinters" :key="printer.id" :value="printer.id">
                                {{ printer.name || printer.queue_name }} — {{ printer.media_label
                                }}<template v-if="printer.site"> · {{ printer.site }}</template>
                            </option>
                        </select>
                    </label>
                    <label class="text-sm">
                        <span class="block text-gray-600">{{ $t('Commons.text.copies', {}) }}</span>
                        <input
                            v-model="pdfCopies"
                            type="number"
                            min="1"
                            max="99"
                            class="w-20 rounded border px-2 py-1"
                            :disabled="sendingPdf"
                        />
                    </label>
                    <button type="submit" class="ri_defaultbutton" :disabled="sendingPdf || !pdfFile || !pdfPrinter">
                        {{ sendingPdf ? $t('Commons.button.sending') : $t('Commons.button.print') }}
                    </button>
                </form>
            </section>

            <p v-if="!printers.length" class="text-sm text-gray-500">
                {{ $t('Pages.text.no_printers_yet_printers', {}) }}
                <a href="/setup/devices" class="underline">{{ $t('Pages.heading.r_station_devices', {}) }}</a> page.
            </p>

            <section v-for="group in groups" :key="group.key" class="space-y-3 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ group.site }}</h2>
                <ul class="space-y-2">
                    <li
                        v-for="(printer, index) in group.printers"
                        :key="printer.id"
                        draggable="true"
                        class="flex items-center gap-3 rounded border bg-gray-50 p-3"
                        :class="{
                            'opacity-50': dragging === printer.id,
                            'ring-2 ring-blue-400': dragOver === printer.id && dragging !== printer.id,
                        }"
                        @dragstart="onDragStart($event, printer)"
                        @dragover.prevent="dragOver = printer.id"
                        @drop.prevent="onDrop(group, printer)"
                        @dragend="onDragEnd"
                    >
                        <span
                            class="cursor-grab select-none text-xl leading-none text-gray-400"
                            :title="$t('Pages.title.drag_to_reorder')"
                            aria-hidden="true"
                            >⠿</span
                        >
                        <span
                            class="inline-block h-3 w-3 shrink-0 rounded-full"
                            :class="dot(printer)"
                            :title="printer.status"
                        ></span>
                        <div class="min-w-0 grow text-sm">
                            <div class="flex flex-wrap items-baseline gap-x-2">
                                <strong>{{ printer.name || printer.queue_name }}</strong>
                                <span v-if="!printer.active" class="text-xs text-gray-400">{{
                                    $t('Pages.text.off_not_in_print', {})
                                }}</span>
                                <span v-if="printer.media_label" class="text-xs text-gray-500">{{
                                    printer.media_label
                                }}</span>
                            </div>
                            <div class="text-xs text-gray-500">
                                {{ statusText(printer)
                                }}<template v-if="printer.device_name">
                                    {{ $t('Commons.text.on') }} {{ printer.device_name }}</template
                                >
                            </div>
                        </div>
                        <div class="whitespace-nowrap text-right text-xs">
                            <div :class="printer.waiting_jobs ? 'font-medium text-amber-700' : 'text-gray-400'">
                                {{ printer.waiting_jobs }} waiting
                            </div>
                            <div v-if="printer.failed_jobs" class="text-red-700">
                                {{ printer.failed_jobs }} {{ $t('Commons.heading.failed') }}
                            </div>
                        </div>
                        <button
                            v-if="canClearQueue && (printer.waiting_jobs || printer.failed_jobs)"
                            type="button"
                            class="whitespace-nowrap text-xs underline"
                            :class="confirmingClear === printer.id ? 'font-semibold text-red-700' : 'text-gray-600'"
                            @click="clearQueue(printer)"
                        >
                            {{
                                confirmingClear === printer.id
                                    ? $t('Commons.button.confirm_clear')
                                    : $t('Commons.button.clear_queue')
                            }}
                        </button>
                        <span class="flex flex-col">
                            <button
                                type="button"
                                class="leading-none text-gray-500 hover:text-gray-900 disabled:opacity-25"
                                :disabled="index === 0"
                                :aria-label="`Move ${printer.name || printer.queue_name} up`"
                                @click="moveWithin(group, printer, -1)"
                            >
                                ▲
                            </button>
                            <button
                                type="button"
                                class="leading-none text-gray-500 hover:text-gray-900 disabled:opacity-25"
                                :disabled="index === group.printers.length - 1"
                                :aria-label="`Move ${printer.name || printer.queue_name} down`"
                                @click="moveWithin(group, printer, 1)"
                            >
                                ▼
                            </button>
                        </span>
                    </li>
                </ul>
            </section>

            <p v-if="printers.length" class="text-xs text-gray-500">
                {{ $t('Pages.text.drag_a_printer_or', {}) }}
                <a href="/setup/devices" class="underline">{{ $t('Pages.heading.r_station_devices', {}) }}</a> page.
            </p>
        </div>
    </AuthenticatedLayout>
</template>
