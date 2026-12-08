<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- ActiveSessions.vue

	"Who's logged in" admin view (permission: admin-system) — read-only list
	of currently active sessions (active in the last 15 minutes) with each
	person's last page and how long ago they were last seen, so an admin can
	check whether anyone's actively working before pushing an update or
	restarting a service.

	Polls /json/active-sessions every 60s — cheap enough not to need push
	(see TrackSessionActivity / ActiveSessionController). A fresh login shows
	up on the very next poll; a logout ages out of the 15-minute window
	rather than being detected explicitly.

	Below the active-sessions table is a separate, permanent Login History
	section (LoginHistory model, /json/login-history) — one row per person
	showing their most recent successful login (both password and
	PIN-unlock), which unlike the table above never ages out. Tap a row to
	expand that person's full login history (fetched on demand via
	/json/login-history?person_id=...) rather than pre-loading every login
	for every person up front.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import axios from 'axios';
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { uaSummary } from '@/userAgent';
import { t } from '@/i18n';

defineProps({
    breadcrumb: {
        type: Array,
    },
});

const sessions = ref([]);
const activeWindowMinutes = ref(15);
const error = ref('');
const loading = ref(true);
const lastRefreshed = ref(null);

const history = ref([]);
const historyError = ref('');
const historyLoading = ref(true);

const expandedPersonId = ref(null);
const personHistory = ref([]);
const personHistoryError = ref('');
const personHistoryLoading = ref(false);

let pollTimer = null;

async function fetchSessions() {
    try {
        const response = await axios.get('/json/active-sessions');
        sessions.value = response.data.sessions;
        activeWindowMinutes.value = response.data.active_window_minutes;
        lastRefreshed.value = new Date();
        error.value = '';
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_load_active');
    } finally {
        loading.value = false;
    }
}

async function fetchHistory() {
    try {
        const response = await axios.get('/json/login-history');
        history.value = response.data.history;
        historyError.value = '';
    } catch (e) {
        historyError.value = e.response?.data?.message || t('Pages.text.could_not_load_login');
    } finally {
        historyLoading.value = false;
    }
}

function agoText(iso) {
    const seconds = Math.max(0, Math.round((Date.now() - new Date(iso).getTime()) / 1000));
    if (seconds < 60) return t('Commons.text.p0_s_ago', { p0: seconds });
    const minutes = Math.round(seconds / 60);
    return t('Commons.text.p0_m_ago', { p0: minutes });
}

// Tap-to-expand for the raw user-agent string, keyed by login_history id —
// separate from expandedPersonId (which expands a person's full history)
// so tapping one doesn't fight with the other.
const expandedUserAgentIds = ref(new Set());
function toggleUserAgent(id) {
    const next = new Set(expandedUserAgentIds.value);
    if (next.has(id)) next.delete(id);
    else next.add(id);
    expandedUserAgentIds.value = next;
}

function methodLabel(method) {
    return method === 'pin' ? t('Commons.text.pin_unlock') : t('Commons.text.password');
}

async function toggleExpanded(entry) {
    if (expandedPersonId.value === entry.person_id) {
        expandedPersonId.value = null;
        return;
    }

    expandedPersonId.value = entry.person_id;
    personHistory.value = [];
    personHistoryError.value = '';
    personHistoryLoading.value = true;

    try {
        const response = await axios.get('/json/login-history', {
            params: { person_id: entry.person_id, limit: 200 },
        });
        personHistory.value = response.data.history;
    } catch (e) {
        personHistoryError.value = e.response?.data?.message || t('Pages.text.could_not_load_login');
    } finally {
        personHistoryLoading.value = false;
    }
}

onMounted(() => {
    fetchSessions();
    fetchHistory();
    pollTimer = setInterval(fetchSessions, 60000);
});
onUnmounted(() => {
    if (pollTimer) clearInterval(pollTimer);
});

const sortedSessions = computed(() =>
    [...sessions.value].sort((a, b) => new Date(b.last_activity) - new Date(a.last_activity)),
);
</script>

<template>
    <Head :title="$t('Commons.title.user_activity')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Commons.heading.user_activity', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>

            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <div class="flex flex-wrap items-center justify-between gap-x-4 gap-y-1">
                    <h2 class="text-lg font-semibold">
                        {{ $t('Pages.heading.active_in_the_last') }} {{ activeWindowMinutes }}
                        {{ $t('Commons.heading.minutes') }}
                        <span class="font-normal text-gray-400">({{ sortedSessions.length }})</span>
                    </h2>
                    <span v-if="lastRefreshed" class="text-xs text-gray-400">
                        {{ $t('Commons.text.updated') }} {{ lastRefreshed.toLocaleTimeString() }}
                    </span>
                </div>

                <div v-if="loading" class="text-gray-500">{{ $t('Commons.text.loading', {}) }}</div>
                <div v-else-if="sortedSessions.length === 0" class="text-gray-500">
                    {{ $t('Pages.text.nobody_s_currently_active', {}) }}
                </div>

                <div v-else class="overflow-x-auto">
                    <table class="min-w-full text-sm">
                        <thead>
                            <tr class="border-b text-left text-gray-500">
                                <th class="py-2 pr-4">{{ $t('Commons.button.name', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Commons.text.role', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Commons.text.last_page', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Commons.text.last_active', {}) }}</th>
                                <th class="py-2 pr-4">IP</th>
                            </tr>
                        </thead>
                        <tbody>
                            <tr v-for="(session, i) in sortedSessions" :key="i" class="border-b last:border-0">
                                <td class="py-2 pr-4 font-medium">{{ session.name }}</td>
                                <td class="py-2 pr-4 text-gray-600">{{ session.roles.join(', ') || '—' }}</td>
                                <td class="py-2 pr-4 font-mono text-xs text-gray-600">/{{ session.last_url || '—' }}</td>
                                <td class="py-2 pr-4 text-gray-600">{{ agoText(session.last_activity) }}</td>
                                <td class="py-2 pr-4 font-mono text-xs text-gray-400">{{ session.ip_address }}</td>
                            </tr>
                        </tbody>
                    </table>
                </div>

                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.someone_who_logs_out') }} {{ activeWindowMinutes
                    }}{{ $t('Pages.text.minute_window_on_its') }}
                </p>
            </section>

            <section class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">
                    {{ $t('Commons.heading.login_history', {}) }}
                    <span class="font-normal text-gray-400">({{ history.length }})</span>
                </h2>

                <div v-if="historyError" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">
                    {{ historyError }}
                </div>

                <div v-if="historyLoading" class="text-gray-500">{{ $t('Commons.text.loading', {}) }}</div>
                <div v-else-if="history.length === 0" class="text-gray-500">
                    {{ $t('Pages.text.no_logins_recorded_yet', {}) }}
                </div>

                <div v-else class="overflow-x-auto">
                    <table class="min-w-full text-sm">
                        <thead>
                            <tr class="border-b text-left text-gray-500">
                                <th class="py-2 pr-4">{{ $t('Commons.button.name', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Commons.text.method', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Commons.button.last_login', {}) }}</th>
                                <th class="py-2 pr-4">{{ $t('Pages.text.device_browser', {}) }}</th>
                                <th class="py-2 pr-4">IP</th>
                            </tr>
                        </thead>
                        <tbody>
                            <template v-for="entry in history" :key="entry.id">
                                <tr
                                    class="cursor-pointer border-b last:border-0 hover:bg-gray-50"
                                    @click="toggleExpanded(entry)"
                                >
                                    <td class="py-2 pr-4 font-medium">
                                        <span class="inline-block w-3 text-gray-400">{{
                                            expandedPersonId === entry.person_id ? '▾' : '▸'
                                        }}</span>
                                        {{ entry.name }}
                                    </td>
                                    <td class="py-2 pr-4 text-gray-600">{{ methodLabel(entry.method) }}</td>
                                    <td class="py-2 pr-4 text-gray-600">
                                        {{ new Date(entry.logged_in_at).toLocaleString() }}
                                    </td>
                                    <td
                                        class="max-w-[16rem] cursor-pointer py-2 pr-4 text-xs text-gray-400"
                                        :title="entry.user_agent"
                                        @click.stop="toggleUserAgent(entry.id)"
                                    >
                                        <span v-if="expandedUserAgentIds.has(entry.id)" class="whitespace-normal break-all">
                                            {{ entry.user_agent || '—' }}
                                        </span>
                                        <span v-else class="block truncate hover:text-gray-600">{{
                                            uaSummary(entry.user_agent)
                                        }}</span>
                                    </td>
                                    <td class="py-2 pr-4 font-mono text-xs text-gray-400">{{ entry.ip_address || '—' }}</td>
                                </tr>
                                <tr v-if="expandedPersonId === entry.person_id" class="border-b bg-gray-50 last:border-0">
                                    <td colspan="5" class="py-3 px-4">
                                        <div v-if="personHistoryError" class="text-xs text-red-800">
                                            {{ personHistoryError }}
                                        </div>
                                        <div v-else-if="personHistoryLoading" class="text-xs text-gray-500">
                                            {{ $t('Commons.text.loading', {}) }}
                                        </div>
                                        <table v-else class="min-w-full text-xs">
                                            <thead>
                                                <tr class="border-b text-left text-gray-500">
                                                    <th class="py-1 pr-4">{{ $t('Commons.text.method', {}) }}</th>
                                                    <th class="py-1 pr-4">{{ $t('Commons.text.logged_in', {}) }}</th>
                                                    <th class="py-1 pr-4">{{ $t('Pages.text.device_browser', {}) }}</th>
                                                    <th class="py-1 pr-4">IP</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                <tr
                                                    v-for="past in personHistory"
                                                    :key="past.id"
                                                    class="border-b last:border-0"
                                                >
                                                    <td class="py-1 pr-4 text-gray-600">{{ methodLabel(past.method) }}</td>
                                                    <td class="py-1 pr-4 text-gray-600">
                                                        {{ new Date(past.logged_in_at).toLocaleString() }}
                                                    </td>
                                                    <td
                                                        class="max-w-[16rem] cursor-pointer py-1 pr-4 text-gray-400"
                                                        :title="past.user_agent"
                                                        @click="toggleUserAgent(past.id)"
                                                    >
                                                        <span
                                                            v-if="expandedUserAgentIds.has(past.id)"
                                                            class="whitespace-normal break-all"
                                                        >
                                                            {{ past.user_agent || '—' }}
                                                        </span>
                                                        <span v-else class="block truncate hover:text-gray-600">{{
                                                            uaSummary(past.user_agent)
                                                        }}</span>
                                                    </td>
                                                    <td class="py-1 pr-4 font-mono text-gray-400">
                                                        {{ past.ip_address || '—' }}
                                                    </td>
                                                </tr>
                                            </tbody>
                                        </table>
                                    </td>
                                </tr>
                            </template>
                        </tbody>
                    </table>
                </div>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
