<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- ThisDevice.vue

	PIN Login on This Device (profile menu; ThisDeviceController). Shows whether the device you're
	using is approved for PIN login, and lets you ask for it — with an optional station name and
	reason. Someone with manage-trusted-devices approves it right here; anyone else's request goes to
	Setup > PIN Login for an approver. The request records this device's IP address, browser and OS.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import { Head, Link } from '@inertiajs/vue3';
import { ref, computed, onMounted } from 'vue';
import axios from 'axios';
import { t } from '@/i18n';

defineProps({
    breadcrumb: { type: Array },
});

const status = ref(null);
const error = ref(null);
const notice = ref(null);
const busy = ref(false);
const form = ref({ label: '', reason: '' });

const device = computed(() => status.value?.device);
// A request can be made (or re-made) unless the device is already approved.
const canAsk = computed(() => !device.value || device.value.status !== 'approved');

async function load() {
    try {
        status.value = (await axios.get('/json/this-device')).data;
        form.value.label = status.value.device?.label || '';
        form.value.reason = status.value.device?.status === 'pending' ? status.value.device.request_reason || '' : '';
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_check_this');
    }
}

async function submit() {
    error.value = notice.value = null;
    busy.value = true;
    try {
        status.value = (
            await axios.post('/json/this-device', {
                label: form.value.label || null,
                reason: form.value.reason || null,
            })
        ).data;
        notice.value =
            status.value.device.status === 'approved'
                ? t('Pages.text.this_device_is_approved')
                : t('Pages.text.request_sent_an_administrator');
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_send_the_2');
    } finally {
        busy.value = false;
    }
}

function when(value) {
    return value ? new Date(value).toLocaleString() : '';
}

onMounted(load);
</script>

<template>
    <Head :title="$t('Pages.title.pin_login_on_this')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-2xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Pages.heading.pin_login_on_this', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>
            <p v-if="!status && !error" class="text-gray-500">{{ $t('Pages.text.checking_this_device', {}) }}</p>

            <template v-if="status">
                <section class="space-y-3 rounded-lg bg-white p-6 shadow">
                    <h2 class="text-lg font-semibold">{{ $t('Commons.heading.this_device', {}) }}</h2>
                    <div class="space-y-1 text-sm">
                        <div v-if="!device" class="text-gray-700">{{ $t('Pages.text.not_set_up_for', {}) }}</div>
                        <template v-else>
                            <div>
                                <span class="font-semibold">{{
                                    device.label || $t('Commons.text.unnamed_station')
                                }}</span>
                                —
                                <span v-if="device.status === 'approved'" class="font-semibold text-green-700"
                                    >approved</span
                                >
                                <span v-else-if="device.status === 'pending'" class="font-semibold text-amber-700">{{
                                    $t('Pages.text.waiting_for_approval', {})
                                }}</span>
                                <span v-else-if="device.status === 'denied'" class="font-semibold text-red-700">{{
                                    $t('Commons.text.request_denied', {})
                                }}</span>
                                <span v-else class="font-semibold text-gray-600">revoked</span>
                            </div>
                            <div v-if="device.status === 'pending'" class="text-gray-600">
                                {{ $t('Commons.text.requested') }} {{ when(device.requested_at)
                                }}<template v-if="device.requester"> by {{ device.requester }}</template
                                >.
                            </div>
                            <div v-if="device.status === 'approved' && device.approver" class="text-gray-600">
                                {{ $t('Commons.text.approved_by') }} {{ device.approver }}
                                {{ when(device.approved_at) }}.
                            </div>
                        </template>
                        <div class="pt-1 text-xs text-gray-500">
                            {{
                                [status.detected.browser, status.detected.os].filter(Boolean).join(' on ') ||
                                $t('Commons.text.unknown_browser')
                            }}
                            {{ $t('Pages.text.ip_address') }}
                            <span class="font-mono">{{ status.detected.ip_address }}</span>
                        </div>
                    </div>

                    <p
                        v-if="!status.pin_login_enabled"
                        class="rounded border border-amber-200 bg-amber-50 px-3 py-2 text-sm text-amber-800"
                    >
                        {{ $t('Pages.text.pin_login_is_switched', {}) }}
                    </p>
                    <p v-if="device?.status === 'approved' && !status.has_pin" class="text-sm text-gray-700">
                        {{ $t('Pages.text.to_use_it_yourself', {}) }}
                        <Link :href="route('profile.edit')" class="text-blue-600 underline">{{
                            $t('Commons.link.profile', {})
                        }}</Link>.
                    </p>
                </section>

                <section v-if="canAsk" class="space-y-4 rounded-lg bg-white p-6 shadow">
                    <h2 class="text-lg font-semibold">
                        {{
                            status.can_approve
                                ? $t('Pages.heading.approve_this_device')
                                : device?.status === 'pending'
                                  ? $t('Pages.heading.update_your_request')
                                  : $t('Pages.heading.ask_for_pin_login')
                        }}
                    </h2>
                    <p class="text-sm text-gray-700">
                        <template v-if="status.can_approve">{{
                            $t('Pages.text.you_can_approve_devices', {})
                        }}</template>
                        <template v-else>{{ $t('Pages.text.an_administrator_will_see', {}) }}</template>
                        {{ $t('Pages.text.both_fields_are_optional', {}) }}
                    </p>
                    <form class="space-y-4 text-sm" @submit.prevent="submit">
                        <label class="block">
                            <span class="text-gray-700">{{ $t('Commons.text.station_name', {}) }}</span>
                            <input
                                v-model="form.label"
                                maxlength="255"
                                :placeholder="$t('Pages.placeholder.e_g_sorting_station')"
                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                            />
                        </label>
                        <label class="block">
                            <span class="text-gray-700">{{ $t('Commons.text.reason', {}) }}</span>
                            <textarea
                                v-model="form.reason"
                                rows="2"
                                maxlength="1000"
                                :placeholder="$t('Pages.placeholder.e_g_shared_tablet')"
                                class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                            ></textarea>
                        </label>
                        <PrimaryButton :disabled="busy">
                            {{
                                busy
                                    ? $t('Commons.button.sending')
                                    : status.can_approve
                                      ? $t('Pages.button.approve_this_device')
                                      : device?.status === 'pending'
                                        ? $t('Commons.button.update_request')
                                        : $t('Pages.button.request_pin_login')
                            }}
                        </PrimaryButton>
                    </form>
                    <p class="text-xs text-gray-500">
                        {{ $t('Pages.text.this_records_the_device', {}) }}
                    </p>
                </section>
            </template>
        </div>
    </AuthenticatedLayout>
</template>
