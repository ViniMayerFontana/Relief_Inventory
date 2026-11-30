<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- FeedbackReportModal.vue

	"Report an Issue" — opened from the profile menu (AuthenticatedLayout.vue)
	or from the feedback banner (Banner.vue). Captures page context
	automatically (current URL/title, browser) and, with the reporter's
	explicit opt-in via the checkbox, a DOM screenshot of the current page
	(html2canvas — client-side render, no OS-level screen-share prompt).
	Submits to POST /json/feedback-reports; FeedbackReportController emails
	the developer notification list and stores the report for triage on
	/setup/feedback.

	Screenshot timing: captured the moment `show` turns true, BEFORE the
	dialog itself becomes visible (a short delay lets the profile dropdown's
	close animation finish first) — the dialog only opens (dialogVisible)
	once capture is done. Capturing after the dialog is open would photograph
	the dialog's own gray backdrop instead of the page the reporter is
	actually reporting on.
-->

<script setup>
import { ref, watch } from 'vue';
import { usePage } from '@inertiajs/vue3';
import Modal from '@/Components/Modal.vue';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import SecondaryButton from '@/Components/SecondaryButton.vue';
import axios from 'axios';

const props = defineProps({
    show: { type: Boolean, default: false },
});
const emit = defineEmits(['close']);

const page = usePage();

const dialogVisible = ref(false);
const type = ref('bug');
const message = ref('');
const urgent = ref(false);
const includeScreenshot = ref(true);
const screenshotBlob = ref(null);
const capturingScreenshot = ref(false);
const submitting = ref(false);
const error = ref(null);
const submitted = ref(false);
const pageTitle = ref('');

watch(
    () => props.show,
    async (show) => {
        if (show) {
            type.value = 'bug';
            message.value = '';
            urgent.value = false;
            includeScreenshot.value = true;
            screenshotBlob.value = null;
            error.value = null;
            submitted.value = false;
            pageTitle.value = document.title;

            capturingScreenshot.value = true;
            screenshotBlob.value = await captureScreenshot();
            capturingScreenshot.value = false;

            dialogVisible.value = true;
        } else {
            dialogVisible.value = false;
        }
    },
);

function close() {
    if (!submitting.value) {
        emit('close');
    }
}

async function submit() {
    if (!message.value.trim()) {
        error.value = 'Please describe the issue or idea.';
        return;
    }

    submitting.value = true;
    error.value = null;

    try {
        const formData = new FormData();
        formData.append('type', type.value);
        formData.append('message', message.value);
        formData.append('urgent', urgent.value ? '1' : '0');
        formData.append('page_url', window.location.href);
        formData.append('page_title', document.title || '');

        if (includeScreenshot.value && screenshotBlob.value) {
            formData.append('screenshot', screenshotBlob.value, 'screenshot.png');
        }

        await axios.post('/json/feedback-reports', formData);
        submitted.value = true;
    } catch (e) {
        error.value = e.response?.data?.message || 'Could not submit your report — please try again.';
    } finally {
        submitting.value = false;
    }
}

// A short delay lets the profile dropdown's own close animation finish so
// it doesn't end up in the captured image, before we snapshot the page
// exactly as the reporter is actually seeing it (dialog not open yet).
function wait(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
}

async function captureScreenshot() {
    try {
        await wait(150);
        const { default: html2canvas } = await import('html2canvas');
        const canvas = await html2canvas(document.body, { logging: false, useCORS: true });

        return await new Promise((resolve) => canvas.toBlob((blob) => resolve(blob), 'image/png'));
    } catch (e) {
        // Screenshot is a nice-to-have — never block submission on it.
        console.error('Screenshot capture failed', e);

        return null;
    }
}
</script>

<template>
    <Modal :show="dialogVisible" max-width="lg" @close="close">
        <div class="space-y-4 p-6">
            <h2 class="text-lg font-semibold">{{ $t('Components.heading.report_an_issue', {}) }}</h2>

            <template v-if="submitted">
                <div class="rounded border border-green-400 bg-green-100 px-4 py-3 text-sm text-green-800">
                    {{ $t('Components.text.thanks_your_report_was') }}
                    {{ page.props.auth.user.email }} {{ $t('Components.text.when_there_s_an') }}
                </div>
                <div class="flex justify-end">
                    <SecondaryButton @click="close">{{ $t('Commons.button.close', {}) }}</SecondaryButton>
                </div>
            </template>

            <template v-else>
                <div class="flex gap-4 text-sm">
                    <label class="flex items-center gap-2">
                        <input v-model="type" type="radio" value="bug" />
                        {{ $t('Commons.label.bug_report', {}) }}
                    </label>
                    <label class="flex items-center gap-2">
                        <input v-model="type" type="radio" value="feature" />
                        {{ $t('Commons.label.feature_idea', {}) }}
                    </label>
                </div>

                <textarea
                    v-model="message"
                    rows="5"
                    class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                    :placeholder="$t('Components.placeholder.what_happened_or_what')"
                ></textarea>

                <label class="flex items-center gap-2 text-sm text-gray-700">
                    <input v-model="urgent" type="checkbox" />
                    {{ $t('Components.label.urgent_this_is_blocking', {}) }}
                </label>

                <label class="flex items-center gap-2 text-sm text-gray-700">
                    <input
                        v-model="includeScreenshot"
                        type="checkbox"
                        :disabled="capturingScreenshot || !screenshotBlob"
                    />
                    <span v-if="capturingScreenshot">{{ $t('Commons.text.capturing_screenshot', {}) }}</span>
                    <span v-else-if="screenshotBlob">{{ $t('Components.text.attach_a_screenshot_of', {}) }}</span>
                    <span v-else>{{ $t('Commons.text.screenshot_unavailable', {}) }}</span>
                </label>

                <p class="text-xs text-gray-500">
                    We automatically include the page you're on ({{ pageTitle }}) and your browser info to help us track
                    this down.
                </p>

                <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-sm text-red-800">
                    {{ error }}
                </div>

                <div class="flex justify-end gap-3">
                    <SecondaryButton :disabled="submitting" @click="close">{{
                        $t('Commons.button.cancel', {})
                    }}</SecondaryButton>
                    <PrimaryButton :disabled="submitting" @click="submit">
                        {{ submitting ? 'Submitting…' : 'Submit Report' }}
                    </PrimaryButton>
                </div>
            </template>
        </div>
    </Modal>
</template>
