---
name: bulk-research
description: Pesquisa em massa usando um modelo mais barato para varredura inicial de grandes volumes de conteúdo
source: custom + skills/bulk-research/SKILL.md
disciplines:
  - research
categories:
  - research
  - bulk
lifecycle: production
owner: lead
usecases:
  - Pesquisa preliminar em grande volume de documentos/issues/PRs
  - Varredura de múltiplas fontes antes de análise detalhada com modelo caro
  - Resumo executivo de grandes conjuntos de dados textuais
labels:
  - research
  - bulk
  - cheap-model
allowed-tools: grep view glob read_bash
---

# Bulk Research — Pesquisa em Massa com Modelo Barato

Use esta skill quando precisar pesquisar grandes volumes de conteúdo (múltiplos arquivos, issues, PRs, documentação) e quiser economizar tokens usando um modelo mais barato para a varredura inicial, reservando o modelo caro apenas para a síntese final.

## Quando usar

- O usuário pede pesquisa sobre muitos arquivos/issues/PRs de uma vez
- O volume de conteúdo é grande o que justificar uma varredura preliminar barata
- A síntese final ainda requer julgamento de modelo mais capaz

## Modelo

- **Varredura/coleta**: use o modelo mais barato disponível (ex: `glm-5.3-flash` ou equivalente barato)
- **Síntese/análise final**: use o modelo padrão/caro apenas para consolidar os achados

## Passos

1. Defina o escopo da pesquisa (quais arquivos, issues, PRs, termos de busca)
2. Execute a varredura em massa com o modelo barato: `grep`, `glob`, `view`, `read_bash` para coletar conteúdo bruto
3. Filtre e estruture os resultados brutos (remova ruído, agrupe por relevância)
4. Aplique o modelo caro apenas na etapa de síntese dos achados filtrados
5. Entregue: resumo executivo, lista de achados com referências (arquivo:linha ou issue #NN), e recomendação de próximos passos

## Saída esperada

- Resumo executivo (máximo 250 tokens)
- Achados agrupados com evidências (caminho:linha ou #issue)
- Recomendação de ação ou "sem achados relevantes"
