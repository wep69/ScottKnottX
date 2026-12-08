#!/usr/bin/env python3
"""Gera os 24 infograficos SVG do ScottKnottX 0.3.0 (subfase 6B, Fase 6).

Regra central: numeros SOMENTE de resultados ja registrados/congelados
(Fase 3, relatorio e logs; Fase C de desenvolvimento, NREP=100, em
working/phaseC-dev-100/phaseC_summary.csv). Todo o resto e diagrama
conceitual e esta marcado como ESQUEMATICO no infografico e no catalogo.

Uso:  python3 generate_infographics.py [--svg-only]
Saidas (relativas a inst/infographics/):
  svg/INFOGRAFICO-NN-titulo.svg   (24 arquivos)
  catalogo-infograficos.csv
  indice.html
  atlas-infograficos.pdf          (24 paginas A4, uma por infografico)
"""
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from svgkit import Doc, OI, INK, MUTED, RULE, CW, MARGIN, W, H  # noqa: E402
import diagrams as dg  # noqa: E402

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG_DIR = os.path.join(BASE, "svg")

THEMES = {
    # nome, cor do tema (faixa/chip), cor do texto do chip,
    # cor de texto sobre branco (escurecida quando o tema claro tem pouco
    # contraste: laranja, roxo-avermelhado, azul-ceu e amarelo)
    "A": ("Fundamentos da particao", OI["blue"], "#FFFFFF", OI["blue"]),
    "B": ("Covariancia das EMMs", OI["vermillion"], "#FFFFFF",
          OI["vermillion"]),
    "C": ("Motores: mvnorm / bootstrap / chisq", OI["bluish_green"],
          "#FFFFFF", OI["bluish_green"]),
    "D": ("Multiplicidade por escopo de familia", OI["orange"], "#000000",
          "#8A6100"),
    "E": ("Estimandos e escalas", OI["reddish_purple"], "#000000",
          "#9C4A78"),
    "F": ("Interacoes", OI["sky_blue"], "#000000", "#1F6E9E"),
    "G": ("Graficos de publicacao", OI["black"], "#FFFFFF", OI["black"]),
    "H": ("Validacao e simulacao", OI["yellow"], "#000000", "#7A6E00"),
}

# fonte dos numeros quantitativos (citada nos infograficos e no catalogo)
SRC_FASEC = ("Fase C de desenvolvimento (FASE3-relatorio.md \u00a76; "
             "working/phaseC-dev-100/phaseC_summary.csv): NREP=100, B=499, "
             "motor mvnorm. Rodada confirmatoria NREP=1000 nao executada.")
SRC_BOOT = ("FASE3-relatorio.md \u00a72; logs/23f-bootstrap-ci-coverage-400.R: "
            "lm gaussiano, medias 2/2/5/8, sigma=1, n=10/nivel, B=199, "
            "bca=FALSE, nivel 0,95, NREP=400.")

INFOS = [
    dict(num=1, theme="A", title="A particao de Scott-Knott",
         subtitle="Dividir para agrupar: testes recursivos ate grupos homogeneos",
         diagram=dg.d_tree_partition,
         fundamento=[
             "O metodo divide os niveis de um fator em grupos homogeneos por "
             "testes recursivos de particao. Em cada no, procura a divisao em "
             "dois subconjuntos que maximiza a separacao entre os grupos.",
             "Se o teste nao rejeita a igualdade dentro do no, o no vira um "
             "grupo final. O numero de grupos e decidido pelos dados, nao "
             "fixado antes."],
         leitura=[
             "Niveis com a mesma letra pertencem ao mesmo grupo.",
             "As letras seguem a ordem das medias estimadas.",
             "Um no que nao se divide nao significa medias identicas \u2014 "
             "significa que o teste nao as separou."],
         funcoes=["SK()", "SK_table()"],
         cuidado="Grupos nao sao \u201ciguais\u201d no sentido de medias "
                  "identicas: sao niveis que o teste nao separou.",
         vignettes=["v00-generalized-models"],
         ver_tambem=[3, 18]),
    dict(num=2, theme="A", title="O teste de particao em cada no",
         subtitle="Uma estatistica de split, calibrada sob o nulo do no",
         diagram=dg.d_split_stat,
         fundamento=[
             "Em cada no, a estatistica de split compara a variacao entre os "
             "dois subconjuntos candidatos com a variacao dentro deles.",
             "A calibracao usa a distribuicao da estatistica sob o nulo de "
             "igualdade das medias do no \u2014 por normal multivariada "
             "(mvnorm), bootstrap ou aproximacao qui-quadrado."],
         leitura=[
             "Um split so acontece quando a estatistica excede o valor "
             "critico calibrado.",
             "Nos pequenos ou com medias proximas tendem a nao se dividir.",
             "O criterio do split (split.criterion = wald / between) e a "
             "regra de decisao (criterion) sao argumentos distintos."],
         funcoes=["SK()", "SK_diagnostics()"],
         cuidado=None,
         vignettes=["v00-generalized-models"],
         ver_tambem=[7, 8, 9]),
    dict(num=3, theme="A", title="Letras de grupo: como ler",
         subtitle="A mesma letra, o mesmo grupo \u2014 dentro daquela particao",
         diagram=dg.d_letters_bars,
         fundamento=[
             "Cada nivel recebe uma letra. Niveis com a mesma letra pertencem "
             "ao mesmo grupo; as letras seguem a ordem (crescente ou "
             "decrescente) das medias estimadas.",
             "As letras sao uma exibicao da particao, nao um teste novo: elas "
             "resumem os splits que aconteceram (ou nao) na arvore."],
         leitura=[
             "\u201ca b\u201d em dois niveis = grupos diferentes.",
             "Compare letras apenas dentro da mesma particao: cada estrato "
             "(by) tem a sua propria.",
             "A ordem das letras acompanha a ordem das medias, nao a ordem "
             "alfabetica dos niveis."],
         funcoes=["SK()", "SK_table()", "SK_plot()"],
         cuidado="Letras de estratos ou de analises diferentes nao sao "
                  "comparaveis entre si.",
         vignettes=["v00-generalized-models",
                    "v02-interactions-publication-plots"],
         ver_tambem=[1, 18]),
    dict(num=4, theme="B", title="EMMs: o que esta sendo agrupado",
         subtitle="Medias marginais estimadas, nao medias brutas",
         diagram=dg.d_emm_flow,
         fundamento=[
             "O Scott-Knott generalizado agrupa medias marginais estimadas "
             "(EMMs): medias do modelo ajustado, mediadas sobre covariaveis "
             "e outros fatores na grade de referencia.",
             "Com covariaveis ou desbalanceamento, a EMM pode diferir muito "
             "da media bruta do nivel \u2014 e e a EMM que e agrupada."],
         leitura=[
             "Pergunte sempre: media de que, condicionada a que, mediada "
             "sobre que?",
             "A grade de referencia (at, weights, by) faz parte do "
             "estimando.",
             "Mudar a grade pode mudar as EMMs \u2014 e os grupos."],
         funcoes=["SK()", "SK_table()"],
         cuidado="Agrupar medias brutas quando o modelo tem covariaveis "
                  "responde outra pergunta.",
         vignettes=["v00-generalized-models",
                    "v01-estimands-scales-reference-grids"],
         ver_tambem=[13, 14, 15]),
    dict(num=5, theme="B", title="A matriz de covariancia V das EMMs",
         subtitle="A particao usa V inteira \u2014 variancias e covariancias",
         diagram=dg.d_cov_matrix,
         fundamento=[
             "A particao usa a matriz de covariancia completa das EMMs: "
             "variancias na diagonal e covariancias fora dela.",
             "EMMs do mesmo ajuste sao correlacionadas (compartilham "
             "coeficientes e dados). Ignorar as covariancias e trata-las "
             "como independentes."],
         leitura=[
             "EPs grandes ou correlacoes altas entre EMMs tornam os splits "
             "mais conservadores.",
             "A calibracao mvnorm depende de V inteira, nao so dos EPs.",
             "SK_diagnostics() registra qual covariancia foi usada."],
         funcoes=["SK()", "SK_diagnostics()"],
         cuidado=None,
         vignettes=["v00-generalized-models",
                    "v01-estimands-scales-reference-grids"],
         ver_tambem=[7]),
    dict(num=6, theme="B", title="Quando V falha: a guarda de covariancia",
         subtitle="V degenerada para o procedimento com erro, em vez de particionar no escuro",
         diagram=dg.d_vcov_guard,
         fundamento=[
             "Se a matriz V das EMMs for nao-finita ou (numericamente) zero, "
             "SK() para com erro claro em vez de particionar com estatisticas "
             "de split indefinidas.",
             "A guarda e uma protecao, nao um defeito do ajuste: ela impede "
             "que um estimando sem incerteza definida gere grupos."],
         leitura=[
             "Leia a mensagem de erro: ela indica o motivo e o motor "
             "alternativo.",
             "V zero pode indicar problema no ajuste ou no estimando \u2014 "
             "investigue antes de trocar de motor.",
             "Caso documentado: o alvo quantil do betareg e recusado porque "
             "o emmeans devolve SE = NA para todos os niveis."],
         funcoes=["SK()", "SK_preflight()"],
         cuidado="Nunca contorne a guarda zerando a incerteza \u2014 o "
                  "problema e o estimando, nao a guarda.",
         vignettes=["v00-generalized-models", "v03-beta-regression"],
         ver_tambem=[3, 13]),
    dict(num=7, theme="C", title="Motor mvnorm: calibracao por normal multivariada",
         subtitle="O motor padrao \u2014 e a referencia dos demais",
         diagram=dg.d_mvnorm_flow,
         fundamento=[
             "O motor padrao simula a estatistica de split sob o nulo a "
             "partir da normal multivariada com a covariancia V das EMMs.",
             "E rapido e e a referencia contra a qual os outros motores sao "
             "comparados (ver SK_sensitivity())."],
         leitura=[
             "Use mvnorm quando V for confiavel: e o comportamento padrao de "
             "SK().",
             "A calibracao herda as limitacoes de V \u2014 com poucos "
             "clusters (GEE), V e ruidosa (ver infografico 12).",
             "Compare com o bootstrap quando desconfiar da aproximacao MVN."],
         funcoes=["SK(engine = \"mvnorm\")", "SK_sensitivity()"],
         cuidado=None,
         vignettes=["v00-generalized-models",
                    "v08-validation-simulation"],
         ver_tambem=[5, 8, 12]),
    dict(num=8, theme="C", title="Motor bootstrap: nulos parametricos por no",
         subtitle="Reamostrar sob o nulo restrito, em vez de aproximar por MVN",
         diagram=dg.d_bootstrap_flow,
         fundamento=[
             "O motor bootstrap reamostra respostas sob o modelo ajustado "
             "com as medias do no igualadas (nulo restrito), reajusta o "
             "modelo e recalcula a estatistica em cada replica.",
             "E mais custoso que o mvnorm, mas nao depende da aproximacao "
             "pela normal multivariada."],
         leitura=[
             "Nem toda classe aceita o bootstrap de particao: glmmTMB, GEE "
             "e ordinal sao recusados com erro explicito.",
             "betareg aceita so com target = \u201clink\u201d; gam aceita.",
             "Nao confundir com SK_bootstrap_ci(): ali o bootstrap gera "
             "intervalos de estimativa, nao o p-valor do no."],
         funcoes=["SK(engine = \"bootstrap\")", "SK_bootstrap_ci()"],
         cuidado="O bootstrap de particao reamostra sob o nulo do no; o "
                  "de SK_bootstrap_ci() reamostra sob o modelo ajustado. "
                  "Sao usos diferentes.",
         vignettes=["v00-generalized-models",
                    "v08-validation-simulation"],
         ver_tambem=[7, 21]),
    dict(num=9, theme="C", title="Motor chisq e o criterio effect_size",
         subtitle="Quando a calibracao e aproximada \u2014 ou dispensada",
         diagram=dg.d_engine_compare,
         fundamento=[
             "O motor \u201cchisq\u201d usa aproximacao qui-quadrado da "
             "estatistica de split. O criterio \u201ceffect_size\u201d "
             "dispensa a calibracao por p-valor e divide pelo tamanho de "
             "efeito pratico (min.effect).",
             "Com criterion = \u201ceffect_size\u201d o motor nunca calibra: "
             "a decisao e so pelo efeito observado."],
         leitura=[
             "chisq e so para diagnostico: nao calibra a selecao de splits "
             "orientada pelos dados.",
             "effect_size responde \u201co efeito e grande o bastante?\u201d, "
             "nao \u201co efeito e significativo?\u201d.",
             "criterion = significance / both / effect_size; "
             "split.criterion = wald / between."],
         funcoes=["SK(engine = ...)", "SK_sensitivity()"],
         cuidado="Nao use engine = \u201cchisq\u201d para trabalho "
                  "confirmatorio.",
         vignettes=["v00-generalized-models",
                    "v08-validation-simulation"],
         ver_tambem=[7, 8]),
    dict(num=10, theme="D", title="Calibracao por no vs. controle de FWER",
         subtitle="Cada no a 5% nao significa 5% de erro na arvore",
         diagram=dg.d_node_vs_fwer,
         fundamento=[
             "O teste em cada no e calibrado no nivel nominal (padrao "
             "sig.level = 0,05 por no). Isso nao e o mesmo que controlar a "
             "taxa de erro familia (FWER) da arvore inteira.",
             "FWER e a probabilidade de ao menos um falso split em toda a "
             "particao. Com varios nos, ela excede o alfa por no."],
         leitura=[
             "\u201cCada no a 5%\u201d nao significa \u201c5% de chance de "
             "algum erro na arvore\u201d.",
             "A documentacao mantem a linguagem de \u201calocacao "
             "conservadora de alfa\u201d: o controle de FWER nao e afirmado "
             "em geral.",
             "Para avaliar o FWER real, use a simulacao (Fase C, "
             "infograficos 12 e 22)."],
         funcoes=["SK()", "SK_diagnostics()"],
         cuidado="Nao afirme controle de FWER apenas porque cada no foi "
                  "testado a 0,05.",
         vignettes=["v08-validation-simulation"],
         ver_tambem=[11, 12, 22]),
    dict(num=11, theme="D", title="Escopos de familia: onde o alfa e gasto",
         subtitle="Quanto maior a familia, mais conservadora a alocacao",
         diagram=dg.d_family_scope,
         fundamento=[
             "A familia pode ser o no, o estrato, a analise ou o todo "
             "(family.scope = node / stratum / analysis / global).",
             "Quanto maior a familia, mais o alfa e repartido (multiplicity "
             "= none / bonferroni / sidak) e menos splits acontecem."],
         leitura=[
             "Defina a familia antes de olhar os resultados.",
             "Comparar particoes com familias diferentes e comparar regras "
             "diferentes.",
             "alpha.method = inherit / spend controla como o alfa passa de "
             "no em no."],
         funcoes=["SK()", "SK_interaction()", "SK_sensitivity()"],
         cuidado=None,
         vignettes=["v08-validation-simulation",
                    "v02-interactions-publication-plots"],
         ver_tambem=[10, 17]),
    dict(num=12, theme="D", title="FWER do GEE com poucos clusters",
         subtitle="Com 12 clusters, o FWER fica bem acima do nominal",
         diagram=dg.d_bars_fwer_gee,
         fundamento=[
             "Com poucos clusters, a covariancia sanduiche e ruidosa e a "
             "calibracao MVN subestima a variabilidade real das EMMs: o "
             "FWER sob nulo completo fica entre 0,24 e 0,33 com 12 clusters, "
             "contra 0,05 nominal.",
             "O FWER cai com o numero de clusters \u2014 0,16 com 24 e 0,10 "
             "com 48 \u2014 mas continua acima de 0,05."],
         leitura=[
             "Nao afirmar controle de FWER para GEE com poucos clusters.",
             "Caminhos: mais clusters, metodos de pequenas amostras, ou "
             "bootstrap por clusters nulo-centrado (ainda nao validado).",
             "Os quatro estimadores de covariancia (robust, naive, j1s, "
             "fij) concordam: nao e artefato de um deles."],
         funcoes=["SK(geeglm, vcov.method = ...)", "SK_sensitivity()",
                  "SK_preflight()"],
         cuidado="O FWER = 1,0 do piloto (NREP=20) era artefato de "
                  "covariancia identicamente zero e NAO e apresentado aqui.",
         tipo="quantitativo", fonte=SRC_FASEC,
         vignettes=["v05-gee-correlated-data",
                    "v08-validation-simulation"],
         ver_tambem=[22, 5]),
    dict(num=13, theme="E", title="Estimando: o que exatamente esta sendo agrupado",
         subtitle="Mudar o alvo muda a pergunta \u2014 e pode mudar a particao",
         diagram=dg.d_target_grid,
         fundamento=[
             "O estimando e definido pelo alvo (target) e pelo componente "
             "(component): media, precisao, variancia, quantil, "
             "probabilidade, latente e outros, conforme a familia.",
             "Cada alvo e uma pergunta diferente sobre o mesmo ajuste. A "
             "particao de um alvo nao vale para outro."],
         leitura=[
             "Declare o alvo antes de interpretar as letras.",
             "betareg: agrupe por media, precisao ou variancia \u2014 o "
             "alvo quantil e recusado (ver infografico 06).",
             "GAMLSS: alem dos parametros, ha funcionais derivados (media, "
             "mediana, quantil, variancia, excedencia)."],
         funcoes=["SK(target = ...)", "SK(component = ...)"],
         cuidado="Nao compare particoes de alvos diferentes como se fossem "
                  "a mesma analise.",
         vignettes=["v01-estimands-scales-reference-grids"],
         ver_tambem=[14, 15]),
    dict(num=14, theme="E", title="Tres escalas: averaging, inference, display",
         subtitle="Mediar, testar e exibir podem viver em escalas diferentes",
         diagram=dg.d_scales_flow,
         fundamento=[
             "averaging.scale (model / response) define em que escala as "
             "EMMs sao mediadas; inference.scale, em que escala o teste e "
             "feito; display.scale (response / model / link), em que escala "
             "o grafico mostra.",
             "As tres decisoes sao independentes \u2014 e ficam registradas "
             "no objeto SK."],
         leitura=[
             "Exemplo tipico: modelo em logito, teste na escala do modelo, "
             "exibicao em probabilidade.",
             "A mesma particao em escalas diferentes pode mudar: sao "
             "estimandos diferentes.",
             "Confira a escala de exibicao antes de ler valores no grafico."],
         funcoes=["SK(averaging.scale = ...)",
                  "SK(inference.scale = ...)", "SK(display.scale = ...)"],
         cuidado=None,
         vignettes=["v01-estimands-scales-reference-grids"],
         ver_tambem=[4, 13]),
    dict(num=15, theme="E", title="Grade de referencia e ponderacao",
         subtitle="As EMMs vivem numa grade \u2014 e a grade faz parte do estimando",
         diagram=dg.d_refgrid,
         fundamento=[
             "As EMMs sao calculadas numa grade de referencia: valores das "
             "covariaveis (at), ponderacao dos niveis (weights) e "
             "condicionamento (by).",
             "A grade fica registrada no objeto SK, de modo que o estimando "
             "pode ser reproduzido depois."],
         leitura=[
             "Mudar at / weights / by muda as EMMs \u2014 e pode mudar os "
             "grupos.",
             "weights = \u201cequal\u201d (padrao) media os niveis com peso "
             "igual, ignorando o desbalanceamento.",
             "Documente a grade junto com as letras."],
         funcoes=["SK(by = ...)", "SK(weights = ...)", "SK(at = ...)",
                  "SK(emm.args = ...)"],
         cuidado="Duas analises com grades diferentes nao sao a mesma "
                  "analise, mesmo com o mesmo ajuste.",
         vignettes=["v01-estimands-scales-reference-grids"],
         ver_tambem=[4]),
    dict(num=16, theme="F", title="Interacoes: efeitos simples",
         subtitle="Quando o efeito de A depende de B, particione A dentro de B",
         diagram=dg.d_interaction,
         fundamento=[
             "Com interacao, a pergunta muda: em vez de medias marginais que "
             "misturam efeitos, particionam-se os niveis de um fator dentro "
             "de cada nivel do outro (efeitos simples).",
             "SK_interaction() organiza esses efeitos simples e a "
             "multiplicidade entre eles."],
         leitura=[
             "Leia o grafico de interacao antes das letras: linhas que se "
             "cruzam pedem efeitos simples.",
             "Cada painel tem sua propria particao e suas proprias letras.",
             "Efeitos simples tambem valem para alvos de probabilidade "
             "(ordinal) e outros estimandos."],
         funcoes=["SK_interaction()", "SK()"],
         cuidado="Medias marginais com interacao forte podem esconder "
                  "efeitos reais \u2014 ou inventar efeitos que nao existem "
                  "em nenhum nivel.",
         vignettes=["v02-interactions-publication-plots"],
         ver_tambem=[17, 2]),
    dict(num=17, theme="F", title="Estratos (by) e listas de particoes",
         subtitle="Um SK por estrato, cada um com suas letras",
         diagram=dg.d_strata,
         fundamento=[
             "by particiona dentro de cada estrato (um objeto SK.by); listas "
             "aplicam SK() a varios ajustes.",
             "Cada estrato tem sua propria particao, suas proprias letras e "
             "seu proprio controle de multiplicidade."],
         leitura=[
             "Um nivel pode mudar de grupo entre estratos \u2014 isso e "
             "informacao, nao erro.",
             "Letras de estratos diferentes nao se comparam entre si.",
             "SK_table() resume todos os estratos numa so tabela."],
         funcoes=["SK(by = ...)", "SK_interaction()", "SK_table()"],
         cuidado=None,
         vignettes=["v02-interactions-publication-plots"],
         ver_tambem=[16, 11]),
    dict(num=18, theme="G", title="Letras, bandas e colchetes",
         subtitle="Tres jeitos de mostrar os mesmos grupos",
         diagram=dg.d_display_modes,
         fundamento=[
             "group.display controla como os grupos aparecem no grafico: "
             "\u201cletters\u201d (letras sobre os pontos), \u201cbands\u201d "
             "(faixas coloridas por grupo) e \u201cbrackets\u201d (colchetes "
             "ligando niveis do mesmo grupo); \u201cnone\u201d nao mostra.",
             "Os colchetes funcionam por traco/painel em interacoes e "
             "facetas (antes caiam para letras com aviso)."],
         leitura=[
             "Letras: compacto e padrao; bandas: grupos visiveis a distancia; "
             "colchetes: explicito sobre quem esta junto.",
             "A paleta das bandas e a Okabe-Ito: o grupo mantem a cor entre "
             "paineis e exibicoes.",
             "Escolha a exibicao pelo meio: banda em slide, letra em tabela "
             "impressa."],
         funcoes=["SK_plot(group.display = ...)", "SK_save_plot()"],
         cuidado=None,
         vignettes=["v02-interactions-publication-plots"],
         ver_tambem=[19, 3]),
    dict(num=19, theme="G", title="Checklist de figura para publicacao",
         subtitle="O que conferir antes de enviar a figura",
         diagram=dg.d_checklist,
         fundamento=[
             "Figura publicavel nao e so figura bonita: letras legiveis no "
             "tamanho final, paleta segura para daltonismo, dpi adequado, "
             "alt text e tabela textual correspondente.",
             "O tema theme_sk_publication() fixa tamanhos e margens para "
             "300 dpi, 600 dpi e vetor (PDF/SVG)."],
         leitura=[
             "Confira a figura no tamanho final, nao ampliada na tela.",
             "Bandas abaixo dos dados e legenda com as letras do grupo.",
             "Mais de 8 niveis excedem a paleta Okabe-Ito: niveis extras "
             "usam matizes uniformes, com aviso."],
         funcoes=["SK_plot()", "SK_save_plot()", "theme_sk_publication()",
                  "SK_plot_alt_text()"],
         cuidado=None,
         vignettes=["v02-interactions-publication-plots"],
         ver_tambem=[20]),
    dict(num=20, theme="G", title="Alt text e exportacao",
         subtitle="A figura precisa ser legivel tambem em texto",
         diagram=dg.d_alttext_flow,
         fundamento=[
             "SK_plot_alt_text() gera a descricao textual da figura (grupos "
             "e letras) e SK_save_plot(alt.text = TRUE) a grava num arquivo "
             ".alt.txt junto com a figura.",
             "SK_table() e a versao textual da particao: a mesma informacao "
             "das letras, em tabela."],
         leitura=[
             "Alt text descreve os grupos, nao so o tipo de grafico.",
             "Guarde o .alt.txt com a figura: ele viaja junto na submissao.",
             "A tabela textual e o fallback acessivel quando a figura nao "
             "pode ser vista."],
         funcoes=["SK_plot_alt_text()", "SK_save_plot(alt.text = TRUE)",
                  "SK_table()"],
         cuidado=None,
         vignettes=["v02-interactions-publication-plots"],
         ver_tambem=[19]),
    dict(num=21, theme="H", title="Cobertura dos intervalos bootstrap",
         subtitle="SK_bootstrap_ci(): 0,931 (percentil) e 0,935 (normal) no nivel 0,95",
         diagram=dg.d_bars_coverage,
         fundamento=[
             "SK_bootstrap_ci() gera intervalos por reamostragem parametrica "
             "sob o modelo ajustado (distinto do motor bootstrap de "
             "particao, que reamostra sob o nulo do no).",
             "Na validacao com lm gaussiano, a cobertura global ficou em "
             "0,931 (percentil) e 0,935 (normal) no nivel 0,95 \u2014 cerca "
             "de 1,5 MCSE abaixo do nominal."],
         leitura=[
             "Leve subcobertura de primeira ordem do bootstrap percentil "
             "com n = 10 por grupo: esperada, nao um defeito.",
             "A rodada principal (NREP=100) deu 0,945 / 0,953; a "
             "confirmacao (NREP=400) colocou todos os niveis em [0,90; 0,98].",
             "BCa nao foi incluido na validacao de cobertura (custo do "
             "jackknife); e validado unitariamente."],
         funcoes=["SK_bootstrap_ci()"],
         cuidado="Cobertura validada so para lm gaussiano. BCa, glm e "
                  "glmerMod ficam para trabalho futuro.",
         tipo="quantitativo", fonte=SRC_BOOT,
         vignettes=["v00-generalized-models",
                    "v08-validation-simulation"],
         ver_tambem=[8]),
    dict(num=22, theme="H", title="Fase C: panorama do FWER por familia",
         subtitle="Beta, ordinal e GAM perto do nominal; GEE com poucos clusters, nao",
         diagram=dg.d_fwer_table,
         fundamento=[
             "A Fase C de desenvolvimento (NREP=100, B=499, motor mvnorm) "
             "mediu o FWER sob nulo completo por familia de modelo.",
             "Beta (media), ordinal e GAM comportam-se perto do nominal "
             "(FWER 0,02\u20130,10). GEE com poucos clusters e o caso "
             "anti-conservador (0,24\u20130,33 com 12 clusters)."],
         leitura=[
             "FWER perto de 0,05 com MCSE ~0,02\u20130,03 e compativel com o "
             "nominal.",
             "CLMM com 12 clusters (0,12) tambem fica acima do nominal.",
             "13 de 3800 replicas falharam (0,3%), todas em CLMM (Hessiano "
             "nao definido positivo)."],
         funcoes=["SK()", "SK_preflight()", "SK_sensitivity()"],
         cuidado="Rodada de desenvolvimento (NREP=100). A rodada "
                  "confirmatoria (NREP=1000) nao foi executada.",
         tipo="quantitativo", fonte=SRC_FASEC,
         vignettes=["v08-validation-simulation"],
         ver_tambem=[12, 23]),
    dict(num=23, theme="H", title="Potencia nao e o problema: recuperacao exata e",
         subtitle="Nesses alvos, o metodo nao inventa grupos \u2014 nao os detecta",
         diagram=dg.d_recovery_bars,
         fundamento=[
             "Sob alternativa estruturada, a recuperacao exata da particao "
             "verdadeira e baixa em alguns alvos: precisao beta (0,38), "
             "CLMM com 12 clusters (0,06), ordinal n40 (0,18), GEE binomial "
             "com 40 clusters (0,24).",
             "Mas o poder (qualquer split verdadeiro) nesses cenarios e de "
             "0,98\u20131,00 e os falsos splits sao baixos: o procedimento "
             "subsegmenta, nao inventa grupos."],
         leitura=[
             "E limitacao de potencia, nao de calibracao: nao documente como "
             "falha de controle de erro.",
             "Com amostras maiores, a recuperacao sobe (beta media: "
             "0,93\u20130,98; GAM: 0,95\u20130,96).",
             "Falso split parcial na precisao beta: 0,38 \u2014 o alvo "
             "precisao separa niveis verdadeiramente iguais."],
         funcoes=["SK()", "SK_diagnostics()"],
         cuidado="Nao confunda \u201cnao recuperou a particao exata\u201d "
                  "com \u201cparticao errada\u201d: subsegmentacao e "
                  "conservadorismo parcial, nao falso positivo.",
         tipo="quantitativo", fonte=SRC_FASEC,
         vignettes=["v08-validation-simulation"],
         ver_tambem=[22]),
    dict(num=24, theme="H", title="Preflight e diagnosticos: antes de confiar",
         subtitle="Verificar o ajuste, o estimando e a covariancia \u2014 depois comparar motores",
         diagram=dg.d_preflight_flow,
         fundamento=[
             "SK_preflight() verifica ajuste, estimando e covariancia antes "
             "da particao; SK_diagnostics() registra o que foi feito; "
             "SK_sensitivity() compara motores (mvnorm vs. bootstrap) e "
             "lista os nos onde a decisao muda (divergent.nodes).",
             "E o fluxo de verificacao antes de confiar numa particao."],
         leitura=[
             "Rode o preflight antes do SK(): ele recusa cedo o que nao "
             "pode ser particionado.",
             "Se mvnorm e bootstrap discordarem num no, leia o no \u2014 "
             "nao escolha o resultado mais conveniente.",
             "Guarde o diagnostico junto com a particao."],
         funcoes=["SK_preflight()", "SK_diagnostics()",
                  "SK_sensitivity()"],
         cuidado="Status \u201creview\u201d no preflight (p. ex. glmerMod) "
                  "e um aviso esperado, nao um erro.",
         vignettes=["v00-generalized-models",
                    "v08-validation-simulation"],
         ver_tambem=[7, 8, 10]),
]


def slug(title):
    keep = []
    for ch in title.lower():
        if ch.isalnum():
            keep.append(ch)
        elif ch in " -":
            keep.append("-" if ch == " " else "")
    s = "".join(keep)
    while "--" in s:
        s = s.replace("--", "-")
    return s.strip("-") or "infografico"


def render(info):
    d = Doc()
    theme_name, theme_color, theme_fg, theme_text = THEMES[info["theme"]]
    tipo = info.get("tipo", "conceitual")
    # faixa superior
    d.rect(0, 0, W, 10, fill=theme_color)
    y = 52
    # chip numero + tema
    d.rect(MARGIN, y - 26, 250, 40, fill=theme_color, r=8)
    d.text(MARGIN + 125, y + 2, f"INFOGRAFICO {info['num']:02d} / 24", size=20,
           weight="bold", fill=theme_fg, anchor="middle")
    d.text(W - MARGIN, y + 2, theme_name, size=20, weight="bold",
           fill=theme_text, anchor="end")
    y += 30
    # titulo
    title_lines = []
    from svgkit import wrap
    for ln in wrap(info["title"], 36, CW):
        title_lines.append(ln)
    for ln in title_lines[:2]:
        d.text(MARGIN, y + 40, ln, size=36, weight="bold")
        y += 46
    y += 6
    d.text(MARGIN, y + 24, info["subtitle"], size=21, fill=MUTED,
           style="italic")
    y += 24 + 18
    d.line(MARGIN, y, W - MARGIN, y, stroke=theme_color, sw=3)
    y += 30
    # fundamento
    y += d.section(MARGIN, y, "FUNDAMENTO", theme_text)
    for p in info["fundamento"]:
        y += d.para(MARGIN, y, p, size=20, max_w=CW)
        y += 10
    y += 14
    # diagrama
    dh = info["diagram"](d, MARGIN, y, CW)
    y += dh + 22
    # como ler
    y += d.section(MARGIN, y, "COMO LER", theme_text)
    y += d.bullets(MARGIN, y, info["leitura"], size=20,
                   bullet_color=theme_color)
    y += 16
    # funcoes
    y += d.section(MARGIN, y, "FUNCOES RELACIONADAS", theme_text)
    xx = MARGIN
    for fn in info["funcoes"]:
        tw = 24 + len(fn) * 11.5
        if xx + tw > W - MARGIN:
            xx = MARGIN
            y += 52
        d.rect(xx, y - 26, tw, 40, fill="#EAF3FA", stroke=theme_color, sw=1.5,
               r=8)
        d.text(xx + tw / 2, y + 2, fn, size=19, weight="bold", fill=INK,
               anchor="middle")
        xx += tw + 14
    y += 34
    # ver tambem (referencias cruzadas entre infograficos)
    if info.get("ver_tambem"):
        refs = ", ".join(f"{n:02d}" for n in info["ver_tambem"])
        d.text(MARGIN, y + 8, f"Ver tambem: infografico(s) {refs}.", size=18,
               fill=MUTED, style="italic")
        y += 34
    # cuidado
    if info.get("cuidado"):
        d.rect(MARGIN, y, CW, 92, fill="#FFF2CC", stroke=OI["orange"], sw=1.5,
               r=8)
        d.text(MARGIN + 24, y + 34, "CUIDADO", size=19, weight="bold",
               fill=OI["vermillion"])
        y2 = y + 34
        # texto do cuidado ao lado do rotulo
        lines = wrap(info["cuidado"], 19, CW - 220)
        for i, ln in enumerate(lines):
            d.text(MARGIN + 170, y2 + i * 26, ln, size=19)
        y += 92 + 18
    # rodape fixo no fim da pagina
    fy = H - 132
    d.line(MARGIN, fy, W - MARGIN, fy, stroke=RULE, sw=1.5)
    fy += 34
    if tipo == "quantitativo":
        d.rect(MARGIN, fy - 24, 210, 38, fill=OI["orange"], r=8)
        d.text(MARGIN + 105, fy + 3, "QUANTITATIVO", size=19, weight="bold",
               fill="#000000", anchor="middle")
        d.text(MARGIN + 226, fy + 3, "Numeros de resultados registrados; "
               "ver fonte abaixo.", size=18, fill=MUTED)
    else:
        d.rect(MARGIN, fy - 24, 210, 38, fill="#E8E8E8", r=8)
        d.text(MARGIN + 105, fy + 3, "ESQUEMATICO", size=19, weight="bold",
               fill=INK, anchor="middle")
        d.text(MARGIN + 226, fy + 3, "Diagrama conceitual; sem numeros de "
               "resultados.", size=18, fill=MUTED)
    fy += 34
    if info.get("fonte"):
        fy += d.para(MARGIN, fy, "Fonte: " + info["fonte"], size=16,
                     max_w=CW, leading=22, fill=MUTED)
    fy += 6
    vig = ", ".join(info["vignettes"])
    d.text(MARGIN, fy, f"ScottKnottX 0.3.0  \u00b7  inst/infographics  "
           f"\u00b7  Vinheta(s): {vig}", size=16, fill=MUTED)
    if y > H - 150:
        print(f"AVISO: infografico {info['num']:02d} estourou o layout "
              f"(conteudo ate y={y})", file=sys.stderr)
    return d.svg(), slug(info["title"])


def main():
    os.makedirs(SVG_DIR, exist_ok=True)
    names = []
    for info in INFOS:
        svg, sl = render(info)
        fname = f"INFOGRAFICO-{info['num']:02d}-{sl}.svg"
        with open(os.path.join(SVG_DIR, fname), "w", encoding="utf-8") as f:
            f.write(svg)
        names.append(fname)
        print(f"{info['num']:02d} {fname}")
    # catalogo CSV
    with open(os.path.join(BASE, "catalogo-infograficos.csv"), "w",
              newline="", encoding="utf-8") as f:
        wr = csv.writer(f)
        wr.writerow(["numero", "tema", "titulo", "tipo",
                     "fonte_do_numero", "funcoes_relacionadas",
                     "vinhetas_vinculadas", "arquivo_svg"])
        for info, fname in zip(INFOS, names):
            theme_name = THEMES[info["theme"]][0]
            wr.writerow([
                info["num"], theme_name, info["title"],
                info.get("tipo", "conceitual"),
                info.get("fonte", ""),
                "; ".join(info["funcoes"]),
                "; ".join(info["vignetas"] if "vignetas" in info
                          else info["vignettes"]),
                f"svg/{fname}",
            ])
    # indice HTML
    rows = []
    for info, fname in zip(INFOS, names):
        theme_name, tc, _, _ = THEMES[info["theme"]]
        tipo = info.get("tipo", "conceitual")
        badge = ("QUANTITATIVO" if tipo == "quantitativo"
                 else "ESQUEMATICO")
        rows.append(
            f'<div class="card"><a href="svg/{fname}">'
            f'<img src="svg/{fname}" alt="Infografico {info["num"]:02d}: '
            f'{info["title"]}"></a>'
            f'<div class="body"><span class="chip" style="background:{tc}">'
            f'{info["num"]:02d}</span> '
            f'<span class="theme">{theme_name}</span> '
            f'<span class="badge">{badge}</span>'
            f'<h2><a href="svg/{fname}">{info["title"]}</a></h2>'
            f'<p>{info["subtitle"]}</p>'
            f'<p class="meta">Funcoes: {", ".join(info["funcoes"])}<br>'
            f'Vinheta(s): {", ".join(info["vignettes"])}</p>'
            + (f'<p class="src">Fonte: {info["fonte"]}</p>'
               if info.get("fonte") else "") +
            '</div></div>')
    html_doc = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>Infograficos \u2014 ScottKnottX 0.3.0</title>
<style>
body {{ font-family: DejaVu Sans, sans-serif; margin: 0 auto; max-width: 1100px;
  padding: 24px; color: #1a1a1a; }}
h1 {{ font-size: 28px; }} p.lead {{ color: #555; }}
.card {{ display: flex; gap: 20px; border: 1px solid #ccc; border-radius: 10px;
  padding: 16px; margin: 18px 0; }}
.card img {{ width: 220px; border: 1px solid #ddd; border-radius: 6px; }}
.chip {{ color: #fff; font-weight: bold; padding: 2px 8px; border-radius: 6px; }}
.theme {{ font-weight: bold; }} .badge {{ background: #eee; padding: 2px 8px;
  border-radius: 6px; font-size: 13px; }}
h2 {{ font-size: 20px; margin: 8px 0 4px; }} h2 a {{ color: #0072B2; }}
.meta {{ font-size: 14px; color: #555; }} .src {{ font-size: 13px; color: #555; }}
</style>
</head>
<body>
<h1>Infograficos \u2014 ScottKnottX 0.3.0</h1>
<p class="lead">24 infograficos SVG editaveis (subfase 6B, Fase 6). Diagramas
conceituais estao marcados como ESQUEMATICO; os 4 quantitativos usam somente
numeros ja registrados (Fase 3 / Fase C de desenvolvimento, NREP=100) e citam
a fonte no proprio infografico e no catalogo
(<a href="catalogo-infograficos.csv">catalogo-infograficos.csv</a>). Atlas em
PDF: <a href="atlas-infograficos.pdf">atlas-infograficos.pdf</a> (24 paginas
A4, uma por infografico).</p>
{''.join(rows)}
<p class="meta">Gerado por scripts/generate_infographics.py \u00b7
ScottKnottX 0.3.0 \u00b7 2026-12-08</p>
</body>
</html>
"""
    with open(os.path.join(BASE, "indice.html"), "w", encoding="utf-8") as f:
        f.write(html_doc)
    print("catalogo + indice OK")
    return names


if __name__ == "__main__":
    main()
