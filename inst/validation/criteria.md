# Critérios de liberação — ScottKnottX 0.4.0 (Fase 6F)

**Fonte canónica:** `criteria.csv` (esta matriz é a versão legível da
mesma tabela; em caso de divergência, vale o CSV). **20 critérios**,
um por linha, cada um com a evidência exigida e a regra de aprovação.

**Regra geral de aprovação:** uma área só é aprovada quando **todos**
os seus critérios estão `PASS`. Um critério `MISSING` (dependência
ausente) ou `MANUAL` (verificação humana) não aprova a área: ele
precisa da evidência correspondente ou de uma aceitação registada por
escrito (quem aceitou, porquê, e o que fica pendente). Um critério
`FAIL` bloqueia a liberação até ser resolvido ou explicitamente
aceito com motivo registado. Nenhum número, DOI ou resultado pode ser
citado sem a fonte indicada na coluna de evidência.

## 1. Integridade (INT)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| INT-01 | `R CMD build` passa; tarball `ScottKnottX_0.4.0.tar.gz` com SHA-256 registado | log do build; SHA-256 do tarball | exit 0 e SHA-256 registado |
| INT-02 | `R CMD check --as-cran` com 0 ERROR e 0 WARNING; NOTEs apenas os ambientais conhecidos (validação HTML pulada sem tidy/V8; New submission em primeira submissão) | `00check.log`, linha `Status:` | 0 ERROR, 0 WARNING; qualquer outro NOTE tem de ser explicado |
| INT-03 | Todos os arquivos R listados no `Collate`; todo `@export` do roxygen registado no `NAMESPACE`; todo export com página `.Rd` (alias) em `man/` | executor static: `static-collate`, `static-namespace-exports`, `static-man-pages` | os três checks PASS (pendência conhecida: `report-bundle.R` e as 10 funções 6C aguardam a 6D) |

## 2. Núcleo estatístico (EST)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| EST-01 | Suíte testthat: 0 falhas; apenas o warning esperado (`test-optional-models.R:7`, `SK_preflight()` status `review` para `glmerMod`) | log `devtools::test` / testes no check | FAIL 0 e WARN ≤ 1 (o esperado) |
| EST-02 | Nos exemplos de referência (lm gaussiano e GLM Poisson, 5 tratamentos) a partição recupera a estrutura verdadeira ({E, D, C} / {A, B} no Poisson) e a tabela consolidada confere com `SK_table()` (tol 1e-8) | executor smoke: comparações numéricas; vinhetas v00/v10 | partição e números conferem |

## 3. Contribuições / partição (PAR)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| PAR-01 | Letras de grupo exclusivas dentro de cada estrato (`SK.by`/`SK.list` sem mistura entre estratos) e multiplicidade correta: `family.size` e alpha efetivo exatos (n = 4 níveis, escopo `analysis`: `family.size` 6, alpha efetivo 0.05/6 com Bonferroni); escopo global compartilha o orçamento entre análises | testes `test-global-interactions-plots`, `test-fase6c-consolidated`, `test-advanced-estimands-multiplicity`; `VALIDATION_LOCAL.md` §12 | letras exclusivas e valores exatos conferidos |

## 4. Bootstrap (BOOT)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| BOOT-01 | Cobertura medida dos intervalos `SK_bootstrap_ci()` (lm gaussiano, NREP 400, nível 0.95): percentil 0,931 e normal 0,935, sem alegar cobertura nominal exata | Fase 3, `logs/23f-bootstrap-ci-coverage-400.R` | números citados são os medidos; alegar 0,95 é FAIL |
| BOOT-02 | `SK_consolidated_table()`: IC bootstrap conferem com `SK_bootstrap_ci()` com mesma semente/B (tol 1e-8); classes sem suporte devolvem colunas bootstrap `NA` com aviso e `boot.note`, sem erro | executor smoke; testes `test-fase6c-consolidated` | igualdade numérica e degradação graciosa |

## 5. Experimentação (EXP)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| EXP-01 | Compatibilidade legada: DIC/DBC, fatorial, split-plot e aninhados sem regressão contra o ScottKnott 1.4-0 (`Result`, `stat` e `clus` iguais dentro da tolerância) | `VALIDATION_LOCAL.md` §10; testes legados | sem diferença não explicada |

## 6. Modelos mistos (MIX)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| MIX-01 | LMM: `df.method` kenward-roger/satterthwaite/asymptotic produzem EMMs e partições registadas; `SK_preflight()` sinaliza modelo singular e poucos clusters (< 10) | testes `test-mixed-sensitivity`; `VALIDATION_LOCAL.md` §§14–15 | métodos e sinalizações funcionam |
| MIX-02 | Adaptadores glmmTMB/GAMLSS/geeglm/betareg/clm/clmm/gam: EMMs e covariâncias conferem com `emmeans` direto; `SK.betareg(target = "quantile")` recusado com erro informativo; bootstrap recusado onde não suportado | testes `test-phaseC-model-extensions` e `test-components-functionals` | todos os testes de adaptadores passam |

## 7. Predição / estabilidade (PRED)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| PRED-01 | `SK_partition_stability()`: reprodutível com semente fixa (`all.equal`, tol 1e-12); pares do mesmo grupo mais estáveis que pares entre grupos; `exact.match` registado | testes `test-fase6c-consolidated`; `inst/figures-fase6/partition-stability.csv` | reprodutibilidade e ordenação das estabilidades |
| PRED-02 | Fase C: FWER por família reportado com MCSE e NREP/B registados; nenhuma alegação de controle de FWER para GEE com poucos clusters (FWER 0,24–0,33 com 12 clusters, NREP 100) | Fase C desenvolvimento (`phaseC-dev-100/phaseC_summary.csv`); vinhetas v08/v13 | números e limites citados como medidos; confirmatória NREP 1000 registada como pendente |

## 8. Visualizações (VIS)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| VIS-01 | `SK_plot()`: `letters`/`bands`/`brackets`/`none` constroem ggplot e passam em `ggplot_build()`; brackets funcionam em interação e facetas sem fallback silencioso para letras; `SK_plot_alt_text()` e sidecar `.alt.txt` em `SK_save_plot()` | testes `test-plots-fase4` e `test-plots`; `VALIDATION_LOCAL.md` §20 | todos os modos constroem com alt text |
| VIS-02 | Figuras 6C (forest, estabilidade, heatmaps de V, árvore, contrastes, 3D) geradas de verdade em R 4.6.2 com sementes registadas em `inst/figures-fase6/README.md` | `inst/figures-fase6/` (13 arquivos + README); testes `test-fase6c-consolidated` | figuras presentes e testes passam |

## 9. Documentação (DOC)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| DOC-01 | 15 vinhetas (v00–v14) constroem no build e no rebuild do check; 27 chaves citadas, 0 faltantes / 0 não resolvidas; `.bib` e `.ris` sincronizados (31 entradas, DOIs verificados na 6E) | logs do build/check; `FASE6E-relatorio.md` §1 | vinhetas OK e citações resolvidas |
| DOC-02 | Manual PDF constrói; `tools::checkRd` com 0 problemas nos 19 + 10 + 1 arquivos `.Rd`; exemplos das páginas executam (pré-voo antes do check) | log do check (manual PDF OK); `checkRd` | manual OK e `checkRd` limpo |

## 10. Publicação (PUB)

| ID | Critério | Evidência | Aprovação |
|---|---|---|---|
| PUB-01 | Autoria e licença: `Authors@R` com ORCIDs validados; `LICENSE` GPL-2 presente na raiz do repositório e excluído do tarball via `.Rbuildignore`; URL e BugReports `https://github.com/wep69/ScottKnottX`; nenhum placeholder `ACCOUNT` | `DESCRIPTION`; `LICENSE`; executor static (`static-license`, `static-no-account-placeholder`) | todos os itens conferidos |
| PUB-02 | Reprodutibilidade: `SK_report_bundle()` gera HTML autocontido com partição, tabela consolidada, figuras, preflight, `sessionInfo()`, versão do pacote, semente e `B.used`; dados brutos nunca incluídos por padrão (só com opt-in explícito) | testes `test-report-bundle.R`; executor smoke | todos os testes do report bundle passam |
| PUB-03 | Validação multiplataforma: `R CMD check` executado no Windows 11 seguindo o guia `inst/validation/windows-11-validation-guide.md`, com evidências enviadas; ou registado como pendente com responsável e prazo | guia Windows 11; evidências enviadas (logs) | check Windows com 0 ERROR/0 WARNING, ou pendência registada e aceite por escrito |

## Estado nesta subfase (2026-12-08, executor 6F)

Verificado localmente (Linux, R 4.6.2) nesta subfase: INT-03 está
**FAIL** até à 6D (`report-bundle.R` fora do `Collate`,
`SK_report_bundle` sem `export()`, 10 funções 6C sem `.Rd`) —
bloqueia a liberação mas não o resto do trabalho; EST-01 está
**PASS** via `load_all` (suíte completa: 16 ficheiros, 103 blocos,
593 expectativas, 0 falhas, 2 warnings — 1 esperado do `glmerMod`
e 1 ambiental `timedatectl`; ver `working/logs/65-test-count.log`),
mas **não** dentro do `R CMD check`, que não chega a instalar o
pacote; EST-02, BOOT-02 e PUB-02 estão **PASS** no perfil smoke do
executor (ver `working/logs/65-smoke-*.log`); DOC-01 está **PASS**
no perfil static (15 vinhetas com YAML válido, `.bib` presente).
O perfil full (`R CMD build` + `R CMD check --as-cran`) tem
**7 FAIL com uma só causa raiz** — a instalação falha pelo
`Collate` em falta, logo não há tarball nem `Status:` de check
(ver `working/logs/65-full-runner.log`); deve ser repetido após a
6D. PUB-03 (Windows) é **MANUAL/pendente**: não há Windows neste
ambiente; o procedimento está no guia e a execução cabe a um
validador Windows. A rodada confirmatória da Fase C (NREP 1000,
citada em PRED-02) continua pendente desde a Fase 3.
