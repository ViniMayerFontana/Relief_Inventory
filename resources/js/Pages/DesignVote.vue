<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- DesignVote.vue

	Public Design Votes page (/vote/{slug}, DesignVoteController): one card per option with its live demo
	(resources/js/DesignPolls) and two buttons, "I like this" / "Not for me", each opening an optional "why" box.
	Options left alone stay neutral; at least one reaction is needed, and disliking all of them is fine. Options are
	shuffled once per visit so the first one shown doesn't get an edge. Open: vote (and change it later from the
	same browser). Closed: likes and dislikes per option, with the demos still there to try. Either way a "Have another idea?" box at the bottom takes any idea, about
	this question or not, as often as someone has one. Turnstile renders from its class when enabled, the same way
	Join.vue does — one widget per form, so each form reads and resets its own.
-->

<script setup>
import { Head } from '@inertiajs/vue3';
import { ref, reactive, computed, onMounted } from 'vue';
import axios from 'axios';
import demos from '@/DesignPolls/index.js';
import { t } from '@/i18n';

const props = defineProps({
    poll: { type: Object, required: true },
    open: { type: Boolean, default: false },
    my_vote: { type: Object, default: null },
    results: { type: Object, default: null },
    turnstile_enabled: { type: Boolean, default: false },
    turnstile_site_key: { type: String, default: null },
    turnstile_unavailable: { type: Boolean, default: false },
});

function shuffled(list) {
    const copy = [...list];
    for (let i = copy.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        [copy[i], copy[j]] = [copy[j], copy[i]];
    }
    return copy;
}

const options = ref(shuffled(props.poll.options));
const demoFor = (key) => demos[props.poll.slug]?.[key];
const labelFor = (key) => props.poll.options.find((o) => o.key === key)?.label || key;

// option key => { reaction: null | 'like' | 'dislike', comment }; null is neutral and isn't sent.
const reactions = reactive(
    Object.fromEntries(
        props.poll.options.map((o) => {
            const mine = props.my_vote?.reactions?.find((r) => r.option_key === o.key);
            return [o.key, { reaction: mine?.reaction || null, comment: mine?.comment || '' }];
        }),
    ),
);
const form = reactive({ voter_name: props.my_vote?.voter_name || '' });
const voted = ref(!!props.my_vote);
const changing = ref(!props.my_vote);
const chosen = computed(() => props.poll.options.filter((o) => reactions[o.key].reaction));
const liked = computed(() => chosen.value.filter((o) => reactions[o.key].reaction === 'like').map((o) => o.label));
const disliked = computed(() =>
    chosen.value.filter((o) => reactions[o.key].reaction === 'dislike').map((o) => o.label),
);
const errors = ref({});
const message = ref(null);
const submitting = ref(false);

const voteWidget = ref(null);
const ideaWidget = ref(null);

function turnstileToken(widget) {
    return widget?.querySelector("[name='cf-turnstile-response']")?.value || '';
}
function resetTurnstile(widget) {
    if (props.turnstile_enabled && window.turnstile && widget) window.turnstile.reset(widget);
}

const idea = reactive({ text: '', voter_name: '', email: '', ok_to_contact: false });
const ideaErrors = ref({});
const ideaMessage = ref(null);
const ideaSending = ref(false);
const ideasSent = ref(0);

async function sendIdea() {
    ideaErrors.value = {};
    ideaMessage.value = null;
    if (!idea.text.trim()) {
        ideaMessage.value = t('Pages.text.type_your_idea_first');
        return;
    }
    if (idea.ok_to_contact && !idea.email.trim()) {
        ideaErrors.value = { email: [t('Pages.text.add_your_email_so')] };
        return;
    }
    ideaSending.value = true;
    const payload = {
        idea: idea.text.trim(),
        voter_name: (idea.voter_name || form.voter_name).trim() || null,
        email: idea.email.trim() || null,
        ok_to_contact: idea.ok_to_contact,
    };
    if (props.turnstile_enabled) payload['cf-turnstile-response'] = turnstileToken(ideaWidget.value);
    try {
        await axios.post(`/vote/${props.poll.slug}/idea`, payload);
        idea.text = '';
        ideasSent.value++;
    } catch (e) {
        ideaErrors.value = e.response?.data?.errors || {};
        ideaMessage.value =
            e.response?.status === 422
                ? ideaErrors.value.idea?.[0] || (ideaErrors.value.email ? null : t('Pages.text.please_check_your_idea'))
                : e.response?.data?.message || t('Pages.text.something_went_wrong_please');
    } finally {
        resetTurnstile(ideaWidget.value);
        ideaSending.value = false;
    }
}

const resultFor = computed(() => Object.fromEntries((props.results?.options || []).map((r) => [r.key, r])));
const ranked = computed(() => props.results?.options || []);

onMounted(() => {
    if (!props.turnstile_enabled) return;
    const script = document.createElement('script');
    script.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js';
    script.async = true;
    document.head.appendChild(script);
});

// Tapping the selected button again goes back to neutral.
function react(key, reaction) {
    if (!props.open || !changing.value) return;
    reactions[key].reaction = reactions[key].reaction === reaction ? null : reaction;
    errors.value = {};
    message.value = null;
}

async function submit() {
    errors.value = {};
    message.value = null;
    if (!chosen.value.length) {
        message.value = t('Pages.text.tap_i_like_this');
        return;
    }
    submitting.value = true;
    const payload = {
        reactions: chosen.value.map((o) => ({
            option_key: o.key,
            reaction: reactions[o.key].reaction,
            comment: reactions[o.key].comment.trim() || null,
        })),
        voter_name: form.voter_name.trim() || null,
    };
    if (props.turnstile_enabled) {
        payload['cf-turnstile-response'] = turnstileToken(voteWidget.value);
    }
    try {
        await axios.post(`/vote/${props.poll.slug}`, payload);
        voted.value = true;
        changing.value = false;
        window.scrollTo({ top: 0, behavior: 'smooth' });
    } catch (e) {
        errors.value = e.response?.data?.errors || {};
        message.value =
            e.response?.status === 422
                ? Object.values(errors.value)[0]?.[0] || t('Pages.text.please_check_what_you')
                : e.response?.data?.message || t('Pages.text.something_went_wrong_please');
        resetTurnstile(voteWidget.value);
    } finally {
        submitting.value = false;
    }
}

function changeVote() {
    changing.value = true;
    resetTurnstile(voteWidget.value);
}
</script>

<template>
    <Head :title="poll.title" />
    <div class="min-h-screen bg-gray-100 py-6 px-4">
        <div class="mx-auto max-w-2xl space-y-5">
            <div class="space-y-3 rounded-lg bg-white p-5 shadow">
                <p class="text-xs font-semibold uppercase text-gray-500">{{ $t('Commons.text.design_vote', {}) }}</p>
                <h1 class="text-2xl font-bold text-gray-800">{{ poll.question }}</h1>
                <p class="text-gray-700">{{ poll.intro }}</p>

                <p
                    v-if="open && changing"
                    class="rounded border border-blue-200 bg-blue-50 px-4 py-3 text-sm text-gray-800"
                >
                    {{ $t('Pages.text.try_each_design_then', {}) }}
                    <strong>{{ $t('Pages.button.i_like_this', {}) }}</strong> or
                    <strong>{{ $t('Pages.button.not_for_me', {}) }}</strong> {{ $t('Pages.text.on_any_of_them', {}) }}
                </p>
                <p v-if="!open" class="rounded border border-gray-300 bg-gray-100 px-4 py-3 text-sm text-gray-700">
                    {{
                        __('Pages.text.voting_closed_voters', {
                            p0: results?.voters || 0,
                            p1: results?.voters === 1 ? 'pessoa' : 'pessoas',
                        })
                    }}
                </p>
                <div
                    v-else-if="voted && !changing"
                    class="space-y-1 rounded border border-green-400 bg-green-100 px-4 py-3 text-sm text-green-800"
                >
                    <p>{{ $t('Pages.text.thank_you_your_vote', {}) }}</p>
                    <p v-if="liked.length">
                        {{ $t('Commons.text.you_like', {}) }} <strong>{{ liked.join(', ') }}</strong>
                    </p>
                    <p v-if="disliked.length">
                        {{ $t('Pages.text.not_for_you', {}) }} <strong>{{ disliked.join(', ') }}</strong>
                    </p>
                    <button type="button" class="underline" @click="changeVote">
                        {{ $t('Pages.button.change_my_vote', {}) }}
                    </button>
                </div>
            </div>

            <!-- ======================= RESULTS (closed) ======================= -->
            <div v-if="!open && ranked.length" class="space-y-3 rounded-lg bg-white p-5 shadow">
                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.results', {}) }}</h2>
                <div v-for="row in ranked" :key="row.key" class="space-y-1">
                    <div class="flex justify-between gap-3 text-sm">
                        <span class="font-medium">{{ labelFor(row.key) }}</span>
                        <span class="whitespace-nowrap text-gray-600">👍 {{ row.likes }} · 👎 {{ row.dislikes }}</span>
                    </div>
                    <div class="h-3 overflow-hidden rounded bg-gray-200" :title="`${row.percent}% liked it`">
                        <div class="h-full bg-green-600" :style="{ width: row.percent + '%' }"></div>
                    </div>
                </div>
            </div>

            <!-- ======================= OPTIONS ======================= -->
            <div
                v-for="(option, index) in options"
                :key="option.key"
                class="space-y-3 rounded-lg border-2 bg-white p-5 shadow"
                :class="
                    { like: 'border-green-500', dislike: 'border-red-400' }[reactions[option.key].reaction] ||
                    'border-transparent'
                "
            >
                <div class="flex items-start justify-between gap-3">
                    <div>
                        <h2 class="text-lg font-semibold text-gray-800">{{ index + 1 }}. {{ option.label }}</h2>
                        <p class="text-sm text-gray-600">{{ option.description }}</p>
                    </div>
                    <span v-if="!open && resultFor[option.key]" class="whitespace-nowrap text-sm text-gray-600">
                        👍 {{ resultFor[option.key].likes }} · 👎 {{ resultFor[option.key].dislikes }}
                    </span>
                    <span
                        v-else-if="voted && !changing && reactions[option.key].reaction"
                        class="whitespace-nowrap text-sm"
                        :class="reactions[option.key].reaction === 'like' ? 'text-green-700' : 'text-red-700'"
                    >
                        {{
                            reactions[option.key].reaction === 'like'
                                ? $t('Pages.text.you_like_this')
                                : $t('Pages.text.not_for_you_2')
                        }}
                    </span>
                </div>
                <p class="text-xs text-gray-500">{{ $t('Commons.text.try_it', {}) }}</p>
                <component :is="demoFor(option.key)" v-if="demoFor(option.key)" />
                <div v-if="open && changing" class="space-y-2">
                    <div class="grid grid-cols-2 gap-2">
                        <button
                            type="button"
                            :aria-pressed="reactions[option.key].reaction === 'like'"
                            class="rounded-md border py-2 px-3 font-medium"
                            :class="
                                reactions[option.key].reaction === 'like'
                                    ? 'border-green-600 bg-green-600 text-white'
                                    : 'border-gray-300 bg-white text-gray-800 hover:bg-green-50'
                            "
                            @click="react(option.key, 'like')"
                        >
                            {{ $t('Pages.button.i_like_this', {}) }}
                        </button>
                        <button
                            type="button"
                            :aria-pressed="reactions[option.key].reaction === 'dislike'"
                            class="rounded-md border py-2 px-3 font-medium"
                            :class="
                                reactions[option.key].reaction === 'dislike'
                                    ? 'border-red-600 bg-red-600 text-white'
                                    : 'border-gray-300 bg-white text-gray-800 hover:bg-red-50'
                            "
                            @click="react(option.key, 'dislike')"
                        >
                            {{ $t('Pages.button.not_for_me', {}) }}
                        </button>
                    </div>
                    <label v-if="reactions[option.key].reaction" class="block">
                        <span class="text-sm text-gray-700">
                            {{
                                reactions[option.key].reaction === 'like'
                                    ? $t('Pages.text.what_do_you_like')
                                    : "What don't you like? How would you change it?"
                            }}
                            <span class="text-gray-400">(optional)</span>
                        </span>
                        <textarea
                            v-model="reactions[option.key].comment"
                            rows="2"
                            class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                        ></textarea>
                    </label>
                </div>
            </div>

            <!-- ======================= VOTE FORM ======================= -->
            <!-- v-show, not v-if: Turnstile only draws into elements present when its script loads -->
            <form
                v-if="open"
                v-show="changing"
                class="space-y-4 rounded-lg bg-white p-5 shadow"
                @submit.prevent="submit"
            >
                <div class="space-y-1 text-sm text-gray-800">
                    <p v-if="!chosen.length" class="text-gray-500">{{ $t('Pages.text.nothing_rated_yet_tap', {}) }}</p>
                    <p v-if="liked.length">
                        {{ $t('Pages.text.you_like', {}) }} <strong>{{ liked.join(', ') }}</strong>
                    </p>
                    <p v-if="disliked.length">
                        {{ $t('Pages.text.not_for_you_3', {}) }} <strong>{{ disliked.join(', ') }}</strong>
                    </p>
                </div>

                <label class="block">
                    <span class="text-sm text-gray-700"
                        >{{ $t('Commons.text.your_name', {}) }} <span class="text-gray-400">(optional)</span></span
                    >
                    <input
                        v-model="form.voter_name"
                        autocomplete="name"
                        class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                    />
                </label>

                <div
                    v-if="turnstile_enabled"
                    ref="voteWidget"
                    class="cf-turnstile"
                    :data-sitekey="turnstile_site_key"
                ></div>
                <p
                    v-if="turnstile_unavailable"
                    class="rounded border border-amber-300 bg-amber-50 p-3 text-sm text-amber-900"
                >
                    {{ $t('Pages.text.voting_can_t_accept', {}) }}
                </p>
                <p v-if="message" class="text-sm text-red-600">{{ message }}</p>

                <button
                    type="submit"
                    :disabled="submitting || turnstile_unavailable"
                    class="w-full rounded-md bg-blue-600 py-3 text-lg font-semibold text-white hover:bg-blue-700 disabled:opacity-50"
                >
                    {{
                        submitting
                            ? $t('Commons.button.sending')
                            : voted
                              ? $t('Pages.button.save_my_changes')
                              : $t('Pages.button.send_my_vote')
                    }}
                </button>
            </form>

            <!-- ======================= ANOTHER IDEA ======================= -->
            <form class="space-y-3 rounded-lg bg-white p-5 shadow" @submit.prevent="sendIdea">
                <h2 class="text-lg font-semibold text-gray-800">{{ $t('Pages.heading.have_another_idea', {}) }}</h2>
                <p class="text-sm text-gray-600">
                    {{ $t('Pages.text.a_different_way_to', {}) }}
                </p>
                <textarea
                    v-model="idea.text"
                    rows="3"
                    class="block w-full rounded-md border-gray-300 text-base shadow-sm"
                ></textarea>
                <label v-if="!open || !changing" class="block">
                    <span class="text-sm text-gray-700">{{ $t('Pages.text.your_name_optional', {}) }}</span>
                    <input
                        v-model="idea.voter_name"
                        autocomplete="name"
                        class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                    />
                </label>
                <label class="block">
                    <span class="text-sm text-gray-700"
                        >Your email ({{ idea.ok_to_contact ? $t('Pages.text.needed_so_we_can') : 'optional' }})</span
                    >
                    <input
                        v-model="idea.email"
                        type="email"
                        autocomplete="email"
                        class="mt-1 block w-full rounded-md border-gray-300 text-base shadow-sm"
                    />
                    <span v-if="ideaErrors.email" class="text-sm text-red-600">{{ ideaErrors.email[0] }}</span>
                </label>
                <label class="flex items-center gap-2">
                    <input v-model="idea.ok_to_contact" type="checkbox" class="rounded border-gray-300" />
                    <span class="text-sm text-gray-700">{{ $t('Pages.text.ok_to_contact_me', {}) }}</span>
                </label>
                <div
                    v-if="turnstile_enabled"
                    ref="ideaWidget"
                    class="cf-turnstile"
                    :data-sitekey="turnstile_site_key"
                ></div>
                <p v-if="ideasSent" class="text-sm text-green-700">
                    Thank you — got it.{{ ideasSent > 1 ? ` (${ideasSent} sent)` : '' }} Send another any time.
                </p>
                <p v-if="ideaMessage" class="text-sm text-red-600">{{ ideaMessage }}</p>
                <button
                    type="submit"
                    :disabled="ideaSending || turnstile_unavailable"
                    class="rounded-md bg-gray-700 px-4 py-2 font-semibold text-white hover:bg-gray-800 disabled:opacity-50"
                >
                    {{ ideaSending ? $t('Commons.button.sending') : $t('Commons.button.send_idea') }}
                </button>
            </form>
        </div>
    </div>
</template>
