<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- DonationOffers.vue

	Pre-arrival donation offers: someone calls to offer a donation before
	anything ships. Lives inside Receiving (URL nested under it, linked from
	Receiving.vue's header — no top-level nav item) but is its own page/
	permission-gated RIForm rather than tabs bolted onto Receiving.vue, since
	an offer's record shape/lifecycle (offered -> accepted/refused/diverted,
	then pending -> cancelled/received) is genuinely different from a
	Transaction.

	Recording/editing an offer only needs manage-receiving (anyone answering
	the phone can log a call); the decision buttons (Approve/Refuse/Divert/
	Cancel/Match) call endpoints gated on manage-donation-offers and are
	simply hidden by the server 403 for anyone without it, same as any other
	permission-gated action elsewhere in the app.

	The full status_log history (who/when/how/notes for every transition —
	the "full conversation history" requirement) is always visible, same
	always-visible-history pattern as FeedbackReports.vue.
-->

<script setup>
import AuthenticatedLayout from '@/Layouts/AuthenticatedLayout.vue';
import HelpLink from '@/Components/HelpLink.vue';
import { Head, Link } from '@inertiajs/vue3';
import TextInput from '@/Components/TextInput.vue';
import TextArea from '@/Components/TextArea.vue';
import SearchSelect from '@/Components/SearchSelect.vue';
import RIForm from '@/Components/RIForm.vue';
import Modal from '@/Components/Modal.vue';
import InputLabel from '@/Components/InputLabel.vue';
import PrimaryButton from '@/Components/PrimaryButton.vue';
import SecondaryButton from '@/Components/SecondaryButton.vue';
import { t } from '@/i18n';

defineProps({
    breadcrumb: {
        type: Array,
    },
    // Whether to show the decision buttons at all — see routes/web/receiving.php.
    // The endpoints are still independently gated server-side either way;
    // this just avoids offering an action already known to 403.
    canDecide: {
        type: Boolean,
        default: false,
    },
});

const contactMethodOptions = [
    { value: 'phone', label: t('Commons.text.phone_2') },
    { value: 'email', label: t('Commons.button.email') },
    { value: 'in_person', label: t('Commons.text.in_person_2') },
    { value: 'other', label: t('Commons.button.other') },
];

const statusLabels = {
    offered: t('Commons.text.offered'),
    pending: t('Commons.text.pending_arrival'),
    refused: t('Commons.text.refused'),
    diverted: t('Commons.text.diverted'),
    cancelled: t('Commons.text.cancelled'),
    received: t('Commons.text.received_2'),
};

const statusClasses = {
    offered: 'don_badge_offered',
    pending: 'don_badge_pending',
    refused: 'don_badge_terminal',
    diverted: 'don_badge_terminal',
    cancelled: 'don_badge_terminal',
    received: 'don_badge_received',
};
</script>

<template>
    <Head :title="$t('Commons.title.donation_offers')" />
    <AuthenticatedLayout :breadcrumb="breadcrumb">
        <RIForm
            ref="riform"
            :title="$t('Commons.title.donation_offers')"
            datasource="/json/donation-offers"
            :newrecordcaption="$t('Pages.text.log_a_donation_offer')"
            :filter="offerFilter"
            :sort="offerSort"
            @select="onOpenRecord"
            @new="onOpenRecord"
        >
            <template #listactions>
                <label class="don_checkbox">
                    <input v-model="pendingOnly" type="checkbox" />
                    {{ $t('Pages.label.pending_eta_sorted_only', {}) }}
                </label>
                <Link href="/receiving" class="don_backlink">{{ $t('Pages.text.back_to_receiving', {}) }}</Link>
                <HelpLink guide="donation-offers">{{ $t('Pages.text.donation_offers_guide', {}) }}</HelpLink>
            </template>

            <template #thead>
                <th>{{ $t('Commons.text.donor', {}) }}</th>
                <th>{{ $t('Commons.button.status', {}) }}</th>
                <th>{{ $t('Pages.label.eta_date_range') }}</th>
                <th>{{ $t('Commons.placeholder.description', {}) }}</th>
            </template>

            <template #tbody="{ record }">
                <td>{{ donorName(record) }}</td>
                <td>
                    <span class="don_badge" :class="statusClasses[record.status]">{{
                        statusLabels[record.status]
                    }}</span>
                    <span v-if="record.is_overdue" class="don_badge don_badge_overdue">overdue</span>
                </td>
                <td>{{ formatEtaRange(record.eta_start, record.eta_end) }}</td>
                <td>{{ record.description }}</td>
            </template>

            <template #default="{ record, editing }">
                <div class="ri_formtable">
                    <div class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.label.donor_source', {}) }}</div>
                        <SearchSelect
                            ref="donorSelect"
                            v-model="record.person_id"
                            optionsource="/json/people"
                            display="search_label"
                            :searchfields="['organization', 'first_name', 'last_name']"
                            :placeholder="$t('Pages.placeholder.search_donors')"
                            :allowcreate="true"
                            :enabled="editing && isEditableStatus(record)"
                            @selected="
                                (p) => {
                                    creatingDonor = false;
                                    record.person = p;
                                    record.contact_person_id = null;
                                }
                            "
                            @create="startNewDonor"
                        />
                    </div>
                    <Modal :show="creatingDonor" max-width="sm" @close="creatingDonor = false">
                        <div class="space-y-4 p-6">
                            <h2 class="text-lg font-semibold">{{ $t('Commons.heading.new_donor', {}) }}</h2>
                            <div>
                                <InputLabel :value="$t('Commons.text.first_name_2')" />
                                <TextInput v-model="newDonor.first_name" class="mt-1 block w-full" autofocus />
                            </div>
                            <div>
                                <InputLabel :value="$t('Commons.text.last_name_2')" />
                                <TextInput v-model="newDonor.last_name" class="mt-1 block w-full" />
                            </div>
                            <div>
                                <InputLabel :value="$t('Commons.label.organization')" />
                                <TextInput v-model="newDonor.organization" class="mt-1 block w-full" />
                            </div>
                            <p v-if="donorError" class="text-sm text-red-700">{{ donorError }}</p>
                            <div class="flex justify-end gap-3">
                                <SecondaryButton :disabled="donorSaving" @click="creatingDonor = false">{{
                                    $t('Commons.button.cancel', {})
                                }}</SecondaryButton>
                                <PrimaryButton :disabled="donorSaving" @click="saveNewDonor(record)">{{
                                    $t('Commons.button.save_donor', {})
                                }}</PrimaryButton>
                            </div>
                        </div>
                    </Modal>

                    <template v-if="record.person_id && record.person?.is_organization">
                        <div class="ri_fieldset">
                            <div class="ri_fieldlabel">{{ $t('Commons.text.contact_person', {}) }}</div>
                            <SearchSelect
                                ref="contactSelect"
                                v-model="record.contact_person_id"
                                :optionsource="`/json/people?parent_person_id=${record.person_id}`"
                                display="full_name"
                                :searchfields="['first_name', 'last_name']"
                                :placeholder="$t('Pages.placeholder.search_contacts_at_this')"
                                :allowcreate="true"
                                :enabled="editing && isEditableStatus(record)"
                                @create="startNewContact"
                            />
                        </div>
                        <Modal :show="creatingContact" max-width="sm" @close="creatingContact = false">
                            <div class="space-y-4 p-6">
                                <h2 class="text-lg font-semibold">{{ $t('Commons.heading.new_contact', {}) }}</h2>
                                <div>
                                    <InputLabel :value="$t('Commons.text.first_name_2')" />
                                    <TextInput v-model="newContact.first_name" class="mt-1 block w-full" autofocus />
                                </div>
                                <div>
                                    <InputLabel :value="$t('Commons.text.last_name_2')" />
                                    <TextInput v-model="newContact.last_name" class="mt-1 block w-full" />
                                </div>
                                <div>
                                    <InputLabel :value="$t('Commons.placeholder.phone')" />
                                    <TextInput v-model="newContact.phone" class="mt-1 block w-full" />
                                </div>
                                <p v-if="contactError" class="text-sm text-red-700">{{ contactError }}</p>
                                <div class="flex justify-end gap-3">
                                    <SecondaryButton :disabled="contactSaving" @click="creatingContact = false">{{
                                        $t('Commons.button.cancel', {})
                                    }}</SecondaryButton>
                                    <PrimaryButton :disabled="contactSaving" @click="saveNewContact(record)">{{
                                        $t('Commons.button.save_contact', {})
                                    }}</PrimaryButton>
                                </div>
                            </div>
                        </Modal>
                    </template>

                    <div class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.what_s_being_offered', {}) }}</div>
                        <TextArea v-model="record.description" :enabled="editing && isEditableStatus(record)" />
                    </div>

                    <!-- Only when logging a new offer: recorded on the offer's first history entry
					     (DonationOfferController::store). Later calls go through Log a Call. -->
                    <template v-if="!record.id">
                        <div class="ri_fieldset">
                            <div class="ri_fieldlabel">{{ $t('Pages.text.how_did_the_offer', {}) }}</div>
                            <select v-model="record.contact_method" class="ri_forminput" :disabled="!editing">
                                <option :value="null">{{ $t('Commons.text.not_recorded', {}) }}</option>
                                <option value="phone">{{ $t('Commons.text.phone_2', {}) }}</option>
                                <option value="email">{{ $t('Commons.button.email', {}) }}</option>
                                <option value="in_person">{{ $t('Commons.text.in_person', {}) }}</option>
                                <option value="other">{{ $t('Commons.button.other', {}) }}</option>
                            </select>
                        </div>
                        <div class="ri_fieldset">
                            <div class="ri_fieldlabel">{{ $t('Pages.text.notes_from_the_conversation', {}) }}</div>
                            <TextArea v-model="record.notes" :enabled="editing" />
                        </div>
                    </template>

                    <div v-if="record.status === 'offered'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.rough_eta_window_if', {}) }}</div>
                        <div class="ri_formcontrol don_etarange">
                            <input
                                v-model.lazy="record.eta_start"
                                type="date"
                                class="ri_forminput"
                                :disabled="!editing"
                            />
                            <span>{{ $t('Commons.text.to') }}</span>
                            <input
                                v-model.lazy="record.eta_end"
                                type="date"
                                class="ri_forminput"
                                :disabled="!editing"
                            />
                        </div>
                    </div>

                    <template v-if="record.status === 'pending'">
                        <div class="ri_fieldset">
                            <div class="ri_fieldlabel">{{ $t('Commons.text.eta_window', {}) }}</div>
                            <div class="ri_formcontrol don_etarange">
                                <input
                                    v-model.lazy="record.eta_start"
                                    type="date"
                                    class="ri_forminput"
                                    :disabled="!editing"
                                />
                                <span>{{ $t('Commons.text.to') }}</span>
                                <input
                                    v-model.lazy="record.eta_end"
                                    type="date"
                                    class="ri_forminput"
                                    :disabled="!editing"
                                />
                            </div>
                        </div>
                        <div class="ri_fieldset">
                            <div class="ri_fieldlabel">{{ $t('Commons.text.transit_notes', {}) }}</div>
                            <TextArea v-model="record.transit_notes" :enabled="false" />
                        </div>
                    </template>

                    <div v-if="record.status === 'refused'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.refused_because', {}) }}</div>
                        <TextArea v-model="record.refused_reason" :enabled="false" />
                    </div>
                    <div v-if="record.status === 'diverted'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.diverted_to', {}) }}</div>
                        <TextInput v-model="record.diverted_to" :enabled="false" />
                    </div>
                    <div v-if="record.status === 'cancelled'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.cancelled_because', {}) }}</div>
                        <TextArea v-model="record.cancelled_reason" :enabled="false" />
                    </div>
                </div>

                <!-- Donor history: past donations, requests, and offers, so the
				     decision isn't made blind. Each subsection always shows its
				     header, even empty — a section that just disappears when
				     there's nothing to show reads as "did this load?" rather
				     than "there's genuinely none." -->
                <template v-if="record.person">
                    <h3 class="don_subhead">{{ $t('Commons.heading.donor_history', {}) }}</h3>

                    <h4 class="don_subsubhead">{{ $t('Commons.heading.donations', {}) }}</h4>
                    <div v-if="!pastDonations(record).length" class="ri_hint">
                        {{ $t('Pages.text.no_prior_donations_on', {}) }}
                    </div>
                    <ul v-else class="don_historylist">
                        <li v-for="d in pastDonations(record)" :key="'d' + d.id">
                            {{ $t('Commons.text.donation_2') }} {{ d.id }} — {{ d.order_date }} —
                            {{ d.status?.name || $t('Commons.text.unknown_status') }}
                        </li>
                    </ul>

                    <h4 class="don_subsubhead">{{ $t('Commons.heading.requests', {}) }}</h4>
                    <div v-if="!pastRequests(record).length" class="ri_hint">
                        {{ $t('Pages.text.no_prior_requests_on', {}) }}
                    </div>
                    <ul v-else class="don_historylist">
                        <li v-for="d in pastRequests(record)" :key="'r' + d.id">
                            {{ $t('Commons.text.request') }} {{ d.id }} — {{ d.order_date }} —
                            {{ requestStatusLabel(d.status?.name) }}
                        </li>
                    </ul>

                    <h4 class="don_subsubhead">{{ $t('Commons.heading.offers', {}) }}</h4>
                    <div v-if="!pastOffers(record).length" class="ri_hint">
                        {{ $t('Pages.text.no_prior_offers_on', {}) }}
                    </div>
                    <ul v-else class="don_historylist">
                        <li v-for="o in pastOffers(record)" :key="'o' + o.id">
                            {{ $t('Commons.text.offer') }} {{ o.id }} — {{ o.status_date }} —
                            {{ statusLabels[o.status] }}
                        </li>
                    </ul>
                </template>

                <!-- Full audit trail: every transition, who/when/how/notes -->
                <h3 class="don_subhead">{{ $t('Commons.button.history', {}) }}</h3>
                <div class="don_historylog">
                    <div v-for="log in record.status_logs || []" :key="log.id" class="don_logentry">
                        <span class="font-semibold">
                            {{ logHeadline(log) }}
                        </span>
                        by {{ log.changed_by?.full_name || $t('Commons.text.unknown') }}
                        <span class="don_logmeta"
                            >— {{ formatDateTime(log.created_at)
                            }}<template v-if="log.contact_method">
                                · {{ contactMethodLabel(log.contact_method) }}</template
                            ></span
                        >
                        <div v-if="log.notes" class="don_lognotes">{{ log.notes }}</div>
                    </div>
                </div>
            </template>

            <template #actions="{ editing, record, save, cancel }">
                <div class="ri_formactions">
                    <template v-if="editing">
                        <button class="ri_defaultbutton" @click="save()">{{ $t('Commons.button.save', {}) }}</button>
                        <button class="ri_formbutton" @click="cancel()">{{ $t('Commons.button.cancel', {}) }}</button>
                    </template>
                    <button v-else class="ri_defaultbutton" @click="cancel()">
                        {{ $t('Pages.button.back_to_list', {}) }}
                    </button>
                </div>

                <!-- Decisions are actions on the offer, not field edits — they're
				     always available here regardless of the record's own
				     edit-lock toggle above, so approving/refusing/etc. doesn't
				     require first unlocking the record for editing. -->
                <template v-if="record.status === 'offered' && canDecide">
                    <h3 class="don_subhead">{{ $t('Commons.heading.decision', {}) }}</h3>
                    <div class="don_decisionrow">
                        <button class="ri_defaultbutton" @click="startDecision(record, 'approve')">
                            {{ $t('Commons.button.approve', {}) }}
                        </button>
                        <button class="ri_formbutton" @click="startDecision(record, 'refuse')">
                            {{ $t('Commons.button.refuse', {}) }}
                        </button>
                        <button class="ri_formbutton" @click="startDecision(record, 'divert')">
                            {{ $t('Commons.button.divert', {}) }}
                        </button>
                    </div>
                </template>
                <p v-else-if="record.status === 'offered'" class="ri_hint">
                    {{ $t('Pages.text.deciding_this_offer_approve', {}) }}
                </p>

                <template v-if="record.status === 'pending' && canDecide">
                    <h3 class="don_subhead">{{ $t('Commons.heading.decision', {}) }}</h3>
                    <div class="don_decisionrow">
                        <button class="ri_formbutton" @click="startDecision(record, 'cancel')">
                            {{ $t('Commons.button.cancel_offer', {}) }}
                        </button>
                        <button class="ri_defaultbutton" @click="startDecision(record, 'match')">
                            {{ $t('Pages.button.match_to_arrival', {}) }}
                        </button>
                    </div>
                    <p class="ri_hint">
                        {{ $t('Commons.text.or', {}) }}
                        <Link :href="`/receiving?match_offer_id=${record.id}`">{{
                            $t('Pages.link.start_a_new_receiving', {})
                        }}</Link>.
                    </p>
                </template>

                <!-- A follow-up call that doesn't decide anything — the donor
				     pushes the ETA out or adds detail before anyone's
				     approved/refused it yet. Available whenever a decision
				     would be (offered or pending), separate from those
				     buttons since it doesn't change the status. -->
                <template v-if="record.status === 'offered' || record.status === 'pending'">
                    <div class="don_decisionrow">
                        <button class="ri_formbutton" @click="startDecision(record, 'note')">
                            {{ $t('Pages.button.log_a_call_update', {}) }}
                        </button>
                    </div>
                </template>

                <!-- Inline confirm panel — shown after a decision button is clicked -->
                <div v-if="decision" class="don_decisionpanel">
                    <h4 class="don_subhead">
                        {{
                            {
                                approve: $t('Commons.heading.approve_offer'),
                                refuse: $t('Commons.heading.refuse_offer'),
                                divert: $t('Commons.heading.divert_offer'),
                                cancel: $t('Commons.button.cancel_offer'),
                                match: $t('Pages.button.match_to_arrival'),
                                note: $t('Pages.heading.log_a_call_update'),
                            }[decision.action]
                        }}
                    </h4>

                    <div v-if="decision.action === 'note'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.eta_window', {}) }}</div>
                        <div class="ri_formcontrol don_etarange">
                            <input v-model.lazy="decision.eta_start" type="date" class="ri_forminput" />
                            <span>{{ $t('Commons.text.to') }}</span>
                            <input v-model.lazy="decision.eta_end" type="date" class="ri_forminput" />
                        </div>
                    </div>
                    <div v-if="decision.action === 'note'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.what_s_being_offered_2', {}) }}</div>
                        <TextArea v-model="decision.description" />
                    </div>

                    <div v-if="decision.action === 'approve'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.eta_window_start_required', {}) }}</div>
                        <div class="ri_formcontrol don_etarange">
                            <input v-model.lazy="decision.eta_start" type="date" class="ri_forminput" />
                            <span>{{ $t('Commons.text.to') }}</span>
                            <input v-model.lazy="decision.eta_end" type="date" class="ri_forminput" />
                        </div>
                    </div>
                    <div v-if="decision.action === 'approve'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.transit_notes', {}) }}</div>
                        <TextArea v-model="decision.transit_notes" />
                    </div>

                    <div v-if="decision.action === 'refuse'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.reason_required', {}) }}</div>
                        <TextArea v-model="decision.refused_reason" />
                    </div>

                    <div v-if="decision.action === 'divert'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.diverted_to_required', {}) }}</div>
                        <TextInput v-model="decision.diverted_to" />
                    </div>

                    <div v-if="decision.action === 'cancel'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.reason_required', {}) }}</div>
                        <TextArea v-model="decision.cancelled_reason" />
                    </div>

                    <div v-if="decision.action === 'match'" class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Pages.text.match_to_arrived_donation', {}) }}</div>
                        <SearchSelect
                            v-model="decision.donation_id"
                            optionsource="/json/donation-offers/unmatched-donations"
                            display="label"
                            :searchfields="['label']"
                            :placeholder="$t('Pages.placeholder.search_unmatched_intakes')"
                        />
                    </div>

                    <div class="ri_fieldset">
                        <div class="ri_fieldlabel">{{ $t('Commons.text.contact_method', {}) }}</div>
                        <select v-model="decision.contact_method" class="ri_forminput">
                            <option :value="null">—</option>
                            <option v-for="o in contactMethodOptions" :key="o.value" :value="o.value">
                                {{ o.label }}
                            </option>
                        </select>
                    </div>
                    <div class="ri_fieldset">
                        <div class="ri_fieldlabel">
                            {{ $t('Commons.text.notes') }}{{ decision.action === 'note' ? ' (required)' : '' }}:
                        </div>
                        <TextArea v-model="decision.notes" />
                    </div>

                    <p v-if="decisionError" class="ri_error">{{ decisionError }}</p>
                    <div class="ri_formactions">
                        <button :disabled="decisionSaving" class="ri_defaultbutton" @click="confirmDecision(record)">
                            {{ $t('Commons.button.confirm', {}) }}
                        </button>
                        <button class="ri_formbutton" @click="decision = null">
                            {{ $t('Commons.button.cancel', {}) }}
                        </button>
                    </div>
                </div>
            </template>
        </RIForm>
    </AuthenticatedLayout>
</template>

<script>
import axios from 'axios';
import { invalidateOptions } from '@/Components/SearchSelect.vue';
// t já é importado no <script setup> acima (mesmo escopo de módulo).

export default {
    data() {
        return {
            // Defaults to showing everything — defaulting this to true hid a
            // just-logged offer (status 'offered', not yet 'pending') right
            // after saving it, with no visible explanation why.
            pendingOnly: false,

            creatingDonor: false,
            newDonor: { first_name: '', last_name: '', organization: '' },
            donorSaving: false,
            donorError: null,

            creatingContact: false,
            newContact: { first_name: '', last_name: '', phone: '' },
            contactSaving: false,
            contactError: null,

            decision: null, // { action, ...fields }
            decisionSaving: false,
            decisionError: null,
        };
    },
    computed: {
        offerFilter() {
            const pendingOnly = this.pendingOnly;
            return (record) => (pendingOnly ? record.status === 'pending' : true);
        },
        offerSort() {
            return (a, b) => {
                if (!a.eta_start && !b.eta_start) return 0;
                if (!a.eta_start) return 1;
                if (!b.eta_start) return -1;
                return new Date(a.eta_start) - new Date(b.eta_start);
            };
        },
    },
    methods: {
        donorName(record) {
            return record.person?.full_name || t('Pages.text.no_donor_recorded');
        },
        formatDateTime(value) {
            return value ? new Date(value).toLocaleString() : '';
        },
        // Parses a "YYYY-MM-DD" string as a local calendar date, not UTC —
        // `new Date("YYYY-MM-DD")` is spec'd to parse as UTC midnight, which
        // can render as the wrong day in a timezone west of UTC.
        formatLocalDate(value) {
            if (!value) return '';
            const [y, m, d] = value.split('-').map(Number);
            return new Date(y, m - 1, d).toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
        },
        formatEtaRange(start, end) {
            if (!start) return '';
            const startLabel = this.formatLocalDate(start);
            if (!end || end === start) return startLabel;
            return `${startLabel} – ${this.formatLocalDate(end)}`;
        },
        contactMethodLabel(value) {
            return (
                {
                    phone: t('Commons.text.phone_2'),
                    email: t('Commons.button.email'),
                    in_person: t('Commons.text.in_person_2'),
                    other: t('Commons.button.other'),
                }[value] || value
            );
        },
        // A logNote() entry (follow-up call, no decision made) has
        // from_status === to_status — distinguish that from the initial
        // "logged as" entry (from_status null) and an actual transition.
        // Duplicates the <script setup> statusLabels map by value (same
        // reason contactMethodLabel() above duplicates its options rather
        // than importing them: methods here run outside script setup's
        // scope and can't see its top-level consts).
        logHeadline(log) {
            const labels = {
                offered: t('Commons.text.offered'),
                pending: t('Commons.text.pending_arrival'),
                refused: t('Commons.text.refused'),
                diverted: t('Commons.text.diverted'),
                cancelled: t('Commons.text.cancelled'),
                received: t('Commons.text.received_2'),
            };
            if (!log.from_status) return t('Pages.text.logged_as_p0', { p0: labels[log.to_status] });
            if (log.from_status === log.to_status) return t('Pages.text.update_p0', { p0: labels[log.to_status] });
            return `${labels[log.from_status]} → ${labels[log.to_status]}`;
        },
        isEditableStatus(record) {
            // !record.id covers a brand-new record before its first save,
            // regardless of whatever status the template happens to carry.
            return !record.id || record.status === 'offered' || record.status === 'pending';
        },
        // Person.orderDonations (order_donations here, per Inertia's snake_case
        // props) returns every Transaction for this person regardless of
        // type — donations and orders share one table. Split by type rather
        // than showing one undifferentiated list, since "New Order"/"Ready
        // to Fill" statuses only make sense for orders and are confusing
        // mislabeled as a "Donation".
        pastDonations(record) {
            return (record.person?.order_donations || []).filter(
                (d) => d.type === 'donation' && d.id !== record.donation_id,
            );
        },
        pastRequests(record) {
            return (record.person?.order_donations || []).filter((d) => d.type === 'order');
        },
        // Backend/DB language stays "order" (status strings, permission
        // keys, routes); partner-facing UI language says "Request" instead
        // — swap the word in an order's status name for display only.
        requestStatusLabel(statusName) {
            return statusName
                ? statusName.replace(t('Commons.text.order_2'), t('Commons.text.request_2'))
                : t('Commons.text.unknown_status');
        },
        pastOffers(record) {
            return (record.person?.donation_offers || []).filter((o) => o.id !== record.id);
        },

        onOpenRecord() {
            this.creatingDonor = false;
            this.creatingContact = false;
            this.donorError = null;
            this.contactError = null;
            this.decision = null;
            this.decisionError = null;
        },

        // ---------- donor quick-add ----------
        startNewDonor(name) {
            this.creatingDonor = true;
            this.donorError = null;
            const parts = (name || '').trim().split(/\s+/);
            this.newDonor = {
                first_name: parts[0] || '',
                last_name: parts.slice(1).join(' '),
                organization: parts.length <= 1 ? name || '' : '',
            };
        },
        async saveNewDonor(record) {
            this.donorError = null;
            const hasName = this.newDonor.first_name.trim() && this.newDonor.last_name.trim();
            const hasOrg = (this.newDonor.organization || '').trim();
            if (!hasName && !hasOrg) {
                this.donorError = t('Pages.text.enter_a_name_first');
                return;
            }
            this.donorSaving = true;
            try {
                const response = await axios.post('/json/people', this.newDonor);
                invalidateOptions('/json/people');
                await this.$refs.donorSelect?.refresh(response.data.record.id);
                record.person_id = response.data.record.id;
                record.person = response.data.record;
                this.creatingDonor = false;
            } catch (error) {
                this.donorError = error.response?.data?.message || t('Pages.text.could_not_save_donor');
            } finally {
                this.donorSaving = false;
            }
        },

        // ---------- shipment contact quick-add ----------
        startNewContact(name) {
            this.creatingContact = true;
            this.contactError = null;
            const parts = (name || '').trim().split(/\s+/);
            this.newContact = { first_name: parts[0] || '', last_name: parts.slice(1).join(' '), phone: '' };
        },
        async saveNewContact(record) {
            this.contactError = null;
            if (!this.newContact.first_name.trim() && !this.newContact.last_name.trim()) {
                this.contactError = t('Pages.text.enter_the_contact_s');
                return;
            }
            this.contactSaving = true;
            try {
                const response = await axios.post('/json/people', {
                    ...this.newContact,
                    parent_person_id: record.person_id,
                });
                invalidateOptions(`/json/people?parent_person_id=${record.person_id}`);
                await this.$refs.contactSelect?.refresh(response.data.record.id);
                record.contact_person_id = response.data.record.id;
                this.creatingContact = false;
            } catch (error) {
                this.contactError = error.response?.data?.message || t('Pages.text.could_not_save_contact');
            } finally {
                this.contactSaving = false;
            }
        },

        // ---------- decisions: approve/refuse/divert/cancel/match ----------
        // eta_start/eta_end arrive from the server as a plain "YYYY-MM-DD"
        // string (deliberately uncast on the model — see DonationOffer.php),
        // which is exactly what <input type="date"> expects.
        toDateInput(value) {
            return value || '';
        },
        startDecision(record, action) {
            this.decisionError = null;
            this.decision = {
                action,
                eta_start: this.toDateInput(record.eta_start),
                eta_end: this.toDateInput(record.eta_end),
                description: record.description || '',
                transit_notes: '',
                refused_reason: '',
                diverted_to: '',
                cancelled_reason: '',
                donation_id: null,
                contact_method: null,
                notes: '',
            };
        },
        async confirmDecision(record) {
            this.decisionError = null;
            const { action } = this.decision;

            if (action === 'approve' && !this.decision.eta_start) {
                this.decisionError = t('Pages.text.enter_an_eta');
                return;
            }
            if (action === 'refuse' && !this.decision.refused_reason.trim()) {
                this.decisionError = t('Pages.text.enter_a_reason');
                return;
            }
            if (action === 'divert' && !this.decision.diverted_to.trim()) {
                this.decisionError = t('Pages.text.enter_where_this_was');
                return;
            }
            if (action === 'cancel' && !this.decision.cancelled_reason.trim()) {
                this.decisionError = t('Pages.text.enter_a_reason');
                return;
            }
            if (action === 'match' && !this.decision.donation_id) {
                this.decisionError = t('Pages.text.select_the_arrived_intake');
                return;
            }
            if (action === 'note' && !this.decision.notes.trim()) {
                this.decisionError = t('Pages.text.enter_a_note_describing');
                return;
            }

            // 'note' (a follow-up call that doesn't decide anything) hits
            // its own endpoint — every other action shares the /{action}
            // naming convention.
            const endpoint = action === 'note' ? t('Commons.text.note') : action;

            this.decisionSaving = true;
            try {
                const response = await axios.post(`/json/donation-offers/${record.id}/${endpoint}`, this.decision);
                Object.assign(record, response.data.record);
                this.decision = null;
                this.$refs.riform?.fetchRecords();
            } catch (error) {
                this.decisionError = error.response?.data?.message || t('Pages.text.could_not_save');
            } finally {
                this.decisionSaving = false;
            }
        },
    },
};
</script>

<style scoped>
.don_subhead {
    margin-top: 1.5em;
}
.don_subsubhead {
    margin-top: 0.75em;
    font-size: 0.9em;
    color: #555;
}
.don_checkbox {
    display: flex;
    align-items: center;
    gap: 0.4em;
    font-weight: normal;
}
.don_backlink {
    color: #007bff;
    text-decoration: underline;
    font-size: 0.9em;
    align-self: center;
}
.don_badge {
    display: inline-block;
    margin-right: 0.4em;
    padding: 0.1em 0.5em;
    font-size: 0.8em;
    border-radius: 3px;
    background: #f3f4f6;
    color: #374151;
}
.don_badge_offered {
    background: #dbeafe;
    color: #1e40af;
}
.don_badge_pending {
    background: #fef3c7;
    color: #92400e;
}
.don_badge_received {
    background: #dcfce7;
    color: #166534;
}
.don_badge_terminal {
    background: #f3f4f6;
    color: #6b7280;
}
.don_badge_overdue {
    background: #fee2e2;
    color: #991b1b;
}
.don_historylist {
    margin: 0.25em 0 0.75em 1.25em;
    font-size: 0.9em;
    color: #444;
}
.don_historylog {
    margin: 0.5em 0;
}
.don_etarange {
    display: flex;
    align-items: center;
    gap: 0.5em;
}
.don_etarange .ri_forminput {
    width: auto;
}
.don_logentry {
    border: 1px solid #e5e7eb;
    border-radius: 4px;
    background: #fafafa;
    padding: 0.5em 0.75em;
    margin-bottom: 0.4em;
    font-size: 0.85em;
}
.don_logmeta {
    color: #888;
}
.don_lognotes {
    margin-top: 0.25em;
    color: #333;
}
.don_decisionrow {
    display: flex;
    gap: 0.5em;
    flex-wrap: wrap;
    margin: 0.5em 0;
}
.don_decisionpanel {
    border: 1px solid #e5e7eb;
    border-radius: 4px;
    padding: 0.75em;
    margin-top: 0.75em;
    background: #fafafa;
}
</style>
