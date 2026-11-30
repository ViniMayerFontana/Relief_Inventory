<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- RStationDevices.vue

	Fleet admin for R Station Raspberry Pi devices and PC/Mac print servers
	(permission: manage-devices): generate a pairing code, configure each
	device (name, site, what it does, update channel), set up the printers a
	print server reports (name, site, paper type, on/off) and revoke it. Each
	device is a collapsible tile (expand it for its settings and printers; a
	printer expands again for its own settings); R Stations and RI Print
	Servers are told apart by an icon, and firmware options only exist for
	R Stations. Software releases live on their own page, /setup/firmware
	(manage-firmware); all printers together, with drag-to-order and status,
	on /setup/printers. Server half of rstation/platform/docs/DEVICE_CONTRACT.md.
	Panel-style page per the admin-page-style skill — not RIForm.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import DeviceTypeIcon from '@/Components/DeviceTypeIcon.vue';
import axios from 'axios';
import { computed, onMounted, reactive, ref } from 'vue';
import { t } from '@/i18n';

defineProps({
    breadcrumb: {
        type: Array,
    },
    canManageFirmware: {
        type: Boolean,
        default: false,
    },
});

const error = ref('');
const notice = ref('');

const devices = ref([]);
const functions = ref([]);
const channels = ref([]);
const media = ref([]);
const locations = ref([]);
const savingId = ref(null);
const downloads = ref([]);
const platforms = ref({});

async function fetchAll() {
    const [d, l, dl] = await Promise.all([
        axios.get('/json/managed-devices'),
        axios.get('/json/kiosk-locations'),
        axios.get('/json/device-downloads'),
    ]);
    downloads.value = dl.data.records;
    platforms.value = dl.data.platforms;
    devices.value = d.data.records;
    functions.value = d.data.functions;
    channels.value = d.data.channels;
    media.value = d.data.media;
    locations.value = l.data.records.filter((loc) => loc.active);
    if (!pairLocationId.value && locations.value.length) pairLocationId.value = locations.value[0].id;
}

function fail(e, fallback) {
    error.value = e.response?.data?.message || fallback;
}

// ---- Downloads (images + print client; uploaded on the Firmware page) ----
const imageDownloads = computed(() => downloads.value.filter((r) => r.kind !== 'print_client'));
const printClientDownloads = computed(() => downloads.value.filter((r) => r.kind === 'print_client'));

function downloadLabel(release) {
    return release.kind === 'print_client'
        ? platforms.value[release.architecture] || release.architecture
        : release.release_type === 'vm_image'
          ? t('Pages.text.virtual_machine_image')
          : t('Pages.text.raspberry_pi_sd_card');
}

function formatSize(bytes) {
    if (bytes > 1073741824) return `${(bytes / 1073741824).toFixed(2)} GB`;
    return bytes > 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.ceil(bytes / 1024)} KB`;
}

// ---- Pairing ----
const pairLocationId = ref(null);
const pairingCode = ref(null);

async function generateCode() {
    error.value = '';
    try {
        const response = await axios.post('/json/device-pairing-codes', { kiosk_location_id: pairLocationId.value });
        pairingCode.value = response.data.record;
    } catch (e) {
        fail(e, t('Pages.text.could_not_generate_a'));
    }
}

// ---- Devices ----
async function saveDevice(device) {
    savingId.value = device.id;
    error.value = '';
    notice.value = '';
    try {
        await axios.put(`/json/managed-devices/${device.id}`, device);
        notice.value = `Saved ${device.name}. It picks up the change on its next heartbeat (within 5 minutes).`;
    } catch (e) {
        fail(e, t('Pages.text.could_not_save_that'));
    } finally {
        savingId.value = null;
    }
}

// ---- Printers (queues a print server reported) ----
const savingPrinterId = ref(null);
const confirmingPrinterRemove = ref(null);

function printerDot(printer) {
    if (printer.status === 'idle' || printer.status === 'printing') return 'bg-green-500';
    if (printer.status === 'error') return 'bg-red-500';
    return 'bg-amber-500';
}

function printerState(printer) {
    if (printer.status === 'unavailable') return printer.status_message || 'unavailable';
    return printer.status_message ? `${printer.status}: ${printer.status_message}` : printer.status;
}

async function savePrinter(printer) {
    savingPrinterId.value = printer.id;
    error.value = '';
    notice.value = '';
    try {
        const { data } = await axios.put(`/json/printers/${printer.id}`, printer);
        Object.assign(printer, data.record);
        notice.value = t('Pages.text.saved_p0', { p0: printer.name });
    } catch (e) {
        fail(e, t('Pages.text.could_not_save_that_2'));
    } finally {
        savingPrinterId.value = null;
    }
}

async function removePrinter(printer) {
    if (confirmingPrinterRemove.value !== printer.id) {
        confirmingPrinterRemove.value = printer.id;
        return;
    }
    confirmingPrinterRemove.value = null;
    error.value = '';
    notice.value = '';
    try {
        const { data } = await axios.delete(`/json/printers/${printer.id}`);
        notice.value = data.message;
        await fetchAll();
    } catch (e) {
        fail(e, t('Pages.text.could_not_remove_that_2'));
    }
}

async function revokeDevice(device) {
    if (!window.confirm(t('Pages.text.revoke_p0_it_will', { p0: device.name }))) return;
    try {
        await axios.post(`/json/managed-devices/${device.id}/revoke`);
        await fetchAll();
    } catch (e) {
        fail(e, t('Pages.text.could_not_revoke_that'));
    }
}

async function removeDevice(device) {
    if (!window.confirm(t('Pages.text.remove_p0_from_the', { p0: device.name }))) return;
    try {
        await axios.delete(`/json/managed-devices/${device.id}`);
        await fetchAll();
    } catch (e) {
        fail(e, t('Pages.text.could_not_remove_that_3'));
    }
}

function lastSeen(device) {
    return device.last_seen_at ? new Date(device.last_seen_at).toLocaleString() : 'never';
}

// ---- Collapsible tiles ----
// A device and each of its printers start collapsed so the whole fleet fits on one screen;
// the header row of either toggles it. Keys are namespaced so a device and a printer with
// the same numeric id don't share state.
const open = reactive({});
const isOpen = (key) => !!open[key];
const toggle = (key) => {
    open[key] = !open[key];
};
const allOpen = computed(() => devices.value.length > 0 && devices.value.every((d) => open[`d${d.id}`]));
function toggleAll() {
    const target = !allOpen.value;
    devices.value.forEach((d) => {
        open[`d${d.id}`] = target;
    });
}

const isPrintServer = (device) => device.device_type === 'print_server';
const deviceTypeLabel = (device) =>
    isPrintServer(device) ? t('Pages.text.ri_print_server') : t('Commons.aria_label.r_station');
function printerProblems(device) {
    return (device.printers || []).filter((p) => p.active && !['idle', 'printing'].includes(p.status)).length;
}
function functionLabel(device) {
    return functions.value.find((f) => f.key === device.kiosk_function)?.label || null;
}

onMounted(fetchAll);
</script>

<template>
    <Head :title="$t('Pages.title.r_station_devices')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Pages.heading.r_station_devices', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>

            <!-- Pairing -->
            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Pages.heading.pair_a_new_device', {}) }}</h2>
                <div class="flex items-end gap-3 text-sm">
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Commons.text.site', {}) }}</span>
                        <select v-model.number="pairLocationId" class="mt-1 block rounded-md border-gray-300 shadow-sm">
                            <option v-for="location in locations" :key="location.id" :value="location.id">
                                {{ location.name }}
                            </option>
                        </select>
                    </label>
                    <PrimaryButton :disabled="!pairLocationId" @click="generateCode">{{
                        $t('Commons.button.generate_code', {})
                    }}</PrimaryButton>
                </div>
                <div v-if="pairingCode" class="rounded border border-blue-300 bg-blue-50 px-4 py-3">
                    <span class="font-mono text-3xl tracking-widest">{{ pairingCode.code }}</span>
                    <span class="ml-3 text-sm text-gray-600"
                        >{{ $t('Pages.text.enter_this_on_the') }}
                        {{ new Date(pairingCode.expires_at).toLocaleTimeString() }}.</span
                    >
                </div>
            </section>

            <!-- Downloads -->
            <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.downloads', {}) }}</h2>
                <p v-if="!downloads.length" class="text-sm text-gray-400">
                    {{ $t('Pages.text.nothing_has_been_uploaded', {}) }}
                </p>
                <template v-if="imageDownloads.length">
                    <h3 class="text-sm font-medium">Images</h3>
                    <ul class="space-y-1 text-sm">
                        <li v-for="r in imageDownloads" :key="r.id">
                            <a :href="$withWarehouse(r.download_url)" class="text-blue-700 underline"
                                >{{ downloadLabel(r) }} {{ r.version }}</a
                            >
                            <span class="text-gray-500"> — {{ r.architecture }}, {{ formatSize(r.size_bytes) }}</span>
                            <span v-if="r.notes" class="text-gray-500"> — {{ r.notes }}</span>
                        </li>
                    </ul>
                </template>
                <template v-if="printClientDownloads.length">
                    <h3 class="pt-1 text-sm font-medium">{{ $t('Pages.heading.ri_print_client', {}) }}</h3>
                    <ul class="space-y-1 text-sm">
                        <li v-for="r in printClientDownloads" :key="r.id">
                            <a :href="$withWarehouse(r.download_url)" class="text-blue-700 underline"
                                >{{ downloadLabel(r) }} {{ r.version }}</a
                            >
                            <span class="text-gray-500"> — {{ formatSize(r.size_bytes) }}</span>
                            <span v-if="r.notes" class="text-gray-500"> — {{ r.notes }}</span>
                        </li>
                    </ul>
                </template>
            </section>

            <!-- Devices -->
            <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                <div class="flex items-center justify-between gap-3">
                    <h2 class="text-lg font-semibold">{{ $t('Commons.heading.devices', {}) }}</h2>
                    <div class="flex items-center gap-4 text-sm">
                        <a v-if="canManageFirmware" href="/setup/firmware" class="text-gray-700 underline">{{
                            $t('Commons.link.firmware', {})
                        }}</a>
                        <a href="/setup/printers" class="text-gray-700 underline">{{
                            $t('Commons.link.all_printers', {})
                        }}</a>
                        <button v-if="devices.length" type="button" class="text-gray-700 underline" @click="toggleAll">
                            {{ allOpen ? $t('Commons.button.collapse_all') : $t('Commons.button.expand_all') }}
                        </button>
                    </div>
                </div>
                <p v-if="!devices.length" class="text-sm text-gray-400">
                    {{ $t('Pages.text.no_devices_paired_yet', {}) }}
                </p>

                <div v-for="device in devices" :key="device.id" class="rounded border">
                    <!-- Summary row: always visible, toggles the tile -->
                    <button
                        type="button"
                        class="flex w-full items-center gap-3 p-3 text-left text-sm"
                        :aria-expanded="isOpen(`d${device.id}`)"
                        @click="toggle(`d${device.id}`)"
                    >
                        <span class="w-3 shrink-0 text-gray-400">{{ isOpen(`d${device.id}`) ? '▾' : '▸' }}</span>
                        <DeviceTypeIcon :type="device.device_type" />
                        <span
                            class="inline-block h-3 w-3 shrink-0 rounded-full"
                            :class="device.revoked ? 'bg-red-500' : device.online ? 'bg-green-500' : 'bg-gray-400'"
                        ></span>
                        <span class="min-w-0 grow">
                            <strong>{{ device.name }}</strong>
                            <span class="text-gray-500">
                                · {{ deviceTypeLabel(device)
                                }}<template v-if="device.location"> · {{ device.location.name }}</template
                                ><template v-if="functionLabel(device)"> · {{ functionLabel(device) }}</template>
                            </span>
                            <span class="block text-xs text-gray-500">
                                {{ device.revoked ? 'revoked' : device.online ? 'online' : 'offline' }}
                                {{ $t('Pages.text.last_seen') }} {{ lastSeen(device) }}
                                <template v-if="device.printers?.length">
                                    · {{ device.printers.length }} printer{{
                                        device.printers.length === 1 ? '' : 's'
                                    }}</template
                                >
                            </span>
                        </span>
                        <span
                            v-if="printerProblems(device)"
                            class="shrink-0 rounded bg-amber-100 px-2 py-0.5 text-xs text-amber-800"
                        >
                            {{ printerProblems(device) }} printer{{ printerProblems(device) === 1 ? '' : 's' }}
                            {{ $t('Commons.text.need_attention') }}
                        </span>
                    </button>

                    <div v-if="isOpen(`d${device.id}`)" class="space-y-3 border-t p-3">
                        <div class="text-xs text-gray-500">
                            <template v-if="isPrintServer(device)">
                                {{ device.platform }} · software {{ device.app_version || '?' }} ·
                                {{ device.architecture || '?' }}
                            </template>
                            <template v-else>
                                <template v-if="device.platform">{{ device.platform }} · </template>app
                                {{ device.app_version || '?' }} · OS {{ device.os_version || '?' }} ·
                                {{ device.architecture || '?' }}
                            </template>
                            <template v-if="device.hostname"> · {{ device.hostname }}.local</template>
                            <template v-if="device.cpu_temp_c != null">
                                · {{ device.cpu_temp_c }}{{ $t('Commons.text.c') }}</template
                            >
                        </div>
                        <div class="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                            <label class="block">
                                <span class="text-gray-700">{{ $t('Commons.button.name', {}) }}</span>
                                <input
                                    v-model="device.name"
                                    type="text"
                                    maxlength="255"
                                    class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                />
                            </label>
                            <label class="block">
                                <span class="text-gray-700">{{ $t('Commons.text.site', {}) }}</span>
                                <select
                                    v-model="device.kiosk_location_id"
                                    class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                >
                                    <option :value="null">— none —</option>
                                    <option v-for="location in locations" :key="location.id" :value="location.id">
                                        {{ location.name }}
                                    </option>
                                </select>
                            </label>
                            <!-- Firmware options: only R Stations take firmware; a print server has none of this. -->
                            <template v-if="!isPrintServer(device)">
                                <label class="block">
                                    <span class="text-gray-700">{{ $t('Commons.text.function', {}) }}</span>
                                    <select
                                        v-model="device.kiosk_function"
                                        class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                    >
                                        <option :value="null">{{ $t('Pages.text.not_configured', {}) }}</option>
                                        <option v-for="f in functions" :key="f.key" :value="f.key">
                                            {{ f.label }}
                                        </option>
                                    </select>
                                </label>
                                <label class="block">
                                    <span class="text-gray-700">{{ $t('Commons.text.update_channel', {}) }}</span>
                                    <select
                                        v-model="device.update_channel"
                                        class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                    >
                                        <option v-for="c in channels" :key="c" :value="c">{{ c }}</option>
                                    </select>
                                </label>
                                <label class="flex items-center gap-2 sm:col-span-2">
                                    <input
                                        v-model="device.os_auto_update_enabled"
                                        type="checkbox"
                                        class="rounded border-gray-300"
                                    />
                                    <span class="text-gray-700">{{ $t('Pages.text.allow_os_updates_to', {}) }}</span>
                                </label>
                            </template>
                        </div>
                        <div class="flex items-center gap-3">
                            <PrimaryButton :disabled="savingId === device.id" @click="saveDevice(device)">
                                {{ savingId === device.id ? $t('Commons.button.saving') : $t('Commons.button.save') }}
                            </PrimaryButton>
                            <button
                                v-if="!device.revoked"
                                type="button"
                                class="text-sm text-red-700 underline"
                                @click="revokeDevice(device)"
                            >
                                {{ $t('Commons.button.revoke', {}) }}
                            </button>
                            <button type="button" class="text-sm text-gray-600 underline" @click="removeDevice(device)">
                                {{ $t('Commons.button.remove', {}) }}
                            </button>
                        </div>

                        <!-- Printers this print server reports -->
                        <div
                            v-if="device.kiosk_function === 'print_station' || device.printers?.length"
                            class="space-y-2 border-t pt-3"
                        >
                            <h3 class="text-sm font-medium">{{ $t('Commons.heading.printers', {}) }}</h3>
                            <p v-if="!device.printers?.length" class="text-sm text-gray-400">
                                {{ $t('Pages.text.no_printers_reported_yet', {}) }}
                            </p>
                            <div v-for="printer in device.printers" :key="printer.id" class="rounded border bg-gray-50">
                                <button
                                    type="button"
                                    class="flex w-full items-center gap-2 p-2 text-left text-sm"
                                    :aria-expanded="isOpen(`p${printer.id}`)"
                                    @click="toggle(`p${printer.id}`)"
                                >
                                    <span class="w-3 shrink-0 text-gray-400">{{
                                        isOpen(`p${printer.id}`) ? '▾' : '▸'
                                    }}</span>
                                    <span
                                        class="inline-block h-3 w-3 shrink-0 rounded-full"
                                        :class="printerDot(printer)"
                                    ></span>
                                    <strong>{{ printer.name || printer.queue_name }}</strong>
                                    <span class="text-xs text-gray-500">{{ printerState(printer) }}</span>
                                    <span v-if="!printer.active" class="text-xs text-gray-400">{{
                                        $t('Commons.text.off', {})
                                    }}</span>
                                </button>
                                <div v-if="isOpen(`p${printer.id}`)" class="space-y-3 border-t p-3">
                                    <div class="font-mono text-xs text-gray-600">{{ printer.queue_name }}</div>
                                    <div class="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                                        <label class="block">
                                            <span class="text-gray-700">{{ $t('Commons.button.name', {}) }}</span>
                                            <input
                                                v-model="printer.name"
                                                type="text"
                                                maxlength="255"
                                                :placeholder="$t('Pages.placeholder.e_g_shipping_floor')"
                                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                            />
                                        </label>
                                        <label class="block">
                                            <span class="text-gray-700">{{ $t('Commons.text.site', {}) }}</span>
                                            <select
                                                v-model="printer.kiosk_location_id"
                                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                            >
                                                <option :value="null">— none —</option>
                                                <option
                                                    v-for="location in locations"
                                                    :key="location.id"
                                                    :value="location.id"
                                                >
                                                    {{ location.name }}
                                                </option>
                                            </select>
                                        </label>
                                        <label class="block">
                                            <span class="text-gray-700">{{ $t('Commons.text.paper_type', {}) }}</span>
                                            <select
                                                v-model="printer.media"
                                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                                            >
                                                <option :value="null">{{ $t('Pages.text.not_set', {}) }}</option>
                                                <option v-for="m in media" :key="m.key" :value="m.key">
                                                    {{ m.label }}
                                                </option>
                                            </select>
                                        </label>
                                        <p class="self-end text-xs text-gray-500">
                                            {{ $t('Pages.text.the_order_printers_appear', {}) }}
                                            <a href="/setup/printers" class="underline">{{
                                                $t('Commons.link.all_printers', {})
                                            }}</a>
                                            page.
                                        </p>
                                        <label class="flex items-center gap-2 sm:col-span-2">
                                            <input
                                                v-model="printer.active"
                                                type="checkbox"
                                                class="rounded border-gray-300"
                                            />
                                            <span class="text-gray-700">{{
                                                $t('Pages.text.offer_this_printer_in', {})
                                            }}</span>
                                        </label>
                                    </div>
                                    <div class="flex items-center gap-3">
                                        <PrimaryButton
                                            :disabled="savingPrinterId === printer.id"
                                            @click="savePrinter(printer)"
                                        >
                                            {{
                                                savingPrinterId === printer.id
                                                    ? $t('Commons.button.saving')
                                                    : $t('Commons.button.save_printer')
                                            }}
                                        </PrimaryButton>
                                        <button
                                            type="button"
                                            class="text-sm underline"
                                            :class="
                                                confirmingPrinterRemove === printer.id
                                                    ? 'font-semibold text-red-700'
                                                    : 'text-gray-600'
                                            "
                                            @click="removePrinter(printer)"
                                        >
                                            {{
                                                confirmingPrinterRemove === printer.id
                                                    ? $t('Pages.button.confirm_it_returns_if')
                                                    : $t('Commons.button.remove')
                                            }}
                                        </button>
                                        <button
                                            v-if="confirmingPrinterRemove === printer.id"
                                            type="button"
                                            class="text-sm text-gray-600 underline"
                                            @click="confirmingPrinterRemove = null"
                                        >
                                            {{ $t('Commons.button.cancel', {}) }}
                                        </button>
                                    </div>
                                </div>
                            </div>
                            <p class="text-xs text-gray-500">
                                {{ $t('Pages.text.a_printer_is_only', {}) }}
                            </p>
                        </div>
                    </div>
                </div>
                <p class="text-xs text-gray-500">
                    {{ __('Commons.text.devices_check_in') }}
                </p>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
