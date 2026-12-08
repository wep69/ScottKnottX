# Guia de validação no Windows 11 — ScottKnottX 0.4.0 (Fase 6F)

**Versão do pacote:** 0.4.0 · **Data:** 2026-12-08
**Repositório:** https://github.com/wep69/ScottKnottX

> **O que foi verificado localmente e o que é procedimento para Windows.**
> Este guia foi escrito e revisto em Linux (R 4.6.2, pandoc 3.7.0.2,
> TinyTeX), onde o executor `inst/validation/run_validation.R` foi
> executado de verdade nos perfis `static` e `smoke` (ver
> `working/logs/65-*.log` e `working/FASE6F-relatorio.md`). **Nada
> neste guia foi executado num Windows**: não há Windows neste
> ambiente. Tudo o que diz respeito a instalação e comandos Windows
> é **procedimento a executar** pelo validador, com os comandos
> prontos para copiar nas secções 2–4 e os critérios de aprovação na
> secção 6. Os pontos que dependem apenas do pacote (não do sistema
> operativo) e já foram verificados em Linux estão marcados
> **[verificado em Linux]**; os pontos que só o Windows pode provar
> estão marcados **[executar no Windows]**.

## 1. Programas necessários

Instale nesta ordem. Use as versões estáveis correntes salvo indicação
em contrário; registe a versão exata de cada um no relatório de
resultados (§7).

| Programa | Para quê | Onde obter | Observação |
|---|---|---|---|
| R 4.6.2 (ou a versão `release` corrente) | Executar o pacote, os testes e o check | https://cran.r-project.org/bin/windows/base/ | O protocolo de referência usa o R 4.6.2; se usar outra versão, registe-a — os resultados deixam de ser comparáveis 1:1 com os de Linux |
| Rtools 4.6 (Rtools46) | Compilar e verificar pacotes no Windows; exigido por `R CMD check` | https://cran.r-project.org/bin/windows/Rtools/ | **Sem Rtools o `R CMD check` falha.** A versão do Rtools tem de corresponder à versão principal do R (R 4.6.x → Rtools46). Após instalar, confirme com `Sys.which("make")` em R — tem de devolver um caminho |
| RStudio (opcional) | Edição e execução interativa | https://posit.co/download/rstudio-desktop/ | Opcional: todo o protocolo corre no PowerShell e no RScript sem RStudio |
| Python 3.12+ (opcional) | Regenerar os infográficos SVG (`inst/infographics/scripts/`) e o catálogo | https://www.python.org/downloads/windows/ | Só preciso se for validar os infográficos; marque `python --version` no registo |
| Pandoc 3.7.0.2 | Construir as vinhetas e o manual | https://github.com/jgm/pandoc/releases | O protocolo de referência usa a 3.7.0.2. Confirme com `pandoc --version` |
| TinyTeX | LaTeX para o manual PDF e as vinhetas PDF | Dentro do R: `install.packages("tinytex"); tinytex::install_tinytex()` | Depois de instalar, corra `tinytex::tlmgr_install("makeindex")` — sem `makeindex` o manual PDF falha (ver §5) |
| PowerShell 5.1+ | Executar os comandos deste guia | Já incluído no Windows 11 | Use o **PowerShell**, não o `cmd.exe`: os comandos de ambiente abaixo são de PowerShell |

**[executar no Windows]** Confirmação rápida após instalar tudo
(copie e cole no PowerShell):

```powershell
Rscript -e "cat(R.version.string, '\n'); cat('pandoc:', Sys.which('pandoc'), '\n'); cat('make:', Sys.which('make'), '\n'); cat('tinytex:', tinytex::is_tinytex(), '\n')"
pandoc --version | Select-Object -First 1
```

## 2. Preparação do ambiente (PowerShell)

**[executar no Windows]** Crie uma pasta de trabalho e defina as
variáveis de ambiente da sessão. Os caminhos abaixo usam
`$HOME\skx-validation`; ajuste se preferir outra pasta. Feche e
reabra o PowerShell se instalar programas no meio — o `PATH` só é
re-lido ao abrir uma nova sessão.

```powershell
# 1. Pasta de trabalho (não use C:\Users\...\AppData\Local\Temp: o R
#    pode apagar ficheiros temporários a meio de um check longo)
New-Item -ItemType Directory -Force -Path "$HOME\skx-validation" | Out-Null
Set-Location "$HOME\skx-validation"

# 2. Obter a cópia de trabalho do pacote (substitua <caminho> pelo
#    local onde recebeu o .zip / o clone; nunca valide dentro de uma
#    pasta sincronizada com OneDrive/Dropbox — os locks corrompem o check)
#    Exemplo com git:
#    git clone https://github.com/wep69/ScottKnottX.git
#    ou descompacte o zip recebido para "$HOME\skx-validation\ScottKnottX-main"

# 3. Variáveis de ambiente da sessão (válidas só neste PowerShell)
$env:TMPDIR = "$HOME\skx-validation\tmp"
New-Item -ItemType Directory -Force -Path $env:TMPDIR | Out-Null
$env:LC_ALL = "en_US.UTF-8"
$env:_R_CHECK_CRAN_INCOMING_REMOTE_ = "false"
$env:_R_CHECK_SYSTEM_CLOCK_ = "false"

# 4. R: o downloader interno falha atrás de alguns proxies; use curl
#    (crie o ficheiro se não existir)
if (-not (Test-Path "$HOME\Documents\.Rprofile")) {
  'options(download.file.method = "curl")' | Out-File "$HOME\Documents\.Rprofile" -Encoding utf8
}
```

**[executar no Windows]** Instale as dependências do pacote (uma só
vez; demora alguns minutos):

```powershell
Rscript -e "options(download.file.method='curl'); install.packages(c('devtools','rcmdcheck','testthat','knitr','rmarkdown','emmeans','ggplot2','rlang','xtable','MASS','lme4','lmerTest','pbkrtest','glmmTMB','gamlss','gamlss.dist','DHARMa','svglite','betareg','geepack','mgcv','ordinal'), repos='https://cloud.r-project.org')"
```

> Nota: `cluster` vem com a instalação base do R no Windows. A
> vinheta v14 já não usa `agricolae`/`multcomp` (corrigido na 6A,
> `FASE6-v14-fix-relatorio.md`), por isso esses dois pacotes **não**
> são precisos para o check **[verificado em Linux]**.

## 3. O protocolo — comandos prontos para copiar

**[executar no Windows]** Corra os passos **por ordem, um de cada
vez**, cada um no seu ficheiro de log. **Nunca corra dois
`R CMD check` ao mesmo tempo** na mesma pasta: partilham
`ScottKnottX.Rcheck` e corrompem os logs um do outro
**[verificado em Linux]**.

```powershell
Set-Location "$HOME\skx-validation"
$env:TMPDIR = "$HOME\skx-validation\tmp"
$env:LC_ALL = "en_US.UTF-8"
$env:_R_CHECK_CRAN_INCOMING_REMOTE_ = "false"
$env:_R_CHECK_SYSTEM_CLOCK_ = "false"

# Passo 0 — executor 6F, perfil static (rápido, sem instalar nada)
Rscript "ScottKnottX-main\inst\validation\run_validation.R" --profile static --pkg "ScottKnottX-main" --workdir "$HOME\skx-validation\run-static" --logdir "$HOME\skx-validation\logs" 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-static-runner.log"

# Passo 1 — build (esperado: exit 0; "creating vignettes ... OK")
R CMD build ScottKnottX-main 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-build.log"
#    regista: o nome do tarball e o SHA-256
Get-FileHash ScottKnottX_0.4.0.tar.gz -Algorithm SHA256 | Tee-Object "$HOME\skx-validation\logs\win-sha256.txt"

# Passo 2 — check --as-cran (esperado: 0 ERROR, 0 WARNING; ver §6)
#    demora ~10 min (o rebuild das 15 vinhetas domina o tempo)
R CMD check --as-cran ScottKnottX_0.4.0.tar.gz 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-check.log"
Get-Content "ScottKnottX.Rcheck\00check.log" | Select-String "^Status:"

# Passo 3 — suite testthat fora do check (esperado: FAIL 0 | WARN 1 | SKIP 0 | PASS 405 + testes 6C/6F)
Rscript -e "options(download.file.method='curl'); devtools::test('ScottKnottX-main', reporter='summary')" 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-testthat.log"

# Passo 4 — executor 6F, perfil smoke (instalação em biblioteca própria + testes essenciais + SK_report_bundle)
Rscript "ScottKnottX-main\inst\validation\run_validation.R" --profile smoke --pkg "ScottKnottX-main" --workdir "$HOME\skx-validation\run-smoke" --logdir "$HOME\skx-validation\logs" 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-smoke-runner.log"

# Passo 5 — executor 6F, perfil full (repete build/check/testes a partir de cópia independente; demora ~15 min)
Rscript "ScottKnottX-main\inst\validation\run_validation.R" --profile full --pkg "ScottKnottX-main" --workdir "$HOME\skx-validation\run-full" --logdir "$HOME\skx-validation\logs" 2>&1 | Tee-Object "$HOME\skx-validation\logs\win-full-runner.log"
```

Se preferir, o passo 5 substitui os passos 1–3 (faz build, check e
testes a partir de uma cópia independente, com logs separados). Faça
1–3 **ou** 5, não os dois em simultâneo.

## 4. Verificação rápida do relatório ( smoke do `SK_report_bundle`)

**[executar no Windows]** Depois do passo 4 (ou de instalar o
pacote), gere um relatório de exemplo e abra o HTML no navegador:

```powershell
Rscript -e "options(download.file.method='curl'); devtools::load_all('ScottKnottX-main', quiet=TRUE); set.seed(5); d <- expand.grid(trt=factor(LETTERS[1:5]), rep=1:12); d$y <- rpois(nrow(d), c(3,3.2,6,9,9.2)[d$trt]); m <- glm(y ~ trt, poisson(), data=d); sk <- SK(m, which='trt', B=199, seed=1); f <- SK_report_bundle(sk, B=99, seed=6201, file=file.path(tempdir(), 'SK_report_bundle.html')); cat('ficheiro:', as.character(f), '\n'); cat('falhas registadas:', length(attr(f, 'failures')), '\n')"
```

Abra o HTML e confirme: partição {E, D, C} / {A, B}, tabela
consolidada com IC mvnorm e bootstrap, duas figuras embutidas,
`sessionInfo()` e `Seed: 6201` **[verificado em Linux]**.

## 5. Diagnóstico de falhas comuns

| Sintoma | Causa provável | Correção |
|---|---|---|
| `R CMD check` falha a abrir `Rtools` / `'make' not found` | Rtools não instalado, ou versão errada para o R | Instale o Rtools correspondente ao R (`R 4.6.x → Rtools46`); feche e reabra o PowerShell; confirme `Sys.which("make")` em R |
| `LaTeX errors when creating PDF version` / `pdflatex is not available` | TinyTeX fora do `PATH`, ou `makeindex` em falta | `tinytex::install_tinytex()` e `tinytex::tlmgr_install("makeindex")`; teste isolado com `R CMD Rd2pdf` antes de repetir o check |
| Check aborta em `checking DESCRIPTION meta-information` com erro de `setlocale` | Locale `en_US.UTF-8` indisponível no Windows | No Windows use `$env:LC_ALL = "C.UTF-8"` (ou omita `LC_ALL`) e registe a substituição no relatório — é a mesma situação documentada para Linux em `VALIDATION_LOCAL.md` §29 |
| `cannot open URL 'https://CRAN.R-project.org/...'` no incoming check | Rede/proxy bloqueia o acesso ao CRAN a partir do R | É ambiental, não é defeito do pacote: confirme com `curl` no PowerShell que o CRAN é alcançável e mantenha `_R_CHECK_CRAN_INCOMING_REMOTE_=false` |
| `download.file()` falha dentro do R mas o `curl` funciona | Downloader interno do R bloqueado pelo proxy | `options(download.file.method = "curl")` (ver §2, passo 4) |
| `No space left` / escritas falham em `%TEMP%` | `%TEMP%` pequeno ou com limpeza agressiva | Use `$env:TMPDIR` numa pasta com espaço (ver §2); confirme com `Get-PSDrive C` |
| NOTE `Skipping checking HTML validation: no command 'tidy' found` / `package 'V8' unavailable` | `tidy`/`V8` ausentes | **Esperado neste ambiente** (também em Linux): o NOTE é ambiental, não é defeito do pacote. Instale `tidy` e `V8` só se for exigido um check com 0 NOTEs |
| Check morre a meio do rebuild das vinhetas sem erro no log | Dois checks em simultâneo, ou a sessão foi fechada | Nunca corra dois checks ao mesmo tempo; relance um só check do zero |
| `R CMD INSTALL` falha com `files ... missing from 'Collate' field: report-bundle.R` | `R/report-bundle.R` (6F) ainda não está no `Collate` do `DESCRIPTION` — pendência conhecida até à 6D | **Não é falha do validador.** Registe o erro como está e envie o log: a correção (uma linha no `Collate` + `export()` no `NAMESPACE`) é da subfase 6D. O perfil `smoke` do executor falha no mesmo ponto por esta razão **[verificado em Linux]** |
| Testes com 1 warning em `test-optional-models.R:7` | Esperado: `SK_preflight()` status `review` para `glmerMod` | Sem ação; registe-o como o warning esperado **[verificado em Linux]** |
| Vinhetas em falta após instalar com `pak` | O `pak` não tem interruptor de vinhetas e não as constrói | Comportamento esperado do `pak`, não é defeito do pacote; use `remotes::install_github("wep69/ScottKnottX", build_vignettes = TRUE)` ou o fluxo assistido de `VALIDATION_LOCAL.md` §9 |

## 6. Critérios de aprovação (Windows)

**[executar no Windows]** A validação Windows é aprovada quando
**todos** os itens abaixo estão `PASS` (ou `N/A` justificado):

| # | Critério | Evidência |
|---|---|---|
| W-01 | `R CMD build` exit 0; tarball `ScottKnottX_0.4.0.tar.gz` com SHA-256 registado | `win-build.log`, `win-sha256.txt` |
| W-02 | `R CMD check --as-cran`: **0 ERROR, 0 WARNING**; NOTEs só os ambientais conhecidos (§5) | `win-check.log`, `00check.log` (`Status:`) |
| W-03 | Testthat fora do check: **FAIL 0**, WARN 1 (o esperado), PASS = total da suite (405 da linha de base + testes 6C/6F) | `win-testthat.log` |
| W-04 | Executor 6F perfil `smoke`: `smoke-install` e `smoke-r` PASS (ou FAIL apenas pelo `Collate` da 6F, registado como pendência da 6D) | `win-smoke-*-summary.md` |
| W-05 | 15 vinhetas reconstruídas no check sem erro | `00check.log` (`re-building of vignette outputs ... OK`) |
| W-06 | Manual PDF construído | `00check.log` (`checking PDF version of manual ... OK`) |
| W-07 | `SK_report_bundle()` gera o HTML com as secções esperadas (§4) | HTML gerado + `win-testthat.log` |
| W-08 | Nenhum `ACCOUNT` placeholder; `LICENSE` presente; URL `wep69/ScottKnottX` | executor static (`static-license`, `static-no-account-placeholder`) |

**Exceção registada:** até à subfase 6D, o `R CMD check` no Windows
**vai falhar na instalação** por `report-bundle.R` não estar no
`Collate` (ver §5). Nesse caso a validação Windows fica **NO-GO
condicional**: registe o erro exato, envie os logs, e repita o check
após a 6D. Não contorne editando o `DESCRIPTION` localmente — o
resultado deixaria de corresponder ao pacote validado.

## 7. Como enviar as evidências

**[executar no Windows]** Junte num único `.zip` e envie ao
responsável pela liberação:

```powershell
Compress-Archive -Path "$HOME\skx-validation\logs\win-*.log", "$HOME\skx-validation\logs\win-*.txt", "$HOME\skx-validation\logs\win-*-summary.md", "ScottKnottX.Rcheck\00check.log" -DestinationPath "$HOME\skx-validation\evidencias-windows-0.4.0.zip"
```

Inclua no envio, em texto (no corpo da mensagem ou num
`README-windows.txt` dentro do zip):

```text
ScottKnottX validation run — Windows 11 — version 0.4.0
Date (UTC):
Validator:
Machine / OS: Windows 11 (build: winver)
R:               (R.version.string)
Rtools:          (versão; Sys.which("make"))
Pandoc:          (pandoc --version)
TinyTeX:         (tinytex::is_tinytex(); makeindex: sim/não)
Locale:          (valor de $env:LC_ALL)
TMPDIR:          (pasta; espaço livre no início)
download.file.method: curl

Step                          Exit  Duration  Log file                      Result
R CMD build                   __    ______    win-build.log                 tarball + SHA-256
R CMD check --as-cran         __    ______    win-check.log                 Status: __ ERROR, __ WARNING, __ NOTEs
devtools::test                __    ______    win-testthat.log              [ FAIL __ | WARN __ | SKIP __ | PASS __ ]
Executor static               __    ______    win-static-runner.log         FAIL/ERROR: __
Executor smoke                __    ______    win-smoke-runner.log          FAIL/ERROR: __
SK_report_bundle smoke        __    ______    (ficheiro HTML)               partição {E, D, C} / {A, B}: sim/não

Deviations from the expected result and their cause:
- ________________________________________________________________________

Release recommendation (Windows): GO / NO-GO, because ______________________________
```

**Não resuma um passo que não correu.** Se um passo não foi
executado, escreva `not run` e o motivo — um `not run` é informação,
um passo inventado é um defeito de validação.

## 8. O que este guia não cobre

- **Submissão ao CRAN e publicação no GitHub:** fora do âmbito
  desta subfase; nada é publicado por este guia.
- **Matriz multiplataforma completa** (macOS, R-devel, R-hub) e
  **`renv`/lockfile:** pendentes desde a Fase 5; este guia cobre
  apenas o Windows 11.
- **Rodada confirmatória da Fase C (NREP 1000):** pendente desde a
  Fase 3; não é executada por este guia.
- **Validação visual dos infográficos e do atlas:** ver
  `FASE6B-relatorio.md` §5 (verificação visual feita em Linux com
  cairosvg); no Windows, a inspeção visual dos PDFs é manual
  (critério MANUAL).
