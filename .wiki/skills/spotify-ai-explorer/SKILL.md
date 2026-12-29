---
name: spotify-ai-explorer
description: Habilidades do AI Explorer do Backstage (Spotify) — descoberta e uso de skills de agente
source: custom + skills/spotify-ai-explorer/SKILL.md
disciplines:
  - research
  - backend
categories:
  - skills
  - ai-explorer
  - backstage
lifecycle: experimental
owner: prompt-engineer
usecases:
  - Descobrir skills disponíveis no catálogo do AI Explorer
  - Instalar e configurar skills de fontes externas (npx skills add)
  - Estruturar SKILL.md seguindo o formato do Spotify AI Explorer
labels:
  - spotify
  - ai-explorer
  - skills
allowed-tools: view grep glob
---

# Spotify AI Explorer Skills

Esta skill codifica o formato e o processo de descoberta de skills do AI Explorer do Backstage (Spotify), conforme documentado em https://backstage.spotify.com/docs/portal/core-features-and-plugins/ai-explorer/skills.

## O que é uma skill

Uma skill é um conjunto multi-arquivo de instruções que equipa um agente de IA com capacidades, tipicamente conhecimento especializado ou fluxos de trabalho. Enquanto regras são diretrizes curtas, skills são mais ricas: podem incluir procedimentos passo a passo, arquivos de referência, templates de código e exemplos.

## Formato SKILL.md

Uma skill é um diretório contendo um `SKILL.md` e opcionalmente arquivos de suporte:

```
minha-skill/
├── SKILL.md           # Obrigatório — ponto de entrada
├── references/        # Opcional — arquivos de referência
│   ├── schema.md
│   └── examples.md
└── templates/         # Opcional — templates de código
    └── migration.ts
```

### Frontmatter do SKILL.md

| Campo | Obrigatório | Descrição |
| - | - | - |
| `name` | Sim | Nome legível da skill |
| `description` | Sim | Descrição curta do que a skill faz |
| `disciplines` | Não | Áreas de expertise (ex: `backend`, `web`, `data`) |
| `categories` | Não | Áreas de tópico (ex: `databases`, `testing`) |
| `owner` | Não | Time que mantém a skill |
| `lifecycle` | Não | `experimental`, `production`, ou `deprecated` (padrão: `experimental`) |
| `usecases` | Não | Casos de uso específicos que a skill aborda |
| `labels` | Não | Tags livres para categorização adicional |
| `dependsOn` | Não | Refs de entidades `AiResource` das quais esta skill depende |
| `license` | Não | Identificador de licença (ex: `MIT`, `Apache-2.0`) |
| `compatibility` | Não | Requisitos de compatibilidade de ambiente/runtime (máx 500 chars) |
| `allowed-tools` | Não | Lista separada por espaços de ferramentas pré-aprovadas |

## Descoberta de skills

Skills são descobertas automaticamente pelos provedores de entidade do AI Explorer — nenhum `catalog-info.yaml` é necessário. Os provedores escaneiam organizações GitHub configuradas por qualquer arquivo chamado `SKILL.md`. Metadados são extraídos do frontmatter do `SKILL.md` (`name` e `description` são obrigatórios), e a propriedade recai sobre `CODEOWNERS` se não especificada no frontmatter.

Basta commitar um arquivo `SKILL.md` em qualquer diretório de um repositório escaneado e o AI Explorer o coletará na próxima varredura.

## Como instalar skills externas

Use `npx skills add <fonte>` para instalar skills de fontes externas (repositórios GitHub, pacotes npm, etc.). Exemplo:

```bash
npx skills add owner/repo
npx skills add https://github.com/usuario/skills --skill nome-da-skill
```

No repositório `wiki-ai-v2`, as skills instaladas via `npx` são gerenciadas por `scripts/init-agents.sh` (seção `SKILL_INSTALLS`) e copiadas para `.agents/skills/`.
