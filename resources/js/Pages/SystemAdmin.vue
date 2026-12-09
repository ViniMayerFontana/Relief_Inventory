<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- SystemAdmin.vue

	Warehouse Backups (/setup/system) — backups and keys for the current warehouse. (Software updates, offline mode and
	whole-instance backups are on Instance Admin, /setup/instance, InstanceAdmin.vue.) Each section is shown only when
	the person holds its permission:

	  manage-backups   Create a backup zip (database, or database + uploaded files), list / download / delete them, and this
	                   warehouse's snapshot schedule: hourly / daily / weekly / monthly tiers and how many of each to keep
	                   (BackupController::schedule / updateSchedule, BackupSchedule). The same page and schedule serve a Docker
	                   install (the scheduler container asks every hour) and a bare-metal one (its systemd timer runs
	                   scripts/update.sh --scheduled, which asks the same command).
	  admin-system     Rolling the warehouse back to a listed backup (password re-entry; progress shows here, polled from
	                   /w/<id>/restore-status).
	  view-app-key     Reveal the warehouse key (password re-entry).

	Server half: BackupController (zips, schedule, rollback, key).
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import { currentWarehouseId } from '@/bootstrap';
import axios from 'axios';
import { computed, onMounted, onUnmounted, ref } from 'vue';
import { t } from '@/i18n';

const props = defineProps({
    breadcrumb: { type: Array },
    canAdminSystem: { type: Boolean, default: false },
    canManageBackups: { type: Boolean, default: false },
    canViewAppKey: { type: Boolean, default: false },
});

const error = ref('');
const notice = ref('');

function fail(e, fallback) {
    error.value = e.response?.data?.errors
        ? Object.values(e.response.data.errors).flat().join(' ')
        : e.response?.data?.message || fallback;
}

// ---- Backup zips (manage-backups) ----
const records = ref(null);
const keepDays = ref(14);
const scope = ref('database');
const starting = ref(false);
const confirmingDelete = ref(null);
let backupTimer = null;

const active = computed(() => (records.value || []).find((r) => r.status === 'queued' || r.status === 'running'));
const scopeNames = computed(() => ({
    database: t('Commons.text.database_only_2'),
    full: t('Pages.text.database_plus_files'),
    storage: t('Commons.text.files_only'),
}));

// quiet: the background poll. It keeps running during an update, when every request gets the
// maintenance-mode 503 (or a 502 while PHP restarts) — that's expected, not something to show.
async function loadBackups({ quiet = false } = {}) {
    try {
        const { data } = await axios.get('/json/backups');
        records.value = data.records;
        keepDays.value = data.keep_days;
        schedule.value = data.schedule;
        // The form is filled once (and again after a save); the 4-second poll must not overwrite what is being typed.
        if (!form.value) form.value = scheduleForm(data.schedule);
    } catch (e) {
        if (!quiet) fail(e, t('Pages.text.could_not_load_the_6'));
    }
}

// ---- Snapshot schedule (manage-backups; Docker, where the scheduler container asks every hour) ----
const schedule = ref(null);
const form = ref(null);
const savingSchedule = ref(false);
const scheduleSaved = ref(false);
const tierNames = computed(() => ({
    hourly: t('Commons.label.hourly'),
    daily: t('Commons.label.daily'),
    weekly: t('Commons.label.weekly'),
    monthly: t('Commons.label.monthly'),
}));
const weekdays = computed(() => [
    t('Commons.text.sunday'),
    t('Commons.text.monday'),
    t('Commons.text.tuesday'),
    t('Commons.text.wednesday'),
    t('Commons.text.thursday'),
    t('Commons.text.friday'),
    t('Commons.text.saturday'),
]);

const scheduleForm = (s) => ({
    hourly_enabled: !!s.hourly_enabled,
    hourly_keep: s.hourly_keep,
    daily_enabled: !!s.daily_enabled,
    daily_hour: s.daily_hour,
    daily_keep: s.daily_keep,
    daily_with_files: !!s.daily_with_files,
    weekly_enabled: !!s.weekly_enabled,
    weekly_dow: s.weekly_dow,
    weekly_keep: s.weekly_keep,
    weekly_with_files: !!s.weekly_with_files,
    monthly_enabled: !!s.monthly_enabled,
    monthly_keep: s.monthly_keep,
    monthly_with_files: !!s.monthly_with_files,
});

// An upper bound: every kept snapshot as big as the latest backup. One zip often serves several tiers, so real use is usually lower.
const estimatedBytes = computed(() => {
    if (!form.value || !schedule.value?.last_size_bytes) return null;
    const kept = Object.keys(tierNames.value).reduce(
        (n, t) => n + (form.value[`${t}_enabled`] ? Number(form.value[`${t}_keep`]) || 0 : 0),
        0,
    );
    return kept * schedule.value.last_size_bytes;
});

async function saveSchedule() {
    error.value = '';
    notice.value = '';
    scheduleSaved.value = false;
    savingSchedule.value = true;
    try {
        const { data } = await axios.put('/json/backups/schedule', form.value);
        schedule.value = data;
        form.value = scheduleForm(data);
        scheduleSaved.value = true;
    } catch (e) {
        fail(e, t('Pages.text.could_not_save_the_8'));
    } finally {
        savingSchedule.value = false;
    }
}

const tiersOf = (r) => (r.tiers ? r.tiers.split(',') : []);

// ---- Roll back to a listed backup (admin-system; the restore engine, so it asks for the password) ----
const rollbackTarget = ref(null);
const rollbackPassword = ref('');
const rollingBack = ref(false);

function askRollback(record) {
    error.value = '';
    rollbackPassword.value = '';
    rollbackTarget.value = rollbackTarget.value?.id === record.id ? null : record;
}

// The rollback replaces the database, and the sessions with it, so progress comes from the status page that needs no login
// (RestoreController::status), the same one the restore page polls. Failures while the database is swapped are expected: keep asking.
const rollback = ref(null); // null, or the last status the server gave
let rollbackTimer = null;

async function confirmRollback() {
    error.value = '';
    rollingBack.value = true;
    try {
        await axios.post(`/json/backups/${rollbackTarget.value.id}/restore`, { password: rollbackPassword.value });
        rollbackTarget.value = null;
        rollback.value = { state: 'running', phase: t('Commons.text.starting_2'), percent: 1 };
        clearInterval(backupTimer); // the list can't be read while the database is replaced
        pollRollback();
    } catch (e) {
        fail(e, t('Pages.text.could_not_start_the'));
        rollingBack.value = false;
    } finally {
        rollbackPassword.value = '';
    }
}

function pollRollback() {
    const tick = async () => {
        try {
            const { data } = await axios.get(`/w/${currentWarehouseId() ?? ''}/restore-status`);
            if (data.state === 'running' || data.state === 'complete' || data.state === 'failed') rollback.value = data;
            if (data.state === 'complete' || data.state === 'failed') {
                clearInterval(rollbackTimer);
                rollingBack.value = false;
            }
        } catch {
            /* the database is being replaced; keep waiting */
        }
    };
    clearInterval(rollbackTimer);
    tick();
    rollbackTimer = setInterval(tick, 2000);
}

async function startBackup() {
    error.value = '';
    notice.value = '';
    starting.value = true;
    try {
        await axios.post('/json/backups', { scope: scope.value });
        notice.value = t('Pages.text.backup_started_you_can');
        await loadBackups();
    } catch (e) {
        fail(e, t('Pages.text.could_not_start_the_2'));
    } finally {
        starting.value = false;
    }
}

async function deleteBackup(record) {
    error.value = '';
    notice.value = '';
    if (confirmingDelete.value !== record.id) {
        confirmingDelete.value = record.id;
        return;
    }
    confirmingDelete.value = null;
    try {
        await axios.delete(`/json/backups/${record.id}`);
        await loadBackups();
    } catch (e) {
        fail(e, t('Pages.text.could_not_delete_that_3'));
    }
}

function formatSize(bytes) {
    if (bytes == null) return '';
    if (bytes > 1073741824) return `${(bytes / 1073741824).toFixed(2)} GB`;
    return bytes > 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.ceil(bytes / 1024)} KB`;
}

const when = (iso) => (iso ? new Date(iso).toLocaleString() : '');

// ---- Application key (view-app-key) ----
const keyPassword = ref('');
const revealedKey = ref('');
const revealing = ref(false);
const copied = ref(false);

async function revealKey() {
    error.value = '';
    notice.value = '';
    revealing.value = true;
    try {
        const { data } = await axios.post('/json/backups/app-key', { password: keyPassword.value });
        revealedKey.value = data.key;
    } catch (e) {
        fail(e, t('Pages.text.could_not_show_the'));
    } finally {
        keyPassword.value = '';
        revealing.value = false;
    }
}

function hideKey() {
    revealedKey.value = '';
    copied.value = false;
}

async function copyKey() {
    try {
        await navigator.clipboard.writeText(revealedKey.value);
        copied.value = true;
    } catch {
        copied.value = false;
    }
}

onMounted(async () => {
    if (props.canManageBackups) {
        await loadBackups();
        // Poll while a backup runs (and keep polling so a second admin's backup shows up).
        // Quiet: an update elsewhere puts the site in maintenance mode, and its 503s aren't worth showing.
        backupTimer = setInterval(() => {
            loadBackups({ quiet: true });
        }, 4000);
    }
});
onUnmounted(() => {
    clearInterval(backupTimer);
    clearInterval(rollbackTimer);
    hideKey();
});
</script>

<template>
    <Head :title="$t('Commons.title.warehouse_backups')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <h1 class="text-2xl font-bold">{{ $t('Commons.heading.warehouse_backups', {}) }}</h1>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <div v-if="notice" class="rounded border border-green-400 bg-green-100 px-4 py-3 text-green-800">
                {{ notice }}
            </div>

            <!-- A rollback in progress (everyone is signed out while the data is swapped) -->
            <section
                v-if="rollback"
                class="space-y-2 rounded-lg border-2 p-5 text-sm"
                :class="
                    rollback.state === 'failed'
                        ? 'border-red-400 bg-red-50 text-red-900'
                        : rollback.state === 'complete'
                          ? 'border-green-500 bg-green-50 text-green-900'
                          : 'border-blue-400 bg-blue-50 text-blue-900'
                "
            >
                <h2 class="text-base font-bold">
                    {{
                        rollback.state === 'failed'
                            ? $t('Pages.heading.the_rollback_did_not')
                            : rollback.state === 'complete'
                              ? $t('Commons.heading.rolled_back')
                              : $t('Pages.heading.rolling_back_this_warehouse')
                    }}
                </h2>
                <p v-if="rollback.state === 'running'">
                    {{ rollback.phase || $t('Commons.button.working') }}
                    <span v-if="rollback.percent">({{ rollback.percent }}%)</span>
                    {{ $t('Pages.text.keep_this_page_open', {}) }}
                </p>
                <p v-else-if="rollback.state === 'failed'">{{ rollback.error }}</p>
                <p v-else>
                    {{ $t('Pages.text.the_data_is_back') }}
                    {{
                        rollback.backup_created_at ? when(rollback.backup_created_at) : $t('Commons.text.that_backup')
                    }}. <a href="/login" class="font-semibold underline">{{ $t('Pages.link.sign_in_again', {}) }}</a>. A
                    copy of the data as it was just before is kept in this warehouse's backup folder (named
                    “before-rollback”) for {{ keepDays }} {{ $t('Pages.text.days') }}
                </p>
            </section>

            <!-- The key is not in any backup: say so, loudly, wherever backups are made or listed -->
            <section
                v-if="canAdminSystem || canManageBackups"
                class="space-y-2 rounded-lg border-2 border-red-400 bg-red-50 p-5 text-sm text-red-900"
            >
                <h2 class="text-base font-bold">{{ $t('Pages.heading.write_down_this_warehouse', {}) }}</h2>
                <p>
                    {{ $t('Pages.text.for_your_protection_no', {}) }}
                    <strong>{{ $t('Pages.text.you_need_a_copy', {}) }}</strong>
                    {{ $t('Pages.text.a_password_manager_or', {}) }}
                </p>
                <p v-if="canViewAppKey">
                    <a href="#application-key" class="font-semibold underline">{{
                        $t('Pages.link.show_the_warehouse_key', {})
                    }}</a>
                    {{ $t('Pages.text.and_record_it_now', {}) }}
                </p>
                <p v-else>{{ $t('Pages.text.an_administrator_who_can', {}) }}</p>
            </section>

            <!-- Create a backup -->
            <section v-if="canManageBackups" class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Pages.heading.create_a_backup', {}) }}</h2>
                <p class="text-sm text-gray-700">
                    {{ $t('Pages.text.a_backup_is_one', {}) }}
                </p>
                <fieldset class="space-y-2 text-sm" :disabled="!!active">
                    <label class="flex items-start gap-2">
                        <input v-model="scope" type="radio" value="database" class="mt-1 border-gray-300" />
                        <span>
                            <span class="text-gray-800">{{ $t('Commons.text.database_only', {}) }}</span>
                            <span class="block text-xs text-gray-500">{{
                                $t('Pages.text.everything_entered_in_the', {})
                            }}</span>
                        </span>
                    </label>
                    <label class="flex items-start gap-2">
                        <input v-model="scope" type="radio" value="full" class="mt-1 border-gray-300" />
                        <span>
                            <span class="text-gray-800">Database + uploaded files</span>
                            <span class="block text-xs text-gray-500">{{
                                $t('Pages.text.also_every_uploaded_file', {})
                            }}</span>
                        </span>
                    </label>
                </fieldset>
                <div class="flex items-center gap-4">
                    <PrimaryButton :disabled="starting || !!active" @click="startBackup">
                        {{
                            starting
                                ? $t('Commons.button.starting')
                                : active
                                  ? $t('Pages.button.a_backup_is_running')
                                  : $t('Pages.button.back_up_now')
                        }}
                    </PrimaryButton>
                </div>
                <div v-if="active" class="rounded border border-blue-300 bg-blue-50 px-4 py-3 text-sm text-blue-800">
                    {{
                        active.status === 'queued'
                            ? $t('Commons.button.starting')
                            : active.progress || $t('Commons.button.working')
                    }}
                    <span class="text-xs text-blue-700"
                        >(started {{ when(active.started_at || active.created_at) }})</span
                    >
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.backups_you_make_here') }} {{ keepDays }}
                    {{ $t('Pages.text.days_after_they_are') }} <strong>never</strong>
                    {{ $t('Pages.text.contains_the_warehouse_key', {}) }}
                </p>
            </section>

            <!-- Backup zips -->
            <section v-if="canManageBackups" class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.backups', {}) }}</h2>
                <p v-if="records === null" class="text-gray-500">{{ $t('Commons.text.loading', {}) }}</p>
                <p v-else-if="!records.length" class="text-gray-400">{{ $t('Commons.text.none_yet', {}) }}</p>
                <div v-else class="space-y-3">
                    <div
                        v-for="r in records"
                        :key="r.id"
                        class="flex flex-wrap items-center justify-between gap-3 rounded border p-3 text-sm"
                    >
                        <div class="space-y-1">
                            <div class="font-mono text-xs text-gray-600">{{ r.filename || `backup #${r.id}` }}</div>
                            <div v-if="tiersOf(r).length" class="flex gap-1">
                                <span
                                    v-for="t in tiersOf(r)"
                                    :key="t"
                                    class="rounded bg-gray-100 px-2 py-0.5 text-xs text-gray-700"
                                    >{{ tierNames[t] || t }}</span
                                >
                            </div>
                            <div>
                                {{ when(r.finished_at || r.created_at) }}
                                <span v-if="r.status === 'complete'" class="text-gray-600">
                                    — {{ formatSize(r.size_bytes) }}, {{ scopeNames[r.scope] || r.scope }}
                                </span>
                                <span v-else-if="r.status === 'failed'" class="text-red-700"
                                    >{{ $t('Commons.text.failed_2') }} {{ r.error }}</span
                                >
                                <span v-else class="text-blue-700">— {{ r.progress || r.status }}</span>
                            </div>
                            <div v-if="r.expires_at" class="text-xs text-gray-500">
                                {{ $t('Commons.text.deleted_automatically') }} {{ when(r.expires_at) }}
                            </div>
                            <div v-else-if="tiersOf(r).length" class="text-xs text-gray-500">
                                {{ $t('Pages.text.kept_by_the_snapshot', {}) }}
                            </div>
                        </div>
                        <div class="flex items-center gap-3">
                            <a
                                v-if="r.status === 'complete'"
                                :href="$withWarehouse(`/json/backups/${r.id}/download`)"
                                class="inline-flex items-center rounded-md bg-gray-800 px-4 py-2 text-xs font-semibold uppercase tracking-widest text-white hover:bg-gray-700"
                                >{{ $t('Commons.button.download', {}) }}</a
                            >
                            <button
                                v-if="canAdminSystem && r.status === 'complete' && r.scope !== 'storage' && !rollback"
                                class="inline-flex items-center rounded-md bg-blue-700 px-4 py-2 text-xs font-semibold uppercase tracking-widest text-white hover:bg-blue-600"
                                @click="askRollback(r)"
                            >
                                {{
                                    rollbackTarget?.id === r.id
                                        ? $t('Commons.button.cancel')
                                        : $t('Pages.button.roll_back_to_this')
                                }}
                            </button>
                            <button
                                v-if="r.status !== 'queued' && r.status !== 'running'"
                                class="inline-flex items-center rounded-md px-4 py-2 text-xs font-semibold uppercase tracking-widest text-white"
                                :class="
                                    confirmingDelete === r.id
                                        ? 'bg-red-600 hover:bg-red-500'
                                        : 'bg-amber-600 hover:bg-amber-500'
                                "
                                @click="deleteBackup(r)"
                            >
                                {{
                                    confirmingDelete === r.id
                                        ? $t('Pages.button.confirm_delete_this_backup')
                                        : $t('Commons.button.delete')
                                }}
                            </button>
                            <button
                                v-if="confirmingDelete === r.id"
                                class="text-xs text-gray-600 underline"
                                @click="confirmingDelete = null"
                            >
                                {{ $t('Commons.button.cancel', {}) }}
                            </button>
                        </div>
                        <!-- Roll back: says what is lost, then asks for the password -->
                        <div
                            v-if="rollbackTarget?.id === r.id"
                            class="basis-full space-y-2 rounded border border-blue-300 bg-blue-50 p-3 text-sm text-blue-900"
                        >
                            <p>
                                <strong
                                    >{{ $t('Pages.text.everything_entered_after') }}
                                    {{ when(r.finished_at || r.created_at) }}
                                    {{ $t('Pages.text.will_be_lost') }}</strong
                                >
                                {{ $t('Pages.text.receiving_sorting_orders_people')
                                }}{{
                                    r.scope === 'full'
                                        ? $t('Pages.text.and_the_uploaded_files')
                                        : $t('Pages.text.uploaded_files_are_left')
                                }}. Everyone is signed out while it happens. First, a copy of the data as it is now is
                                saved in this warehouse's backup folder, so a rollback made by mistake can be undone by
                                an administrator at the server.
                            </p>
                            <form class="flex flex-wrap items-center gap-3" @submit.prevent="confirmRollback">
                                <input
                                    v-model="rollbackPassword"
                                    type="password"
                                    autocomplete="current-password"
                                    :placeholder="$t('Commons.placeholder.your_password')"
                                    class="rounded-md border-gray-300 text-sm"
                                />
                                <button
                                    type="submit"
                                    :disabled="rollingBack || !rollbackPassword"
                                    class="inline-flex items-center rounded-md bg-red-600 px-4 py-2 text-xs font-semibold uppercase tracking-widest text-white hover:bg-red-500 disabled:opacity-50"
                                >
                                    {{ rollingBack ? $t('Commons.button.starting') : $t('Pages.button.roll_back_now') }}
                                </button>
                            </form>
                        </div>
                    </div>
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.treat_a_downloaded_backup', {}) }}
                    <strong>{{ $t('Commons.text.this_warehouse', {}) }}</strong>{{
                        $t('Pages.text.an_administrator_can_use', {})
                    }}
                    <a href="/setup/restore" class="underline">{{
                        $t('Pages.link.restore_this_warehouse_from', {})
                    }}</a>{{ $t('Pages.text.on_a_new_installation', {}) }}
                    <span class="font-mono">{{ $t('Pages.text.php_artisan_backup_restore', {}) }}</span>
                    {{ $t('Pages.text.with_the_latest_good', {}) }}
                </p>
            </section>

            <!-- Snapshot schedule: the scheduler (Docker) or the systemd timer (bare metal) asks this warehouse every hour -->
            <section v-if="canManageBackups && form" class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.snapshot_schedule', {}) }}</h2>
                <p class="text-sm text-gray-700">
                    {{ $t('Pages.text.snapshots_are_ordinary_backups', {}) }}
                    <strong>{{ $t('Pages.text.they_sit_on_this', {}) }}</strong>{{
                        $t('Pages.text.so_they_protect_against', {})
                    }}
                </p>
                <p
                    v-if="!schedule.scheduler_enabled"
                    class="rounded border border-amber-400 bg-amber-100 px-3 py-2 text-sm text-amber-900"
                >
                    Scheduled backups are turned off for this whole installation (<span class="font-mono"
                        >RI_BACKUP_ENABLED=false</span
                    >
                    in its settings), so nothing below runs.
                </p>
                <form class="space-y-3 text-sm" @submit.prevent="saveSchedule">
                    <div class="flex flex-wrap items-center gap-x-6 gap-y-2 rounded border p-3">
                        <label class="flex w-28 items-center gap-2 font-medium"
                            ><input v-model="form.hourly_enabled" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Commons.label.hourly', {}) }}</label
                        >
                        <label class="flex items-center gap-2"
                            >{{ $t('Pages.label.keep_the_newest', {}) }}
                            <input
                                v-model.number="form.hourly_keep"
                                type="number"
                                min="1"
                                max="168"
                                class="w-20 rounded-md border-gray-300 text-sm"
                        /></label>
                        <span class="text-xs text-gray-500">{{ $t('Pages.text.database_only', {}) }}</span>
                    </div>
                    <div class="flex flex-wrap items-center gap-x-6 gap-y-2 rounded border p-3">
                        <label class="flex w-28 items-center gap-2 font-medium"
                            ><input v-model="form.daily_enabled" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Commons.label.daily', {}) }}</label
                        >
                        <label class="flex items-center gap-2"
                            >{{ $t('Commons.label.after', {}) }}
                            <select v-model.number="form.daily_hour" class="rounded-md border-gray-300 text-sm">
                                <option v-for="h in 24" :key="h" :value="h - 1">
                                    {{ String(h - 1).padStart(2, '0') }}:00
                                </option>
                            </select>
                            ({{ schedule.timezone }})</label
                        >
                        <label class="flex items-center gap-2"
                            >{{ $t('Pages.label.keep_the_newest', {}) }}
                            <input
                                v-model.number="form.daily_keep"
                                type="number"
                                min="1"
                                max="90"
                                class="w-20 rounded-md border-gray-300 text-sm"
                        /></label>
                        <label class="flex items-center gap-2"
                            ><input v-model="form.daily_with_files" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Pages.label.include_uploaded_files', {}) }}</label
                        >
                    </div>
                    <div class="flex flex-wrap items-center gap-x-6 gap-y-2 rounded border p-3">
                        <label class="flex w-28 items-center gap-2 font-medium"
                            ><input v-model="form.weekly_enabled" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Commons.label.weekly', {}) }}</label
                        >
                        <label class="flex items-center gap-2"
                            >{{ $t('Commons.label.on', {}) }}
                            <select v-model.number="form.weekly_dow" class="rounded-md border-gray-300 text-sm">
                                <option v-for="(d, i) in weekdays" :key="d" :value="i">{{ d }}</option>
                            </select></label
                        >
                        <label class="flex items-center gap-2"
                            >{{ $t('Pages.label.keep_the_newest', {}) }}
                            <input
                                v-model.number="form.weekly_keep"
                                type="number"
                                min="1"
                                max="52"
                                class="w-20 rounded-md border-gray-300 text-sm"
                        /></label>
                        <label class="flex items-center gap-2"
                            ><input v-model="form.weekly_with_files" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Pages.label.include_uploaded_files', {}) }}</label
                        >
                    </div>
                    <div class="flex flex-wrap items-center gap-x-6 gap-y-2 rounded border p-3">
                        <label class="flex w-28 items-center gap-2 font-medium"
                            ><input v-model="form.monthly_enabled" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Commons.label.monthly', {}) }}</label
                        >
                        <span class="text-gray-600">{{ $t('Pages.text.first_check_of_the', {}) }}</span>
                        <label class="flex items-center gap-2"
                            >{{ $t('Pages.label.keep_the_newest', {}) }}
                            <input
                                v-model.number="form.monthly_keep"
                                type="number"
                                min="1"
                                max="36"
                                class="w-20 rounded-md border-gray-300 text-sm"
                        /></label>
                        <label class="flex items-center gap-2"
                            ><input v-model="form.monthly_with_files" type="checkbox" class="rounded border-gray-300" />
                            {{ $t('Pages.label.include_uploaded_files', {}) }}</label
                        >
                    </div>
                    <div class="flex flex-wrap items-center gap-4">
                        <PrimaryButton type="submit" :disabled="savingSchedule">{{
                            savingSchedule ? $t('Commons.button.saving') : $t('Commons.button.save_schedule')
                        }}</PrimaryButton>
                        <span v-if="scheduleSaved" class="text-green-700">{{ $t('Pages.text.saved', {}) }}</span>
                        <span v-if="schedule.last_run_at" class="text-xs text-gray-500">
                            {{ $t('Pages.text.last_scheduled_backup') }} {{ when(schedule.last_run_at) }} —
                            {{ schedule.last_status === 'complete' ? 'made' : $t('Commons.text.failed_3') }}
                        </span>
                    </div>
                </form>
                <ul class="list-disc space-y-1 pl-5 text-xs text-gray-500">
                    <li v-if="estimatedBytes">
                        {{ $t('Pages.text.disk_use_is_at', {}) }} <strong>{{ formatSize(estimatedBytes) }}</strong> if
                        every kept snapshot is as large as the latest backup ({{
                            formatSize(schedule.last_size_bytes)
                        }}); usually less, because one backup often serves several tiers. Backups with files are larger.
                    </li>
                    <li>{{ $t('Pages.text.turning_a_tier_off', {}) }}</li>
                    <li>{{ $t('Pages.text.before_an_upgrade_that') }} {{ keepDays }} {{ $t('Pages.text.days') }}</li>
                </ul>
            </section>

            <!-- Application key -->
            <section v-if="canViewAppKey" id="application-key" class="space-y-4 rounded-lg bg-white p-6 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.warehouse_key', {}) }}</h2>
                <div class="space-y-2 rounded border border-amber-300 bg-amber-50 px-4 py-3 text-sm text-amber-900">
                    <p>
                        {{ $t('Pages.text.this_is_this_warehouse', {}) }}
                        <strong>{{ $t('Pages.text.backups_deliberately_do_not', {}) }}</strong>{{
                            $t('Pages.text.so_a_stolen_backup', {})
                        }}
                    </p>
                    <p>
                        <strong>{{ $t('Pages.text.write_this_key_down', {}) }}</strong> (a password manager or a sealed
                        envelope). It is needed to restore the encrypted parts of a backup: restoring onto a new system
                        without it loses those encrypted values (the restore blanks them and you must re-enter them). To
                        restore everything onto a new system, paste this key into “Key from the old system” when you
                        choose the backup there (the setup screen's restore step); an instance administrator restoring a
                        whole instance can instead keep it with the backup (<span class="font-mono"
                            >instance:backup --with-keys</span
                        >).
                    </p>
                </div>

                <div v-if="!revealedKey" class="space-y-2">
                    <label class="block max-w-sm text-sm">
                        <span class="text-gray-700">{{ $t('Pages.text.confirm_your_password_to', {}) }}</span>
                        <input
                            v-model="keyPassword"
                            type="password"
                            autocomplete="current-password"
                            class="mt-1 block w-full rounded-md border-gray-300 shadow-sm"
                            @keyup.enter="revealKey"
                        />
                    </label>
                    <PrimaryButton :disabled="revealing || !keyPassword" @click="revealKey">{{
                        revealing ? $t('Commons.button.checking') : $t('Commons.button.show_key')
                    }}</PrimaryButton>
                </div>
                <div v-else class="space-y-2">
                    <div class="select-all break-all rounded border bg-gray-50 p-3 font-mono text-sm">
                        {{ revealedKey }}
                    </div>
                    <div class="flex items-center gap-4">
                        <PrimaryButton @click="copyKey">{{
                            copied ? $t('Commons.button.copied') : $t('Commons.button.copy')
                        }}</PrimaryButton>
                        <button class="text-sm text-gray-600 underline" @click="hideKey">
                            {{ $t('Commons.button.hide', {}) }}
                        </button>
                    </div>
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.showing_the_key_is', {}) }}
                </p>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
