<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- KioskSettings.vue

	Admin settings for the volunteer kiosk (permission: admin-system):
	locations (each with its own header name + optional welcome banner),
	per-location Guest-type lists (sign_in_categories), global Agency/Task
	type-ahead suggestion lists, and the idle-reset timeout. Panel-style
	page per the admin-page-style skill/SystemAdmin.vue convention — not
	built on RIForm, since these are small admin lists + a settings form,
	not a single CRUD resource.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import axios from 'axios';
import { onMounted, reactive, ref } from 'vue';
import { t } from '@/i18n';

defineProps({
    breadcrumb: {
        type: Array,
    },
});

const error = ref('');
const notice = ref('');

// ---- Locations ----
const locations = ref([]);
const newLocation = reactive({ name: '', welcome_message: '' });
const savingLocationId = ref(null);
const locationSavedAt = reactive({});
const addingLocation = ref(false);

async function fetchLocations() {
    const response = await axios.get('/json/kiosk-locations');
    locations.value = response.data.records;
    if (!selectedLocationId.value && locations.value.length) {
        selectedLocationId.value = locations.value[0].id;
    }
}

async function addLocation() {
    if (!newLocation.name.trim()) return;
    addingLocation.value = true;
    error.value = '';
    try {
        const response = await axios.post('/json/kiosk-locations', newLocation);
        locations.value.push(response.data.record);
        newLocation.name = '';
        newLocation.welcome_message = '';
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_add_that');
    } finally {
        addingLocation.value = false;
    }
}

async function saveLocation(location) {
    savingLocationId.value = location.id;
    error.value = '';
    try {
        const response = await axios.put(`/json/kiosk-locations/${location.id}`, location);
        Object.assign(location, response.data.record);
        locationSavedAt[location.id] = new Date();
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_save_that_3');
    } finally {
        savingLocationId.value = null;
    }
}

// ---- Guest types (per location) ----
const selectedLocationId = ref(null);
const guestTypes = ref([]);
const newGuestType = ref('');
const addingGuestType = ref(false);

async function fetchGuestTypes() {
    if (!selectedLocationId.value) {
        guestTypes.value = [];
        return;
    }
    const response = await axios.get(`/json/kiosk-locations/${selectedLocationId.value}/sign-in-categories`);
    guestTypes.value = response.data.records;
}

async function addGuestType() {
    if (!newGuestType.value.trim() || !selectedLocationId.value) return;
    addingGuestType.value = true;
    error.value = '';
    try {
        const response = await axios.post('/json/sign-in-categories', {
            kiosk_location_id: selectedLocationId.value,
            name: newGuestType.value,
        });
        guestTypes.value.push(response.data.record);
        newGuestType.value = '';
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_add_that_2');
    } finally {
        addingGuestType.value = false;
    }
}

// ---- Agency / Task suggestions ----
const agencySuggestions = ref([]);
const taskSuggestions = ref([]);
const newAgencySuggestion = ref('');
const newTaskSuggestion = ref('');
const addingAgencySuggestion = ref(false);
const addingTaskSuggestion = ref(false);

async function fetchSuggestions() {
    const [agencyResponse, taskResponse] = await Promise.all([
        axios.get('/json/kiosk-suggestions', { params: { kind: 'agency' } }),
        axios.get('/json/kiosk-suggestions', { params: { kind: 'task' } }),
    ]);
    agencySuggestions.value = agencyResponse.data.records;
    taskSuggestions.value = taskResponse.data.records;
}

async function addSuggestion(kind) {
    const value = kind === 'agency' ? newAgencySuggestion.value : newTaskSuggestion.value;
    if (!value.trim()) return;
    const addingFlag = kind === 'agency' ? addingAgencySuggestion : addingTaskSuggestion;
    addingFlag.value = true;
    error.value = '';
    try {
        const response = await axios.post('/json/kiosk-suggestions', { kind, value });
        if (kind === 'agency') {
            agencySuggestions.value.push(response.data.record);
            newAgencySuggestion.value = '';
        } else {
            taskSuggestions.value.push(response.data.record);
            newTaskSuggestion.value = '';
        }
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_add_that_3');
    } finally {
        addingFlag.value = false;
    }
}

// ---- Kiosk behavior ----
const kioskSettings = reactive({ idle_reset_minutes: null });
const savingBehavior = ref(false);
const behaviorSavedAt = ref(null);

async function fetchKioskSettings() {
    const response = await axios.get('/json/kiosk-settings');
    Object.assign(kioskSettings, response.data.settings);
}

async function saveKioskSettings() {
    savingBehavior.value = true;
    error.value = '';
    try {
        const response = await axios.put('/json/kiosk-settings', kioskSettings);
        Object.assign(kioskSettings, response.data.settings);
        behaviorSavedAt.value = new Date();
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_save_kiosk');
    } finally {
        savingBehavior.value = false;
    }
}

onMounted(async () => {
    try {
        await fetchLocations();
        await fetchGuestTypes();
        await fetchSuggestions();
        await fetchKioskSettings();
    } catch (e) {
        error.value = t('Pages.text.could_not_load_kiosk');
    }
});
</script>

<template>
    <Head :title="$t('Commons.title.kiosk_settings')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Commons.heading.kiosk_settings', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>

            <!-- Locations -->
            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.button.locations', {}) }}</h2>
                <div v-for="location in locations" :key="location.id" class="space-y-2 rounded border p-3">
                    <div class="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                        <label class="block">
                            <span class="text-gray-700">{{ $t('Commons.text.location_name', {}) }}</span>
                            <input
                                v-model="location.name"
                                type="text"
                                maxlength="255"
                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                            />
                        </label>
                        <label class="block">
                            <span class="text-gray-700">{{ $t('Pages.text.welcome_message_optional', {}) }}</span>
                            <input
                                v-model="location.welcome_message"
                                type="text"
                                maxlength="255"
                                :placeholder="$t('Pages.placeholder.shown_only_if_filled')"
                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                            />
                        </label>
                    </div>
                    <label class="flex items-center gap-2 text-sm">
                        <input v-model="location.active" type="checkbox" />
                        <span class="text-gray-700">{{ $t('Commons.button.active', {}) }}</span>
                    </label>
                    <div class="flex items-center gap-3">
                        <PrimaryButton :disabled="savingLocationId === location.id" @click="saveLocation(location)">
                            {{
                                savingLocationId === location.id
                                    ? $t('Commons.button.saving')
                                    : $t('Commons.button.save')
                            }}
                        </PrimaryButton>
                        <span v-if="locationSavedAt[location.id]" class="text-sm text-green-700"
                            >{{ $t('Commons.text.saved') }}
                            {{ locationSavedAt[location.id].toLocaleTimeString() }}</span
                        >
                    </div>
                </div>

                <div class="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Pages.text.new_location_name', {}) }}</span>
                        <input
                            v-model="newLocation.name"
                            type="text"
                            maxlength="255"
                            class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                        />
                    </label>
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Pages.text.welcome_message_optional', {}) }}</span>
                        <input
                            v-model="newLocation.welcome_message"
                            type="text"
                            maxlength="255"
                            class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                        />
                    </label>
                </div>
                <PrimaryButton :disabled="addingLocation" @click="addLocation">
                    {{ addingLocation ? $t('Commons.button.adding') : $t('Commons.button.add_location') }}
                </PrimaryButton>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.each_kiosk_device_is', {}) }}
                </p>
            </section>

            <!-- Guest Types -->
            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.guest_types', {}) }}</h2>
                <label v-if="locations.length > 1" class="block text-sm">
                    <span class="text-gray-700">{{ $t('Commons.text.location', {}) }}</span>
                    <select
                        v-model.number="selectedLocationId"
                        class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                        @change="fetchGuestTypes"
                    >
                        <option v-for="location in locations" :key="location.id" :value="location.id">
                            {{ location.name }}
                        </option>
                    </select>
                </label>
                <ul class="space-y-1 text-sm">
                    <li v-for="type in guestTypes" :key="type.id" class="text-gray-700">{{ type.name }}</li>
                    <li v-if="!guestTypes.length" class="text-gray-400">{{ $t('Commons.text.none_yet', {}) }}</li>
                </ul>
                <div class="flex items-center gap-3">
                    <input
                        v-model="newGuestType"
                        type="text"
                        maxlength="255"
                        :placeholder="$t('Pages.placeholder.e_g_maintenance_repair')"
                        class="block w-full rounded-md border-gray-300 text-sm shadow-sm"
                    />
                    <PrimaryButton :disabled="addingGuestType" @click="addGuestType">
                        {{ addingGuestType ? $t('Commons.button.adding') : $t('Commons.button.add') }}
                    </PrimaryButton>
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.always_offered_alongside_a', {}) }}
                </p>
            </section>

            <!-- Suggestions -->
            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.suggestions', {}) }}</h2>
                <div class="grid grid-cols-1 gap-6 sm:grid-cols-2">
                    <div class="space-y-2">
                        <h3 class="text-sm font-medium">{{ $t('Commons.heading.agency', {}) }}</h3>
                        <ul class="space-y-1 text-sm">
                            <li v-for="s in agencySuggestions" :key="s.id" class="text-gray-700">{{ s.value }}</li>
                            <li v-if="!agencySuggestions.length" class="text-gray-400">
                                {{ $t('Commons.text.none_yet', {}) }}
                            </li>
                        </ul>
                        <div class="flex items-center gap-2">
                            <input
                                v-model="newAgencySuggestion"
                                type="text"
                                maxlength="255"
                                :placeholder="$t('Pages.placeholder.e_g_american_red')"
                                class="block w-full rounded-md border-gray-300 text-sm shadow-sm"
                            />
                            <PrimaryButton :disabled="addingAgencySuggestion" @click="addSuggestion('agency')">{{
                                $t('Commons.button.add', {})
                            }}</PrimaryButton>
                        </div>
                    </div>
                    <div class="space-y-2">
                        <h3 class="text-sm font-medium">{{ $t('Commons.heading.task', {}) }}</h3>
                        <ul class="space-y-1 text-sm">
                            <li v-for="s in taskSuggestions" :key="s.id" class="text-gray-700">{{ s.value }}</li>
                            <li v-if="!taskSuggestions.length" class="text-gray-400">
                                {{ $t('Commons.text.none_yet', {}) }}
                            </li>
                        </ul>
                        <div class="flex items-center gap-2">
                            <input
                                v-model="newTaskSuggestion"
                                type="text"
                                maxlength="255"
                                :placeholder="$t('Pages.placeholder.e_g_forklift_operator')"
                                class="block w-full rounded-md border-gray-300 text-sm shadow-sm"
                            />
                            <PrimaryButton :disabled="addingTaskSuggestion" @click="addSuggestion('task')">{{
                                $t('Commons.button.add', {})
                            }}</PrimaryButton>
                        </div>
                    </div>
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.shown_as_type_ahead', {}) }}
                </p>
            </section>

            <!-- Kiosk Behavior -->
            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.kiosk_behavior', {}) }}</h2>
                <div class="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Pages.text.idle_reset_minutes', {}) }}</span>
                        <input
                            v-model.number="kioskSettings.idle_reset_minutes"
                            type="number"
                            min="1"
                            max="1440"
                            :placeholder="$t('Commons.placeholder.never')"
                            class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                        />
                    </label>
                </div>
                <div class="flex items-center gap-3">
                    <PrimaryButton :disabled="savingBehavior" @click="saveKioskSettings">
                        {{ savingBehavior ? $t('Commons.button.saving') : $t('Commons.button.save') }}
                    </PrimaryButton>
                    <span v-if="behaviorSavedAt" class="text-sm text-green-700"
                        >{{ $t('Commons.text.saved') }} {{ behaviorSavedAt.toLocaleTimeString() }}</span
                    >
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.how_long_the_kiosk', {}) }}
                </p>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
