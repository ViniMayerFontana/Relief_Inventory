#!/usr/bin/env bash
# Creates the epic + 3 feature sub-issues for the iconv/mbstring fatal.
# Requires a gh token with repo/issues write scope:
#   GH_TOKEN=<token-with-issues-write> bash create-issue-tree.sh
set -euo pipefail
REPO="ViniMayerFontana/Relief_Inventory"
TMP=$(mktemp -d)

# ---------------------------------------------------------------- epic
EPIC_BODY=$(cat <<'EOF'
**Epic** (labels `epic`/`feature` não podem ser criadas pelo PAT atual — aplicar manualmente se desejado)

## Problema
`npm run test:integration` (`php artisan test --testsuite=Feature`) morre com:

```
PHP Fatal error: Uncaught Error: Call to undefined function Symfony\Polyfill\Mbstring\iconv()
  in vendor/symfony/polyfill-mbstring/Mbstring.php:1598
```

## Diagnóstico (verificado no container buildbox)
- PHP 8.5.13 (Alpine 3.25) instalado como `php85` + `php85-common` **sem** `php85-mbstring` e **sem** `php85-iconv`:
  `php -m` não lista mbstring/iconv; `function_exists('iconv') === false`; `function_exists('mb_convert_encoding') === false`.
- O polyfill `symfony/polyfill-mbstring`, sem a ext-mbstring nativa, cai para `iconv()` — que também não existe → fatal.
- O crash ocorre dentro do error renderer do console (`Application::splitStringByWidth`), então qualquer falha vira fatal duplo e a suíte não reporta nada útil.
- `composer.json` declara `ext-sodium` mas **não** `ext-mbstring`/`ext-iconv`, então `composer install` não detecta o ambiente quebrado.

## Aceite do épico
- [ ] Todas as features abaixo fechadas
- [ ] `php -m` mostra mbstring e iconv no ambiente dev
- [ ] `npm run test:integration` executa a suíte Feature sem fatal de polyfill (falhas de teste legítimas são escopo do epic #11)
- [ ] `composer check-platform-reqs` falha com mensagem clara em ambiente sem as extensões

## Sub-issues
(preenchidos automaticamente ao criar as features)
EOF
)
EPIC=$(gh issue create --repo "$REPO" --title "Epic: fix fatal Call to undefined function iconv() breaking test:integration" --body "$EPIC_BODY")
EPIC_N=${EPIC##*/}
echo "Epic: #$EPIC_N $EPIC"

# ------------------------------------------------------- feature 1
F1=$(gh issue create --repo "$REPO" --title "Install php85-mbstring + php85-iconv in the dev/buildbox container" \
 --body "$(cat <<EOF
**Feature** — sub-issue do epic #$EPIC_N (label \`feature\`)

## Contexto
O container buildbox (Alpine 3.25) só tem \`php85\` + \`php85-common\`. mbstring e iconv existem no apk, mas não estão instalados:

    apk search php85 | grep -E 'mbstring|iconv'
    # php85-iconv-8.5.13-r0
    # php85-mbstring-8.5.13-r0

## Escopo (owner: Dev NodeJS — ambiente/stack de dev)
- Instalar no container dev: \`apk add php85-mbstring php85-iconv\`.
- Identificar onde a imagem do container dev/buildbox é construída e adicionar os dois pacotes à lista de instalação (provisionamento IaC/entrypoint do buildbox), para que não se perca ao recriar o container.
- Se o container não puder ser reconstruído agora, aplicar o \`apk add\` como hotfix imediato e registrar no repositório de infra onde o pacote deve entrar permanentemente.

## Aceite
- [ ] \`php -m\` lista mbstring e iconv
- [ ] \`php -r 'var_dump(function_exists("mb_convert_encoding"), function_exists("iconv"));'\` → bool(true) para ambos
- [ ] O pacote está persistido na definição da imagem/container (não só no runtime vivo)

## Validação
    php -m | grep -E '^(mbstring|iconv)$'
    vendor/bin/pest --testsuite=Feature --filter=SchemaDocFreshTest  # smoke rápido
EOF
)")
F1_N=${F1##*/}

# ------------------------------------------------------- feature 2
F2=$(gh issue create --repo "$REPO" --title "Declare ext-mbstring and ext-iconv platform requirements in composer.json" \
 --body "$(cat <<EOF
**Feature** — sub-issue do epic #$EPIC_N (label \`feature\`)

## Contexto
\`composer.json\` exige \`php: ^8.4\` e \`ext-sodium\`, mas não \`ext-mbstring\`/\`ext-iconv\`. Laravel/Symfony dependem de mbstring; sem a exigência explícita, um ambiente sem a extensão instala tudo e só explode em runtime com um fatal obscuro no polyfill.

## Escopo (owner: Dev PHP)
- Em \`composer.json\` → \`require\`, adicionar:
  - \`"ext-mbstring": "*"\`
  - \`"ext-iconv": "*"\`
- Rodar \`composer update --lock\` (ou \`composer validate\` + regenerar hash do lock) para manter \`composer.lock\` consistente.
- Verificar se o CI roda \`composer check-platform-reqs\`; se não roda, incluir essa checagem no job de CI (falha rápida com mensagem clara em vez de fatal em runtime).
- CódigoGraph: checar se algum polyfill/pacote do composer.json já depende implicitamente de iconv (\`league/csv\`, \`spatie/laravel-pdf\`) antes do merge.

## Aceite
- [ ] \`composer.json\` exige ext-mbstring e ext-iconv
- [ ] \`composer.lock\` atualizado e \`composer validate\` passa
- [ ] Em ambiente sem as extensões, \`composer install\` e \`composer check-platform-reqs\` falham com mensagem explicando qual extensão falta
- [ ] CI (se existir pipeline PHP) valida platform reqs

## Validação
    composer validate
    composer check-platform-reqs
EOF
)")
F2_N=${F2##*/}

# ------------------------------------------------------- feature 3
F3=$(gh issue create --repo "$REPO" --title "Verify test:integration runs clean after extension fix (branch 11-integration-tests)" \
 --body "$(cat <<EOF
**Feature** — sub-issue do epic #$EPIC_N (label \`feature\`). Depende de: as features 1 e 2 do epic #$EPIC_N.

## Escopo (owner: Tester)
No branch \`11-integration-tests\`, após instalar php85-mbstring + php85-iconv e declarar as extensões no composer:

1. \`php artisan config:clear && composer dump-autoload\`
2. \`npm run test:integration\` — a suíte Feature deve EXECUTAR (sem fatal de polyfill/iconv).
3. Classificar o resultado: testes que passam de verdade vs. falhas legítimas pertencentes ao epic #11 (as falhas reais de integração devem ser reportadas como comentário/lista no epic #11, não corrigidas aqui).
4. Evidência no fechamento: comandos + exit codes + contagem de testes (passed/failed/errors).

## Aceite
- [ ] Nenhum fatal \`Call to undefined function iconv()\` / \`mb_convert_encoding()\`
- [ ] Suíte Feature roda até o fim e produz resumo de resultados
- [ ] Falhas legítimas listadas e encaminhadas ao epic #11

## Validação
    npm run test:integration; echo "exit=$?"
EOF
)")
F3_N=${F3##*/}

# ------------------------------------------------- link as sub-issues (REST sub_issues API)
for n in "$F1_N" "$F2_N" "$F3_N"; do
  gh api --method POST "repos/$REPO/issues/$EPIC_N/sub_issue" -F sub_issue_id="$(gh api "repos/$REPO/issues/$n" --jq .id)" >/dev/null || \
    echo "warn: could not link #$n as sub-issue (token scope?); comments still link them"
done
# comentários de vinculação como fallback redundante:
gh issue comment "$EPIC_N" --repo "$REPO" --body "Sub-issues: #$F1_N, #$F2_N, #$F3_N" >/dev/null
for n in "$F1_N" "$F2_N" "$F3_N"; do
  gh issue comment "$n" --repo "$REPO" --body "Sub-issue do epic #$EPIC_N" >/dev/null
done
echo "Done: epic #$EPIC_N; features #$F1_N #$F2_N #$F3_N"
rm -rf "$TMP"
