<!-- This file is part of the Relief Inventory Project (https://reliefinventory.app)
     Licensed under the GNU GPL v. 3. See LICENSE.md for details -->

<!-- NewItemModal.vue

	The "Add New Item" box: adds a SKU row to the master item list (POST /json/items), creating a new item type
	and category on the way if asked. Shared by Donation Sorting and Training Mode's product scan page. Mount it
	with v-if when it should show; it starts from `initial`:

	  { description, upc }                    opened by hand (e.g. the item search's "add new")
	  { scan: { code, online, suggestion } }  opened from an unknown barcode scan (a UpcResolver result): the UPC
	                                          and any suggestion are filled in, and if the online lookup is still
	                                          'pending' it is fetched here (GET /json/upc/suggest)

	Emits `saved(item, scan)` with the new item row, `close(fromScan)` on Cancel or a click outside, and — only
	when `allowCarton` — `carton(code)` when the person says the barcode is on a case of items already in the list
	(the parent opens its carton dialog). Keys typed while the box itself has focus are a scanner firing again
	before the person chose anything: they are swallowed and the "not found" tone repeats.
-->

<script>
import SearchSelect, { invalidateOptions } from '@/Components/SearchSelect.vue';
import axios from 'axios';
import { playScanUnknown } from '@/scanSounds';
import { t } from '@/i18n';

// show the barcode the way it is printed: UPC-A / EAN-13 without the GTIN-14 padding zeros
export function displayCode(code) {
    return code.startsWith('00') ? code.slice(2) : code.startsWith('0') ? code.slice(1) : code;
}

export default {
    components: { SearchSelect },
    props: {
        initial: { type: Object, default: () => ({}) },
        allowCarton: { type: Boolean, default: true },
    },
    emits: ['saved', 'close', 'carton'],
    data() {
        const scan = this.initial.scan ? { ...this.initial.scan } : null;
        const suggestion = scan?.suggestion;
        return {
            modal: {
                description: scan
                    ? [suggestion?.brand, suggestion?.description, suggestion?.size_text].filter(Boolean).join(' ')
                    : this.initial.description || '',
                upc: scan ? displayCode(scan.code) : this.initial.upc || '',
                scan,
                kind: 'each',
                itemtype_id: null,
                creatingType: false,
                newTypeName: '',
                unit_id: null,
                category_id: null,
                creatingCategory: false,
                newCategoryName: '',
            },
            saving: false,
            error: null,
            scanBuffer: '',
        };
    },
    mounted() {
        if (this.modal.scan) {
            // Park focus on the box itself, not a field, so the next scan can't land in one (see onStrayKey).
            this.$nextTick(() => this.$refs.box?.focus());
            if (this.modal.scan.online === 'pending') this.fetchSuggestion(this.modal.scan.code);
        }
    },
    methods: {
        onStrayKey(event) {
            if (event.key === 'Enter') {
                if (this.scanBuffer.length >= 8) playScanUnknown();
                this.scanBuffer = '';
                event.preventDefault();
            } else if (/^\d$/.test(event.key)) {
                this.scanBuffer += event.key;
                event.preventDefault();
            } // anything else (Tab to reach the fields, Escape) behaves normally
        },
        // The online half of an unknown scan, filled in when it arrives. Never overwrites a description
        // the person has started typing.
        async fetchSuggestion(code) {
            let outcome;
            try {
                outcome = (await axios.get('/json/upc/suggest', { params: { code } })).data;
            } catch (error) {
                outcome = { online: 'unavailable', suggestion: null };
            }
            const scan = this.modal.scan;
            if (!scan || scan.code !== code) return;
            scan.online = outcome.online;
            scan.suggestion = outcome.suggestion;
            const suggestion = outcome.suggestion;
            if (suggestion && !this.modal.description.trim()) {
                this.modal.description = [suggestion.brand, suggestion.description, suggestion.size_text]
                    .filter(Boolean)
                    .join(' ');
            }
        },
        scanNote() {
            const scan = this.modal.scan;
            if (scan.suggestion) {
                return t('Components.text.suggested_by_placeholder_check', {
                    placeholder: scan.suggestion.source_name,
                });
            }
            return (
                {
                    pending: 'Looking up product details online...',
                    none: 'Not found in Open Food Facts or Open Products Facts - enter the details by hand.',
                    unavailable: 'The online lookup is not responding right now - enter the details by hand.',
                    throttled: 'Too many online lookups this minute - enter the details by hand.',
                    disabled: 'Online lookup is off - enter the details by hand.',
                }[scan.online] || ''
            );
        },
        close() {
            this.$emit('close', !!this.modal.scan);
        },
        // The radio on a scanned item's form: this barcode is really a case/multipack of items we
        // already carry, so map it to the item inside instead of adding a new row.
        switchToCarton() {
            this.modal.kind = 'each';
            if (this.modal.scan?.code) this.$emit('carton', this.modal.scan.code);
        },
        startNewType(name) {
            this.modal.creatingType = true;
            this.modal.newTypeName = name || '';
            this.modal.itemtype_id = null;
        },
        startNewCategory(name) {
            this.modal.creatingCategory = true;
            this.modal.newCategoryName = name || '';
            this.modal.category_id = null;
        },
        async save() {
            this.error = null;
            const modal = this.modal;

            if (!modal.description.trim()) {
                this.error = 'A description is required.';
                return;
            }
            if (!modal.creatingType && !modal.itemtype_id) {
                this.error = 'Choose an item type (or add a new one).';
                return;
            }
            if (
                modal.creatingType &&
                (!modal.newTypeName.trim() ||
                    !modal.unit_id ||
                    (!modal.creatingCategory && !modal.category_id) ||
                    (modal.creatingCategory && !modal.newCategoryName.trim()))
            ) {
                this.error = 'A new item type needs a name, a unit, and a category.';
                return;
            }

            this.saving = true;
            try {
                let categoryId = modal.category_id;
                if (modal.creatingType && modal.creatingCategory) {
                    const response = await axios.post('/json/categories', { name: modal.newCategoryName.trim() });
                    categoryId = response.data.category.id;
                    invalidateOptions('/json/categories');
                }

                let itemtypeId = modal.itemtype_id;
                if (modal.creatingType) {
                    const response = await axios.post('/json/itemtypes', {
                        name: modal.newTypeName.trim(),
                        category_id: categoryId,
                        unit_id: modal.unit_id,
                        active: true,
                        items: [],
                    });
                    itemtypeId = response.data.id;
                    invalidateOptions('/json/itemtypes/noitems');
                }

                const response = await axios.post('/json/items', {
                    itemtype_id: itemtypeId,
                    description: modal.description.trim(),
                    upc: modal.upc.trim() || null,
                });
                invalidateOptions('/json/items');
                this.$emit('saved', response.data.record, modal.scan);
            } catch (error) {
                this.error =
                    error.response?.data?.message ||
                    Object.values(error.response?.data?.errors || {})
                        .flat()
                        .join(' ') ||
                    'Could not save the new item.';
            } finally {
                this.saving = false;
            }
        },
    },
};
</script>

<template>
    <div class="nim_overlay" @click.self="close">
        <div ref="box" class="nim_box" tabindex="-1" @keydown.self="onStrayKey">
            <h3>{{ $t('Components.heading.add_new_item', {}) }}</h3>
            <p v-if="error" class="nim_error">{{ error }}</p>
            <template v-if="modal.scan">
                <p class="nim_note">{{ scanNote() }}</p>
                <img
                    v-if="modal.scan.suggestion?.image_url"
                    :src="modal.scan.suggestion.image_url"
                    alt=""
                    class="nim_image"
                />
                <div v-if="allowCarton" class="nim_field">
                    <label>{{ $t('Components.label.this_barcode_is_on', {}) }}</label>
                    <label class="nim_radio"
                        ><input v-model="modal.kind" type="radio" value="each" />
                        {{ $t('Commons.label.one_item', {}) }}</label
                    >
                    <label class="nim_radio"
                        ><input v-model="modal.kind" type="radio" value="carton" @change="switchToCarton" />
                        {{ $t('Components.label.a_case_of_items', {}) }}</label
                    >
                </div>
            </template>

            <div class="nim_field">
                <label>{{ $t('Commons.label.description', {}) }}</label>
                <input v-model="modal.description" type="text" class="ri_forminput" autofocus />
            </div>
            <div class="nim_field">
                <label>{{ $t('Commons.label.upc_optional', {}) }}</label>
                <input
                    v-model="modal.upc"
                    type="text"
                    class="ri_forminput"
                    :placeholder="$t('Commons.placeholder.scan_barcode')"
                />
            </div>

            <div v-if="!modal.creatingType" class="nim_field">
                <label>{{ $t('Commons.label.item_type', {}) }}</label>
                <SearchSelect
                    v-model="modal.itemtype_id"
                    optionsource="/json/itemtypes/noitems"
                    display="name"
                    :searchfields="['name', 'display_number']"
                    :placeholder="$t('Components.placeholder.search_item_types')"
                    :allowcreate="true"
                    @create="startNewType"
                />
            </div>
            <template v-else>
                <div class="nim_field">
                    <label>{{ $t('Components.label.new_item_type', {}) }}</label>
                    <input
                        v-model="modal.newTypeName"
                        type="text"
                        class="ri_forminput"
                        :placeholder="$t('Commons.placeholder.type_name')"
                    />
                    <button class="ri_formbutton" @click="modal.creatingType = false">
                        {{ $t('Components.button.pick_existing_instead', {}) }}
                    </button>
                </div>
                <div class="nim_field">
                    <label>{{ $t('Commons.label.measured_by', {}) }}</label>
                    <SearchSelect
                        v-model="modal.unit_id"
                        optionsource="/json/units"
                        display="name"
                        :placeholder="$t('Components.placeholder.unit_e_g_each')"
                    />
                </div>
                <div v-if="!modal.creatingCategory" class="nim_field">
                    <label>{{ $t('Commons.label.category', {}) }}</label>
                    <SearchSelect
                        v-model="modal.category_id"
                        optionsource="/json/categories"
                        display="name"
                        :placeholder="$t('Components.placeholder.search_categories')"
                        :allowcreate="true"
                        @create="startNewCategory"
                    />
                </div>
                <div v-else class="nim_field">
                    <label>{{ $t('Commons.label.new_category', {}) }}</label>
                    <input
                        v-model="modal.newCategoryName"
                        type="text"
                        class="ri_forminput"
                        :placeholder="$t('Commons.placeholder.category_name')"
                    />
                    <button class="ri_formbutton" @click="modal.creatingCategory = false">
                        {{ $t('Components.button.pick_existing_instead', {}) }}
                    </button>
                </div>
            </template>

            <div class="nim_buttons">
                <button class="ri_defaultbutton" :disabled="saving" @click="save">
                    {{ saving ? $t('Components.button.saving') : $t('Commons.button.save_item') }}
                </button>
                <button class="ri_formbutton" @click="close">{{ $t('Commons.button.cancel', {}) }}</button>
            </div>
        </div>
    </div>
</template>

<style scoped>
.nim_overlay {
    position: fixed;
    inset: 0;
    background: rgba(0, 0, 0, 0.45);
    display: flex;
    align-items: center;
    justify-content: center;
    z-index: 50;
}
.nim_box {
    background: #fff;
    border-radius: 10px;
    padding: 20px;
    width: min(560px, 94vw);
    max-height: 90vh;
    overflow-y: auto;
}
.nim_box:focus {
    outline: none; /* focused only to catch stray scans; no visible ring */
}
.nim_box h3 {
    font-weight: bold;
    font-size: 1.1rem;
    margin-bottom: 12px;
}
.nim_field {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 8px;
    flex-wrap: wrap;
}
.nim_field label {
    font-weight: bold;
    min-width: 8em;
}
.nim_error {
    color: #b91c1c;
    margin: 6px 0;
}
.nim_note {
    color: #374151;
    margin: 6px 0;
}
.nim_image {
    max-height: 90px;
    margin: 4px 0 8px;
    border-radius: 6px;
}
.nim_radio {
    font-weight: normal !important;
    min-width: 0 !important;
}
.nim_buttons {
    display: flex;
    gap: 10px;
    margin-top: 14px;
    /* pt-BR captions are longer; wrap instead of overflowing the modal */
    flex-wrap: wrap;
}
</style>
