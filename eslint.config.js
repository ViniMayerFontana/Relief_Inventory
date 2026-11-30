import js from '@eslint/js';
import pluginVue from 'eslint-plugin-vue';
import globals from 'globals';
import prettier from 'eslint-config-prettier';

export default [
    {
        ignores: [
            'vendor/**',
            'node_modules/**',
            'public/**',
            'storage/**',
            'backups/**',
            'launcher/**',
            'print-client/**',
        ],
    },
    js.configs.recommended,
    ...pluginVue.configs['flat/recommended'],
    prettier,
    {
        files: ['resources/js/**/*.{js,vue}'],
        languageOptions: {
            ecmaVersion: 'latest',
            sourceType: 'module',
            globals: {
                ...globals.browser,
            },
        },
        rules: {
            'no-undef': 'off', // páginas Inertia recebem globals via Vite/Laravel
            // catch(e) sem uso é idiomatico em handlers Vue; params nomeados 'e'/'error'
            // em callbacks também são permitidos (padrão predominante no código atual).
            'no-unused-vars': [
                'error',
                {
                    args: 'none',
                    caughtErrors: 'none',
                    varsIgnorePattern: '^_',
                },
            ],
            // Head/Link do Inertia têm esses nomes por convenção do framework.
            'vue/no-reserved-component-names': 'off',
            // Slots com variáveis não usadas renomeadas com prefixo "_" no código.
            'vue/no-unused-vars': ['error', { ignorePattern: '^_' }],
        },
    },
    {
        // RISubform muta a prop `records` diretamente (push/splice) para autosave
        // por linha — refatorar envolve risco funcional (ver relatório da task-1).
        files: ['resources/js/Components/RISubform.vue'],
        rules: {
            'vue/no-mutating-props': 'warn',
        },
    },
    {
        files: ['resources/js/Pages/**/*.vue'],
        rules: {
            'vue/multi-word-component-names': 'off',
        },
    },
    {
        // Componentes compartilhados herdam nomes curtos da convenção Breeze/Jetstream.
        files: ['resources/js/Components/**/*.vue'],
        rules: {
            'vue/multi-word-component-names': 'off',
        },
    },
];
