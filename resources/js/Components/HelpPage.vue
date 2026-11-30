<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- HelpPage.vue

	Shared shell for every in-app Help guide (resources/js/Pages/Help/Guide.vue):
	layout, page title, and the "Print these instructions" button, which is
	always present — the printable PDF comes from /report/help/<guide>
	(HelpReportController::GUIDES), and the same key queues it to a site
	printer via the print menu. A guide page only supplies its content.

	Props: guide (slug, must be in HelpReportController::GUIDES), title,
	breadcrumb. Slots: #intro (the line under the title), default (the
	guide's sections).
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import { Head } from '@inertiajs/vue3';
import PrintMenu from '@/Components/PrintMenu.vue';

defineProps({
    guide: { type: String, required: true },
    title: { type: String, required: true },
    breadcrumb: { type: Array },
});
</script>

<template>
    <Head :title="'Help: ' + title" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <template #header></template>

        <div class="mx-auto max-w-4xl space-y-6 p-4">
            <div class="flex items-start justify-between gap-4">
                <div>
                    <h1 class="text-2xl font-bold">{{ title }}</h1>
                    <p class="mt-1 text-gray-600"><slot name="intro" /></p>
                </div>
                <PrintMenu
                    :document-key="'help-' + guide"
                    media="report"
                    variant="plain"
                    :label="$t('Components.label.print_these_instructions')"
                    :download-href="'/report/help/' + guide"
                    extra-class="shrink-0 px-3 py-2 text-sm rounded bg-blue-600 text-white hover:bg-blue-700"
                />
            </div>

            <slot />

            <p class="text-xs text-gray-500">
                {{ $t('Components.text.questions_or_something_not', {}) }}
                <strong>{{ $t('Components.heading.report_an_issue', {}) }}</strong>
                {{ $t('Components.text.from_the_profile_menu', {}) }}
            </p>
        </div>
    </AuthenticatedLayout>
</template>
