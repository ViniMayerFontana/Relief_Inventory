<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- Join.vue

	Trainee self sign-up (TraineeSignupController), opened on people's own phones from a QR code
	during the project overview. Public, and only in a training warehouse. Name is all that's
	required; everything else is optional follow-up. Never logs anyone in. Turnstile renders
	automatically from its class when enabled, the same way PublicForm.vue does.
-->

<script setup>
import { Head } from '@inertiajs/vue3';
import { ref, reactive, onMounted } from 'vue';
import axios from 'axios';
import { t } from '@/i18n';

const props = defineProps({
    open: { type: Boolean, default: false },
    turnstile_enabled: { type: Boolean, default: false },
    turnstile_site_key: { type: String, default: null },
    turnstile_unavailable: { type: Boolean, default: false },
});

const blank = () => ({
    first_name: '',
    last_name: '',
    email: '',
    phone: '',
    wants_updates: false,
    help_volunteer: false,
    help_software: false,
    help_organization: false,
    help_other: false,
    recommend: '',
    comments: '',
});
const form = reactive(blank());
const errors = ref({});
const message = ref(null);
const submitting = ref(false);
const done = ref(null);

const helpOptions = [
    ['help_volunteer', t('Pages.text.volunteer_at_a_warehouse')],
    ['help_software', t('Pages.text.help_with_the_software')],
    ['help_organization', t('Pages.text.bring_this_to_my')],
    ['help_other', t('Pages.text.some_other_way')],
];

onMounted(() => {
    if (!props.turnstile_enabled) return;
    const script = document.createElement('script');
    script.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js';
    script.async = true;
    document.head.appendChild(script);
});

async function submit() {
    errors.value = {};
    message.value = null;
    submitting.value = true;
    const payload = { ...form };
    for (const key of ['email', 'phone', 'recommend', 'comments']) {
        if (!payload[key]) payload[key] = null;
    }
    if (props.turnstile_enabled) {
        payload['cf-turnstile-response'] = document.querySelector("[name='cf-turnstile-response']")?.value || '';
    }
    try {
        const { data } = await axios.post('/join', payload);
        done.value = data.first_name;
    } catch (e) {
        errors.value = e.response?.data?.errors || {};
        message.value =
            e.response?.status === 422
                ? t('Pages.text.please_check_the_highlighted')
                : e.response?.data?.message || t('Pages.text.something_went_wrong_please');
        if (props.turnstile_enabled && window.turnstile) window.turnstile.reset();
    } finally {
        submitting.value = false;
    }
}

function again() {
    Object.assign(form, blank());
    done.value = null;
    if (props.turnstile_enabled && window.turnstile) window.turnstile.reset();
}
</script>

<template>
    <Head :title="$t('Pages.title.sign_up_for_training')" />
    <div class="min-h-screen bg-gray-100 py-6 px-4">
        <div class="mx-auto max-w-md space-y-5 rounded-lg bg-white p-5 shadow">
            <div class="text-center">
                <h1 class="text-2xl font-bold text-gray-800">{{ $t('Pages.heading.sign_up_for_training', {}) }}</h1>
            </div>

            <p v-if="!open" class="text-center text-gray-600">{{ $t('Pages.text.sign_up_is_closed', {}) }}</p>

            <!-- ======================= THANK YOU ======================= -->
            <div v-else-if="done" class="space-y-4 text-center">
                <p class="text-lg text-gray-800">
                    {{ $t('Commons.heading.thank_you') }} {{ done }}{{ $t('Pages.text.you_re_signed_up') }}
                </p>
                <button type="button" class="text-sm text-gray-500 underline" @click="again">
                    {{ $t('Pages.button.sign_up_someone_else', {}) }}
                </button>
            </div>

            <!-- ======================= FORM ======================= -->
            <form v-else class="space-y-5" @submit.prevent="submit">
                <div class="grid grid-cols-2 gap-3">
                    <label class="block">
                        <span class="text-sm text-gray-700">{{ $t('Commons.placeholder.first_name', {}) }}</span>
                        <input
                            v-model="form.first_name"
                            required
                            autocomplete="given-name"
                            autocapitalize="words"
                            class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                        />
                        <span v-if="errors.first_name" class="text-xs text-red-600">{{ errors.first_name[0] }}</span>
                    </label>
                    <label class="block">
                        <span class="text-sm text-gray-700">{{ $t('Commons.placeholder.last_name', {}) }}</span>
                        <input
                            v-model="form.last_name"
                            required
                            autocomplete="family-name"
                            autocapitalize="words"
                            class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                        />
                        <span v-if="errors.last_name" class="text-xs text-red-600">{{ errors.last_name[0] }}</span>
                    </label>
                </div>

                <div class="space-y-3">
                    <p class="text-xs font-semibold uppercase text-gray-500">{{ $t('Commons.text.optional', {}) }}</p>
                    <label class="block">
                        <span class="text-sm text-gray-700">{{ $t('Commons.text.email_2', {}) }}</span>
                        <input
                            v-model="form.email"
                            type="email"
                            autocomplete="email"
                            inputmode="email"
                            class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                        />
                        <span v-if="errors.email" class="text-xs text-red-600">{{ errors.email[0] }}</span>
                    </label>
                    <label class="block">
                        <span class="text-sm text-gray-700">{{ $t('Commons.placeholder.phone', {}) }}</span>
                        <input
                            v-model="form.phone"
                            type="tel"
                            autocomplete="tel"
                            inputmode="tel"
                            class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                        />
                    </label>
                    <label class="flex items-start gap-3 py-1">
                        <input
                            v-model="form.wants_updates"
                            type="checkbox"
                            class="mt-1 h-5 w-5 rounded border-gray-300"
                        />
                        <span class="text-sm text-gray-800">{{ $t('Pages.text.email_me_updates_about', {}) }}</span>
                    </label>
                </div>

                <div class="space-y-2">
                    <p class="text-sm font-medium text-gray-800">{{ $t('Pages.text.would_you_like_to', {}) }}</p>
                    <label v-for="[key, label] in helpOptions" :key="key" class="flex items-start gap-3 py-1">
                        <input v-model="form[key]" type="checkbox" class="mt-1 h-5 w-5 rounded border-gray-300" />
                        <span class="text-sm text-gray-800">{{ label }}</span>
                    </label>
                </div>

                <label class="block">
                    <span class="text-sm font-medium text-gray-800">{{
                        $t('Pages.text.know_someone_who_could', {})
                    }}</span>
                    <span class="block text-xs text-gray-500">{{ $t('Pages.text.their_name_and_how', {}) }}</span>
                    <input
                        v-model="form.recommend"
                        class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                    />
                </label>

                <label class="block">
                    <span class="text-sm text-gray-700">{{ $t('Pages.text.anything_else', {}) }}</span>
                    <textarea
                        v-model="form.comments"
                        rows="2"
                        class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                    ></textarea>
                </label>

                <div v-if="turnstile_enabled" class="cf-turnstile" :data-sitekey="turnstile_site_key"></div>
                <p
                    v-if="turnstile_unavailable"
                    class="rounded border border-amber-300 bg-amber-50 p-3 text-sm text-amber-900"
                >
                    {{ $t('Pages.text.sign_up_can_t', {}) }}
                </p>
                <p v-if="message" class="text-sm text-red-600">{{ message }}</p>

                <button
                    type="submit"
                    :disabled="submitting || turnstile_unavailable"
                    class="w-full rounded-md bg-blue-600 py-3 text-lg font-semibold text-white hover:bg-blue-700 disabled:opacity-50"
                >
                    {{ submitting ? $t('Commons.button.signing_up') : $t('Commons.button.sign_up') }}
                </button>
                <p class="text-center text-xs text-gray-500">{{ $t('Pages.text.we_ll_only_use', {}) }}</p>
            </form>
        </div>
    </div>
</template>
