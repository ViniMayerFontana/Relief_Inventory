<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<script setup>
import { t } from '@/i18n';

defineProps({
    canLogin: {
        type: Boolean,
    },
    canRegister: {
        type: Boolean,
    },
    hostedBy: {
        type: String,
    },
    hostedLink: {
        type: String,
    },
    laravelVersion: {
        type: String,
        required: true,
    },
    phpVersion: {
        type: String,
        required: true,
    },
});
</script>

<template>
    <div class="planck-theme flex min-h-screen flex-col bg-planck-base">
        <!-- Header -->
        <header class="border-b-2 border-planck-brand bg-planck-darkest shadow-md">
            <div class="container mx-auto flex items-center justify-between px-4 py-4">
                <h1 class="whitespace-nowrap text-xl font-bold text-planck-glow sm:text-2xl">
                    {{ $t('Commons.heading.relief_inventory', {}) }}
                </h1>
                <nav class="whitespace-nowrap">
                    <a href="/login" class="text-planck-glow">{{ $t('Commons.button.login', {}) }}</a>
                </nav>
            </div>
        </header>

        <!-- Hero Section -->
        <section class="flex-1 bg-planck-secondary">
            <div class="container mx-auto px-4 py-16 text-center md:flex md:items-center md:text-left">
                <div class="md:w-1/2">
                    <h2 class="mb-6 text-4xl font-bold text-planck-text-primary md:text-5xl">
                        {{ $t('Pages.heading.welcome_to_relief_inventory', {}) }}
                    </h2>
                    <p class="mb-8 text-lg text-planck-text-secondary">
                        {{ $t('Pages.text.manage_and_track_donations', {}) }}
                    </p>
                    <div class="flex flex-wrap gap-x-4 gap-y-3">
                        <a href="/login">
                            <button
                                class="rounded-lg bg-planck-brand px-6 py-3 text-white shadow hover:bg-planck-brand-hover"
                            >
                                {{ $t('Commons.button.login', {}) }}
                            </button>
                        </a>
                        <a href="/register">
                            <button
                                class="rounded-lg bg-white px-6 py-3 text-planck-text-secondary shadow ring-1 ring-planck-line hover:bg-planck-surface-hover"
                            >
                                {{ $t('Commons.button.register', {}) }}
                            </button>
                        </a>
                    </div>
                </div>
                <div class="mt-8 flex flex-col items-center md:mt-0 md:w-1/2">
                    <img
                        src="/img/warehouse.webp"
                        :alt="$t('Commons.alt.welcome_illustration')"
                        class="w-3/4 max-w-md md:w-full"
                    />
                    <a href="/driver-portal" class="welcome_driverportal mt-6">
                        <img src="/img/truck-box-icon.webp" alt="" class="welcome_driverportal_icon" />
                        <span class="welcome_driverportal_label">{{ $t('Commons.heading.driver_portal', {}) }}</span>
                    </a>
                </div>
            </div>
        </section>

        <!-- Footer -->
        <footer class="border-t border-planck-brand bg-planck-darkest">
            <div class="container mx-auto px-4 py-6 text-center text-planck-text-secondary">
                &copy; {{ new Date().getFullYear() }} {{ $t('Pages.text.inventory_relief_project') }}
                <a href="https://www.gnu.org/licenses/gpl-3.0.en.html">{{
                    $t('Pages.link.licensed_under_the_gnu', {})
                }}</a>
                {{ $t('Commons.text.hosted_by', {}) }} <a :href="hostedLink" target="_blank">{{ hostedBy }}</a>
            </div>
        </footer>
    </div>
</template>

<script>
// `t` já é importado no <script setup> acima (mesmo escopo de módulo).

export default {
    name: t('Commons.text.welcome'),
};
</script>

<style>
/* Add custom styles if necessary */

/* Matches TileSelect.vue's icon+label tile styling (see Receiving's Truck
   Size picker) — a plain, no-frills button so it reads as a distinct,
   equally-weighted action next to the hero image rather than competing
   with the Login/Register CTAs. */
.welcome_driverportal {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.35em;
    padding: 0.6em 1.2em;
    border-radius: 10px;
    text-decoration: none;
}
.welcome_driverportal:hover {
    background: rgba(255, 255, 255, 0.75);
}
.welcome_driverportal_icon {
    width: 64px;
    height: 64px;
    object-fit: contain;
    border-radius: 12px;
}
.welcome_driverportal_label {
    font-size: 0.9rem;
    font-weight: bold;
    color: var(--text-secondary);
}
</style>
