<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details

	Shared-terminal PIN unlock screen. Three states, driven entirely by
	server-computed props (never guessed client-side):
	  - Device not yet approved: only "Log in with email" — exactly like
	    hitting this URL on a brand-new/unrecognized browser.
	  - Approved, badge+PIN not required: tap a name tile OR (when
	    badgeLoginEnabled) scan a badge to pick who you are, then enter
	    your PIN.
	  - Approved, badge+PIN required: badge scan is mandatory to identify
	    yourself (no tile-tap shortcut) before the PIN field appears.
	    (require_badge_and_pin can't be on without badgeLoginEnabled — see
	    PinLoginSettingsController.)
	A successful unlock does a real page navigation (not an Inertia visit)
	so the freshly-authenticated session's shared props (auth.user) are
	picked up cleanly.
-->

<script setup>
import { ref, computed, nextTick } from 'vue';
import GuestLayout from '@/Layouts/GuestLayout.vue';
import { Head, Link } from '@inertiajs/vue3';
import ScanButton from '@/Components/ScanButton.vue';
import axios from 'axios';
import { t } from '@/i18n';

defineProps({
    deviceApproved: { type: Boolean, required: true },
    people: { type: Array, default: () => [] },
    requireBadgeAndPin: { type: Boolean, default: false },
    badgeLoginEnabled: { type: Boolean, default: false },
});

const selectedPerson = ref(null);
const pinDigits = ref(['', '', '', '', '']);
const pinError = ref(null);
const pinSubmitting = ref(false);
const pinInputs = ref([]);

const badgeInput = ref('');
const badgeError = ref(null);
const badgeScanning = ref(false);
const badgeEl = ref(null);

const pinValue = computed(() => pinDigits.value.join(''));

function selectPerson(person) {
    selectedPerson.value = person;
    pinDigits.value = ['', '', '', '', ''];
    pinError.value = null;
    nextTick(() => pinInputs.value[0]?.focus());
}

function cancelSelection() {
    selectedPerson.value = null;
    pinDigits.value = ['', '', '', '', ''];
    pinError.value = null;
}

function onDigitInput(index, event) {
    const value = event.target.value.replace(/\D/g, '').slice(-1);
    pinDigits.value[index] = value;
    if (value && index < 4) {
        nextTick(() => pinInputs.value[index + 1]?.focus());
    }
    if (pinValue.value.length === 5) {
        submitPin();
    }
}

function onDigitKeydown(index, event) {
    if (event.key === 'Backspace' && !pinDigits.value[index] && index > 0) {
        nextTick(() => pinInputs.value[index - 1]?.focus());
    }
}

async function submitPin() {
    if (pinValue.value.length !== 5 || !selectedPerson.value) return;
    pinSubmitting.value = true;
    pinError.value = null;
    try {
        const response = await axios.post('/unlock/pin', {
            person_id: selectedPerson.value.id,
            pin: pinValue.value,
        });
        window.location.href = response.data.redirect || '/dashboard';
    } catch (error) {
        pinError.value = error.response?.data?.message || t('Pages.Auth.text.could_not_unlock_please');
        pinDigits.value = ['', '', '', '', ''];
        nextTick(() => pinInputs.value[0]?.focus());
    } finally {
        pinSubmitting.value = false;
    }
}

async function submitBadge() {
    const code = badgeInput.value.trim();
    if (!code) return;
    badgeScanning.value = true;
    badgeError.value = null;
    try {
        const response = await axios.post('/unlock/badge', { badge_code: code });
        selectPerson(response.data.person);
    } catch (error) {
        badgeError.value = error.response?.data?.message || t('Pages.Auth.text.badge_not_recognized');
    } finally {
        badgeInput.value = '';
        badgeScanning.value = false;
    }
}
</script>

<template>
    <Head :title="$t('Commons.title.unlock')" />
    <GuestLayout>
        <div class="mb-4 text-center">
            <h1 class="text-xl font-bold text-gray-800">{{ $t('Commons.heading.unlock', {}) }}</h1>
        </div>

        <!-- ======================= DEVICE NOT APPROVED ======================= -->
        <div v-if="!deviceApproved" class="space-y-4 text-center">
            <p class="text-sm text-gray-600">
                {{ $t('Pages.Auth.text.this_device_isn_t', {}) }}
                <strong>{{ $t('Pages.Auth.text.pin_login_on_this', {}) }}</strong>
                {{ $t('Pages.Auth.text.from_your_profile_menu', {}) }}
            </p>
            <Link
                :href="route('login', { email: 1 })"
                class="inline-flex items-center rounded-md border border-transparent bg-gray-800 px-4 py-2 text-xs font-semibold uppercase tracking-widest text-white hover:bg-gray-700"
            >
                {{ $t('Pages.Auth.link.log_in_with_email', {}) }}
            </Link>
        </div>

        <!-- ======================= APPROVED: PICK A PERSON ======================= -->
        <div v-else-if="!selectedPerson" class="space-y-5">
            <div v-if="(!requireBadgeAndPin || !badgeLoginEnabled) && people.length" class="space-y-2">
                <p class="text-center text-sm text-gray-600">{{ $t('Commons.text.select_user', {}) }}</p>
                <div class="grid grid-cols-2 gap-3 sm:grid-cols-3">
                    <button
                        v-for="person in people"
                        :key="person.id"
                        class="rounded-lg border py-3 px-2 text-sm font-medium text-gray-700 hover:border-gray-400 hover:bg-gray-50"
                        @click="selectPerson(person)"
                    >
                        {{ person.full_name }}
                    </button>
                </div>
            </div>

            <div v-if="badgeLoginEnabled" class="space-y-2">
                <p class="text-center text-sm text-gray-600">
                    {{
                        requireBadgeAndPin
                            ? $t('Pages.Auth.text.scan_your_badge_to')
                            : $t('Pages.Auth.text.or_scan_your_badge')
                    }}
                </p>
                <p v-if="badgeError" class="text-center text-sm text-red-600">{{ badgeError }}</p>
                <div class="flex gap-2">
                    <input
                        ref="badgeEl"
                        v-model="badgeInput"
                        type="text"
                        :disabled="badgeScanning"
                        :placeholder="$t('Pages.Auth.placeholder.scan_badge_or_type')"
                        class="flex-1 rounded-md border-gray-300 shadow-sm"
                        @keydown.enter.prevent="submitBadge"
                    />
                    <ScanButton :target="() => badgeEl" />
                </div>
            </div>

            <div v-if="!requireBadgeAndPin || !badgeLoginEnabled" class="border-t pt-2 text-center">
                <Link :href="route('login', { email: 1 })" class="text-sm text-gray-500 underline">
                    {{ $t('Pages.Auth.link.log_in_with_email', {}) }}
                </Link>
            </div>
        </div>

        <!-- ======================= PIN ENTRY ======================= -->
        <div v-else class="space-y-4 text-center">
            <button class="text-sm text-gray-500" @click="cancelSelection">{{ $t('Pages.text.larr_back', {}) }}</button>
            <p class="text-sm text-gray-600">{{ selectedPerson.full_name }}</p>
            <p class="text-xs text-gray-500">{{ $t('Pages.Auth.text.enter_your_pin', {}) }}</p>

            <div class="flex justify-center gap-2">
                <input
                    v-for="(digit, index) in pinDigits"
                    :key="index"
                    :ref="(el) => (pinInputs[index] = el)"
                    type="password"
                    inputmode="numeric"
                    maxlength="1"
                    :value="digit"
                    :disabled="pinSubmitting"
                    class="h-14 w-12 rounded-md border-gray-300 text-center text-xl shadow-sm"
                    @input="onDigitInput(index, $event)"
                    @keydown="onDigitKeydown(index, $event)"
                />
            </div>

            <p v-if="pinError" class="text-sm text-red-600">{{ pinError }}</p>
            <p v-if="pinSubmitting" class="text-sm text-gray-500">{{ $t('Commons.button.checking', {}) }}</p>
        </div>
    </GuestLayout>
</template>
