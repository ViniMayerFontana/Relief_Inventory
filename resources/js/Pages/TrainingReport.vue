<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- TrainingReport.vue

	Training report cards (TrainingReportController, manage-training): for each trainee, which of the
	six stations they did real work at in a date range (default today), from the activity log. A
	trainee who did all six gets a certificate. Tap a row for what they did at each station.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import PrintMenu from '@/Components/PrintMenu.vue';
import { Head } from '@inertiajs/vue3';
import { ref, computed, onMounted } from 'vue';
import axios from 'axios';
import { t } from '@/i18n';

defineProps({
    breadcrumb: { type: Array },
});

const today = new Date().toLocaleDateString('en-CA'); // YYYY-MM-DD, local
const filters = ref({ from: today, to: today, team: '' });
const report = ref(null);
const error = ref(null);
const loading = ref(false);
const open = ref(null);

const params = computed(() => {
    const p = { from: filters.value.from, to: filters.value.to };
    if (filters.value.team) p.team = Number(filters.value.team);
    return p;
});
const query = computed(() => new URLSearchParams(params.value).toString());

async function load() {
    error.value = null;
    loading.value = true;
    try {
        report.value = (await axios.get('/json/reports/training', { params: params.value })).data;
    } catch (e) {
        error.value = e.response?.data?.message || t('Pages.text.could_not_load_the_21');
    } finally {
        loading.value = false;
    }
}

onMounted(load);
</script>

<template>
    <Head :title="$t('Pages.title.training_report_cards')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <div class="mx-auto max-w-6xl space-y-6 p-4">
            <div class="flex flex-wrap items-start justify-between gap-4">
                <div>
                    <h1 class="text-2xl font-bold">{{ $t('Pages.heading.training_report_cards', {}) }}</h1>
                    <p class="mt-1 text-gray-600">
                        {{ $t('Pages.text.which_stations_each_trainee', {}) }}
                    </p>
                </div>
                <div class="flex flex-wrap gap-2">
                    <PrintMenu
                        document-key="training-report-cards"
                        media="report"
                        variant="form"
                        :label="$t('Pages.label.print_report_cards')"
                        :params="params"
                        :download-href="'/report/training/report-cards.pdf?' + query"
                    />
                    <PrintMenu
                        document-key="training-certificates"
                        media="report"
                        variant="form"
                        :label="$t('Pages.label.print_all_certificates')"
                        :params="params"
                        :download-href="'/report/training/certificates.pdf?' + query"
                    />
                    <a :href="$withWarehouse('/report/training/report-cards.csv?' + query)" class="ri_formbutton"
                        >CSV</a
                    >
                </div>
            </div>

            <section class="rounded-lg bg-white p-4 shadow">
                <form class="flex flex-wrap items-end gap-4 text-sm" @submit.prevent="load">
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Commons.label.from', {}) }}</span>
                        <input
                            v-model="filters.from"
                            type="date"
                            class="mt-1 block rounded-md border-gray-300 shadow-sm"
                        />
                    </label>
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Commons.label.to', {}) }}</span>
                        <input
                            v-model="filters.to"
                            type="date"
                            class="mt-1 block rounded-md border-gray-300 shadow-sm"
                        />
                    </label>
                    <label class="block">
                        <span class="text-gray-700">{{ $t('Commons.text.team', {}) }}</span>
                        <select v-model="filters.team" class="mt-1 block rounded-md border-gray-300 shadow-sm">
                            <option value="">{{ $t('Commons.text.all_teams', {}) }}</option>
                            <option v-for="n in [1, 2, 3, 4, 5]" :key="n" :value="n">
                                {{ $t('Commons.text.team') }} {{ n }}
                            </option>
                        </select>
                    </label>
                    <button type="submit" class="ri_formbutton">{{ $t('Commons.button.show', {}) }}</button>
                </form>
            </section>

            <div v-if="error" class="rounded border border-red-400 bg-red-100 px-4 py-3 text-red-800">{{ error }}</div>
            <p v-if="loading" class="text-gray-500">{{ $t('Commons.button.loading', {}) }}</p>

            <section v-if="report" class="space-y-3 rounded-lg bg-white p-4 shadow">
                <p class="text-sm text-gray-700">
                    {{ report.totals.complete }} of {{ report.totals.trainees }}
                    {{ $t('Pages.text.trainees_completed_all_six') }}
                </p>
                <p v-if="!report.trainees.length" class="text-sm text-gray-400">
                    {{ $t('Pages.text.no_trainee_activity_in', {}) }}
                </p>
                <div v-else class="overflow-x-auto">
                    <table class="ri_datatable w-full text-sm" border="1">
                        <thead>
                            <tr>
                                <th>{{ $t('Commons.text.trainee', {}) }}</th>
                                <th>{{ $t('Commons.text.team', {}) }}</th>
                                <th v-for="(name, n) in report.stations" :key="n">{{ n }}. {{ name }}</th>
                                <th>{{ $t('Commons.text.result', {}) }}</th>
                                <th></th>
                            </tr>
                        </thead>
                        <tbody>
                            <template v-for="t in report.trainees" :key="t.person_id">
                                <tr class="cursor-pointer" @click="open = open === t.person_id ? null : t.person_id">
                                    <td>{{ t.name }}</td>
                                    <td>{{ t.team }}</td>
                                    <td v-for="(s, n) in t.stations" :key="n" class="text-center">
                                        <span v-if="s.done" class="font-bold text-green-700">✓ {{ s.count }}</span>
                                        <span v-else class="text-gray-400">—</span>
                                    </td>
                                    <td :class="t.complete ? 'font-semibold text-green-700' : ''">
                                        {{
                                            t.complete ? $t('Commons.text.complete') : t.done + $t('Commons.text.of_6')
                                        }}
                                    </td>
                                    <td @click.stop>
                                        <PrintMenu
                                            v-if="t.complete"
                                            document-key="training-certificates"
                                            media="report"
                                            variant="link"
                                            :label="$t('Commons.label.certificate')"
                                            :params="{ ...params, person_id: t.person_id }"
                                            :download-href="
                                                '/report/training/certificates.pdf?' +
                                                query +
                                                '&person_id=' +
                                                t.person_id
                                            "
                                        />
                                    </td>
                                </tr>
                                <tr v-if="open === t.person_id">
                                    <td :colspan="Object.keys(report.stations).length + 4" class="bg-gray-50">
                                        <div class="grid grid-cols-1 gap-3 py-2 sm:grid-cols-3">
                                            <div v-for="(s, n) in t.stations" :key="n">
                                                <div class="font-semibold">{{ n }}. {{ s.name }}</div>
                                                <div v-if="!s.actions.length" class="text-gray-400">
                                                    {{ $t('Commons.text.nothing_yet', {}) }}
                                                </div>
                                                <div v-for="a in s.actions" :key="a.label" class="text-gray-700">
                                                    {{ a.label }} × {{ a.count }}
                                                </div>
                                            </div>
                                        </div>
                                    </td>
                                </tr>
                            </template>
                        </tbody>
                    </table>
                </div>
                <p class="text-xs text-gray-500">
                    {{ $t('Pages.text.a_driver_portal_delivery', {}) }}
                </p>
            </section>
        </div>
    </AuthenticatedLayout>
</template>
