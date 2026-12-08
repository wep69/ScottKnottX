#!/usr/bin/env python3
"""Diagramas esquematicos dos infograficos (todos marcados como esquematicos,
salvo os graficos quantitativos, cujos numeros vem da Fase C / Fase 3)."""
from svgkit import Doc, OI, INK, MUTED, LIGHT_BG, RULE, CW

PAD = 26


def frame(d, x, y, w, h, title=None):
    d.rect(x, y, w, h, fill="#FFFFFF", stroke=RULE, sw=1.5, r=10)
    if title:
        d.text(x + PAD, y + 34, title, size=19, weight="bold", fill=MUTED)
        return y + 52
    return y + 18


def node_box(d, cx, cy, w, label, fill, sub=None):
    d.rect(cx - w / 2, cy - 26, w, 52, fill=fill, stroke=INK, sw=1.5, r=8)
    d.text(cx, cy + 1, label, size=21, weight="bold", anchor="middle")
    if sub:
        d.text(cx, cy + 46, sub, size=17, fill=MUTED, anchor="middle")


def d_tree_partition(d, x, y, w):
    h = 440
    top = frame(d, x, y, w, h, "Particao recursiva (esquematico)")
    cy = top + 30
    node_box(d, x + w / 2, cy, 300, "A  B  C  D", "#EAF3FA", "no raiz: todos os niveis")
    y1 = cy + 26
    y2 = top + 170
    d.arrow(x + w / 2 - 130, y1, x + w / 2 - 220, y2 - 26)
    d.arrow(x + w / 2 + 130, y1, x + w / 2 + 220, y2 - 26)
    node_box(d, x + w / 2 - 220, y2, 190, "A  B", "#D9EAD3", "nao divide")
    node_box(d, x + w / 2 + 220, y2, 190, "C  D", "#FCE8D5", "divide")
    y3 = top + 290
    d.arrow(x + w / 2 + 220 - 60, y2 + 26, x + w / 2 + 120, y3 - 26)
    d.arrow(x + w / 2 + 220 + 60, y2 + 26, x + w / 2 + 320, y3 - 26)
    node_box(d, x + w / 2 + 120, y3, 120, "C", "#FCE8D5")
    node_box(d, x + w / 2 + 320, y3, 120, "D", "#FCE8D5")
    d.text(x + w / 2 - 220, y3 + 74, "grupo a", size=20, weight="bold",
           fill=OI["bluish_green"], anchor="middle")
    d.text(x + w / 2 + 120, y3 + 74, "grupo b", size=20, weight="bold",
           fill=OI["orange"], anchor="middle")
    d.text(x + w / 2 + 320, y3 + 74, "grupo c", size=20, weight="bold",
           fill=OI["vermillion"], anchor="middle")
    return h


def d_split_stat(d, x, y, w):
    h = 440
    top = frame(d, x, y, w, h, "Estatistica de split no no (esquematico)")
    ax_y = top + 230
    ax0, ax1 = x + 90, x + w - 90
    d.line(ax0, ax_y, ax1, ax_y, stroke=INK, sw=2)
    for px, col in [(140, OI["blue"]), (165, OI["blue"]), (190, OI["blue"]),
                    (225, OI["blue"]), (250, OI["blue"])]:
        d.circle(ax0 + px * (ax1 - ax0) / 700, ax_y - 14, 9, col)
    for px, col in [(430, OI["orange"]), (460, OI["orange"]),
                    (490, OI["orange"]), (520, OI["orange"]),
                    (545, OI["orange"])]:
        d.circle(ax0 + px * (ax1 - ax0) / 700, ax_y - 14, 9, col)
    m1 = ax0 + 205 * (ax1 - ax0) / 700
    m2 = ax0 + 490 * (ax1 - ax0) / 700
    d.line(m1, ax_y - 46, m1, ax_y + 26, stroke=OI["blue"], sw=2.5)
    d.line(m2, ax_y - 46, m2, ax_y + 26, stroke=OI["orange"], sw=2.5)
    d.text(m1, ax_y + 52, "media 1", size=18, fill=OI["blue"], anchor="middle")
    d.text(m2, ax_y + 52, "media 2", size=18, fill=OI["orange"],
           anchor="middle")
    # seta dupla entre medias
    yy = top + 70
    d.line(m1, yy, m2, yy, stroke=INK, sw=2)
    d.line(m1, yy, m1 + 14, yy - 7, stroke=INK, sw=2)
    d.line(m1, yy, m1 + 14, yy + 7, stroke=INK, sw=2)
    d.line(m2, yy, m2 - 14, yy - 7, stroke=INK, sw=2)
    d.line(m2, yy, m2 - 14, yy + 7, stroke=INK, sw=2)
    d.text((m1 + m2) / 2, yy - 14, "separacao ENTRE grupos", size=19,
           weight="bold", anchor="middle")
    d.text(x + w / 2, top + 350, "dispersao DENTRO de cada grupo: pontos "
           "espalhados em torno da propria media", size=19, anchor="middle")
    return h


def d_letters_bars(d, x, y, w):
    h = 470
    top = frame(d, x, y, w, h, "Medias e letras de grupo (esquematico)")
    base = top + 330
    bw, gap = 130, 90
    x0 = x + (w - (4 * bw + 3 * gap)) / 2
    vals = [("A", 140, "a", OI["blue"]), ("B", 155, "a", OI["blue"]),
            ("C", 220, "b", OI["orange"]), ("D", 250, "c", OI["vermillion"])]
    d.line(x0 - 30, base, x0 + 4 * bw + 3 * gap + 30, base, stroke=INK, sw=2)
    for i, (lab, hv, letter, col) in enumerate(vals):
        bx = x0 + i * (bw + gap)
        d.rect(bx, base - hv, bw, hv, fill=col, r=4)
        d.text(bx + bw / 2, base - hv - 40, letter, size=34, weight="bold",
               fill=col, anchor="middle")
        d.text(bx + bw / 2, base + 32, lab, size=21, weight="bold",
               anchor="middle")
    d.text(x + w / 2, top + 402, "mesma letra = mesmo grupo; letras seguem "
           "a ordem das medias", size=19, anchor="middle")
    return h


def d_emm_flow(d, x, y, w):
    h = 500
    top = frame(d, x, y, w, h, "Do ajuste as EMMs (esquematico)")
    bw, bh = 300, 96
    yy = top + 60
    boxes = [("Modelo ajustado", "lm / glm / glmm ..."),
             ("Grade de referencia", "at, weights, by"),
             ("EMMs", "media marginal estimada")]
    bx = x + PAD
    for i, (t, s) in enumerate(boxes):
        d.rect(bx, yy, bw, bh, fill="#EAF3FA", stroke=OI["blue"], sw=1.5, r=8)
        d.text(bx + bw / 2, yy + 42, t, size=21, weight="bold",
               anchor="middle")
        d.text(bx + bw / 2, yy + 72, s, size=18, fill=MUTED, anchor="middle")
        if i < 2:
            d.arrow(bx + bw + 6, yy + bh / 2, bx + bw + 66, yy + bh / 2,
                    stroke=INK, sw=2)
        bx += bw + 72
    # tabela de EMMs
    ty = yy + bh + 46
    d.text(x + PAD, ty, "Exemplo de grade (esquematico):", size=19,
           weight="bold")
    rows = [("nivel", "EMM", "EP"),
            ("A", "2,0", "0,32"), ("B", "2,1", "0,32"), ("C", "5,0", "0,32"),
            ("D", "8,0", "0,32")]
    ry = ty + 34
    colx = [x + PAD, x + 320, x + 560, x + 800]
    for j, c in enumerate(rows[0]):
        d.text(colx[j], ry, c, size=19, weight="bold", fill=MUTED)
    d.line(x + PAD, ry + 10, x + w - PAD, ry + 10, stroke=RULE, sw=1.5)
    for i, r in enumerate(rows[1:]):
        for j, c in enumerate(r):
            d.text(colx[j], ry + 36 + i * 32, c, size=20)
    d.text(x + PAD, ry + 36 + 4 * 32 + 20,
           "A particao usa EMMs + covariancia V, nao as medias brutas.",
           size=19, style="italic")
    return h


def d_cov_matrix(d, x, y, w):
    h = 460
    top = frame(d, x, y, w, h, "Matriz de covariancia V das EMMs (esquematico)")
    cs = 92
    gx = x + 130
    gy = top + 30
    labels = ["A", "B", "C"]
    for i, lab in enumerate(labels):
        d.text(gx + i * cs + cs / 2, gy + 26, lab, size=20, weight="bold",
               anchor="middle")
        d.text(gx - 24, gy + i * cs + cs / 2 + 40, lab, size=20,
               weight="bold", anchor="middle")
    for i in range(3):
        for j in range(3):
            cx, cy = gx + j * cs, gy + 34 + i * cs
            fill = "#D9EAD3" if i == j else "#FCE8D5"
            d.rect(cx, cy, cs - 6, cs - 6, fill=fill, stroke=INK, sw=1)
            d.text(cx + (cs - 6) / 2, cy + (cs - 6) / 2 + 8,
                   f"V{i+1}{j+1}", size=21, weight="bold", anchor="middle")
    lx = gx + 3 * cs + 60
    d.rect(lx, gy + 40, 26, 26, fill="#D9EAD3", stroke=INK, sw=1)
    d.text(lx + 40, gy + 62, "diagonal: Var(EMM)", size=20)
    d.rect(lx, gy + 90, 26, 26, fill="#FCE8D5", stroke=INK, sw=1)
    d.text(lx + 40, gy + 112, "fora da diagonal:", size=20)
    d.text(lx + 40, gy + 140, "Cov(EMM_i, EMM_j)", size=20)
    d.text(lx, gy + 200, "EP = raiz da diagonal.", size=20, style="italic")
    d.text(x + PAD, top + 390,
           "Ignorar as covariancias e tratar EMMs correlacionadas como "
           "independentes.", size=19)
    return h


def d_vcov_guard(d, x, y, w):
    h = 430
    top = frame(d, x, y, w, h, "Guarda de covariancia degenerada (esquematico)")
    # losango de decisao
    cx, cy = x + w / 2, top + 90
    pts = f"{cx},{cy-62} {cx+170},{cy} {cx},{cy+62} {cx-170},{cy}"
    d.add(f'<polygon points="{pts}" fill="#FFF2CC" stroke="{INK}" '
          f'stroke-width="1.5"/>')
    d.text(cx, cy - 8, "V finita e", size=20, weight="bold", anchor="middle")
    d.text(cx, cy + 20, "nao nula?", size=20, weight="bold", anchor="middle")
    d.text(cx - 210, cy + 6, "sim", size=20, weight="bold",
           fill=OI["bluish_green"])
    d.text(cx + 185, cy + 6, "nao", size=20, weight="bold",
           fill=OI["vermillion"])
    # sim -> esquerda
    bx1 = x + PAD
    d.rect(bx1, top + 190, 400, 84, fill="#D9EAD3", stroke=INK, sw=1.5, r=8)
    d.text(bx1 + 200, top + 226, "Particiona", size=21, weight="bold",
           anchor="middle")
    d.text(bx1 + 200, top + 254, "normalmente", size=19, anchor="middle")
    d.arrow(cx - 170, cy, bx1 + 200, top + 190, stroke=INK, sw=2)
    # nao -> direita
    bx2 = x + w - PAD - 400
    d.rect(bx2, top + 190, 400, 84, fill="#F8D7DA", stroke=OI["vermillion"],
           sw=1.5, r=8)
    d.text(bx2 + 200, top + 226, "SK() para com erro", size=21,
           weight="bold", anchor="middle")
    d.text(bx2 + 200, top + 254, "motivo + motor alternativo", size=19,
           anchor="middle")
    d.arrow(cx + 170, cy, bx2 + 200, top + 190, stroke=INK, sw=2)
    d.text(x + w / 2, top + 330, "Caso documentado: SK.betareg(target = "
           "\u201cquantile\u201d) e recusado \u2014 o emmeans devolve",
           size=19, anchor="middle")
    d.text(x + w / 2, top + 362, "SE = NA para todos os niveis.",
           size=19, anchor="middle")
    return h


def d_mvnorm_flow(d, x, y, w):
    h = 400
    top = frame(d, x, y, w, h, "Motor mvnorm (esquematico)")
    bw, bh = 232, 110
    yy = top + 70
    steps = [("V das EMMs", "covariancia"),
             ("Normal multiv.", "N(0, V) sob o nulo"),
             ("Simulacao", "estatisticas de split"),
             ("Valor critico", "quantil da nula")]
    bx = x + PAD
    for i, (t, s) in enumerate(steps):
        d.rect(bx, yy, bw, bh, fill="#EAF3FA", stroke=OI["blue"], sw=1.5, r=8)
        d.text(bx + bw / 2, yy + 46, t, size=20, weight="bold",
               anchor="middle")
        d.text(bx + bw / 2, yy + 78, s, size=17, fill=MUTED, anchor="middle")
        if i < 3:
            d.arrow(bx + bw + 4, yy + bh / 2, bx + bw + 40, yy + bh / 2,
                    stroke=INK, sw=2)
        bx += bw + 40
    d.text(x + w / 2, top + 250, "Motor padrao: rapido e referencia para "
           "comparar os demais motores.", size=20, anchor="middle")
    d.text(x + w / 2, top + 292, "A calibracao depende de V inteira \u2014 "
           "ver infografico 05.", size=19, style="italic", anchor="middle")
    return h


def d_bootstrap_flow(d, x, y, w):
    h = 420
    top = frame(d, x, y, w, h, "Motor bootstrap: nulo parametrico por no (esquematico)")
    bw, bh = 320, 100
    yy = top + 60
    row1 = [("1  Ajuste restrito", "medias do no igualadas"),
            ("2  simulate()", "novas respostas sob o nulo"),
            ("3  update() + EMMs", "reajuste por replica")]
    bx = x + PAD
    for i, (t, s) in enumerate(row1):
        d.rect(bx, yy, bw, bh, fill="#EAF3FA", stroke=OI["bluish_green"],
               sw=1.5, r=8)
        d.text(bx + bw / 2, yy + 42, t, size=20, weight="bold",
               anchor="middle")
        d.text(bx + bw / 2, yy + 72, s, size=18, fill=MUTED, anchor="middle")
        if i < 2:
            d.arrow(bx + bw + 4, yy + bh / 2, bx + bw + 40, yy + bh / 2,
                    stroke=INK, sw=2)
        bx += bw + 44
    yy2 = yy + bh + 70
    d.arrow(x + w / 2, yy + bh, x + w / 2, yy2, stroke=INK, sw=2)
    d.rect(x + PAD, yy2, w - 2 * PAD, 96, fill="#FFF2CC", stroke=OI["orange"],
           sw=1.5, r=8)
    d.text(x + w / 2, yy2 + 42, "Distribuicao nula da estatistica de split  "
           "\u2192  p-valor do no", size=21, weight="bold", anchor="middle")
    d.text(x + w / 2, yy2 + 74, "B replicas (padrao B = 999 em "
           "SK_bootstrap_ci(); o motor usa B proprio)", size=18,
           fill=MUTED, anchor="middle")
    return h


def d_engine_compare(d, x, y, w):
    h = 370
    top = frame(d, x, y, w, h, "Tres motores, tres calibracoes (esquematico)")
    cw3 = (w - 2 * PAD - 2 * 24) / 3
    cols = [
        ("mvnorm", OI["blue"], ["Normal multivariada", "com V das EMMs",
                                "Padrao; rapido"]),
        ("bootstrap", OI["bluish_green"],
         ["Reamostragem sob o", "nulo restrito do no",
          "Custo maior; sem", "aproximacao MVN"]),
        ("chisq", OI["vermillion"],
         ["Aproximacao", "qui-quadrado",
          "SO para diagnostico"]),
    ]
    xx = x + PAD
    for name, col, lines in cols:
        d.rect(xx, top + 20, cw3, 210, fill="#FFFFFF", stroke=col, sw=2, r=8)
        d.rect(xx, top + 20, cw3, 52, fill=col, r=8)
        d.text(xx + cw3 / 2, top + 56, name, size=22, weight="bold",
               fill="#FFFFFF", anchor="middle")
        ly = top + 110
        for ln in lines:
            d.text(xx + cw3 / 2, ly, ln, size=19, anchor="middle")
            ly += 32
        xx += cw3 + 24
    d.text(x + w / 2, top + 280, "engine = \u201cchisq\u201d nao calibra a "
           "selecao de splits orientada pelos dados:", size=19,
           weight="bold", anchor="middle")
    d.text(x + w / 2, top + 312, "nao usar para trabalho confirmatorio.",
           size=19, weight="bold", anchor="middle")
    return h


def d_node_vs_fwer(d, x, y, w):
    h = 440
    top = frame(d, x, y, w, h, "Um no calibrado nao e a arvore controlada (esquematico)")
    # arvore pequena com alfa por no
    cy = top + 60
    node_box(d, x + w / 2, cy, 260, "no raiz", "#EAF3FA", "alfa = 0,05")
    y2 = top + 200
    d.arrow(x + w / 2 - 100, cy + 26, x + w / 2 - 200, y2 - 26)
    d.arrow(x + w / 2 + 100, cy + 26, x + w / 2 + 200, y2 - 26)
    node_box(d, x + w / 2 - 200, y2, 220, "no filho", "#EAF3FA",
             "alfa = 0,05")
    node_box(d, x + w / 2 + 200, y2, 220, "no filho", "#EAF3FA",
             "alfa = 0,05")
    d.rect(x + PAD, top + 290, w - 2 * PAD, 64, fill="#FFF2CC",
           stroke=OI["orange"], sw=1.5, r=8)
    d.text(x + w / 2, top + 332, "FWER da arvore = P(ao menos um falso "
           "split)  >  0,05", size=21, weight="bold", anchor="middle")
    return h


def d_family_scope(d, x, y, w):
    h = 470
    top = frame(d, x, y, w, h, "Escopos de familia, do menor ao maior (esquematico)")
    # caixas aninhadas
    boxes = [
        ("global", "toda a analise", "#F8D7DA", 880),
        ("analysis", "conjunto de particoes", "#FCE8D5", 740),
        ("stratum", "um estrato (by)", "#FFF2CC", 590),
        ("node", "um no da arvore", "#D9EAD3", 430),
    ]
    yy = top + 16
    for name, desc, fill, bw in boxes:
        bx = x + (w - bw) / 2
        d.rect(bx, yy, bw, 78, fill=fill, stroke=INK, sw=1.5, r=8)
        d.text(bx + 24, yy + 34, name, size=21, weight="bold")
        d.text(bx + 24, yy + 62, desc, size=18, fill=MUTED)
        yy += 78 + 10
    d.text(x + w / 2, top + 402, "family.scope = node / stratum / "
           "analysis / global", size=19, anchor="middle")
    return h


# ---------------- graficos quantitativos ----------------
# Todos os numeros abaixo foram copiados de
# working/phaseC-dev-100/phaseC_summary.csv (Fase C, NREP=100, B=499,
# motor mvnorm) ou do relatorio da Fase 3 (cobertura bootstrap, NREP=400).
# Ver catalogo CSV / relatorio FASE6B para as fontes exatas.

def _hbar_chart(d, x, y, w, h, title, rows, xmax, nominal=None,
                nominal_label="nominal 0,05", fmt="{:.2f}", note=None):
    """rows: lista de (rotulo, valor, cor) ou (rotulo, (lo,hi), cor) p/ faixa.
    O rotulo do valor nominal vai para a nota de rodape (evita colisao com
    a nota e com a borda); rotulos de faixa vao logo apos a barra, ou a
    esquerda dela quando a barra termina perto da borda direita."""
    top = frame(d, x, y, w, h, title)
    plot_x0 = x + 330
    plot_x1 = x + w - 110
    plot_w = plot_x1 - plot_x0
    n = len(rows)
    band = (h - 150) / n
    for i, (lab, val, col) in enumerate(rows):
        cy = top + 56 + i * band + band / 2
        d.text(x + PAD, cy + 7, lab, size=19, anchor="start")
        if isinstance(val, tuple):
            lo, hi = val
            bx0 = plot_x0 + lo / xmax * plot_w
            bx1 = plot_x0 + hi / xmax * plot_w
            d.rect(bx0, cy - 13, max(bx1 - bx0, 4), 26, fill=col, r=4)
            lab_txt = f"{fmt.format(lo)}\u2013{fmt.format(hi)}"
            if bx1 + 130 > plot_x1 + 96:
                d.text(bx0 - 12, cy + 7, lab_txt, size=19, weight="bold",
                       anchor="end")
            else:
                d.text(bx1 + 12, cy + 7, lab_txt, size=19, weight="bold")
        else:
            bw = val / xmax * plot_w
            d.rect(plot_x0, cy - 13, max(bw, 4), 26, fill=col, r=4)
            d.text(plot_x0 + bw + 12, cy + 7, fmt.format(val), size=19,
                   weight="bold")
    if nominal is not None:
        nx = plot_x0 + nominal / xmax * plot_w
        d.line(nx, top + 48, nx, top + 48 + n * band, stroke=OI["vermillion"],
               sw=2.5, dash="7 5")
        if note:
            note = note + " Linha tracejada: " + nominal_label + "."
    if note:
        d.text(x + w / 2, y + h - 18, note, size=18, style="italic",
               anchor="middle")
    return h


def d_bars_fwer_gee(d, x, y, w):
    rows = [
        ("12 clusters \u2014 robust", 0.27, OI["vermillion"]),
        ("12 clusters \u2014 naive", 0.24, OI["vermillion"]),
        ("12 clusters \u2014 j1s", 0.33, OI["vermillion"]),
        ("12 clusters \u2014 fij", 0.33, OI["vermillion"]),
        ("24 clusters \u2014 AR(1)", 0.16, OI["orange"]),
        ("48 clusters \u2014 indep.", 0.10, OI["orange"]),
    ]
    return _hbar_chart(
        d, x, y, w, 500,
        "FWER sob nulo completo \u2014 GEE (cenarios da Fase C)",
        rows, xmax=0.40, nominal=0.05,
        note="MCSE 0,043\u20130,047 (12 clusters); 0,037 (24); 0,030 (48).")


def d_bars_coverage(d, x, y, w):
    h = 500
    top = frame(d, x, y, w, h,
                "Cobertura dos ICs bootstrap \u2014 lm gaussiano, nivel 0,95")
    base = top + 320
    top_y = top + 40
    # escala 0,85 -> 1,00
    def sy(v):
        return base - (v - 0.85) / 0.15 * (base - top_y)
    for v in (0.85, 0.90, 0.95, 1.00):
        d.line(x + 150, sy(v), x + w - 120, sy(v), stroke=RULE, sw=1)
        d.text(x + 90, sy(v) + 6, f"{v:.2f}".replace(".", ","), size=18,
               fill=MUTED, anchor="middle")
    d.line(x + 150, sy(0.95), x + w - 120, sy(0.95), stroke=OI["vermillion"],
           sw=2.5, dash="8 5")
    d.text(x + w - 130, sy(0.95) - 12, "nominal 0,95", size=18,
           fill=OI["vermillion"], weight="bold", anchor="end")
    bars = [("percentil", 0.931, 0.013, OI["blue"]),
            ("normal", 0.935, 0.012, OI["sky_blue"])]
    bw = 180
    x0 = x + 330
    for i, (lab, val, mcse, col) in enumerate(bars):
        bx = x0 + i * 330
        d.rect(bx, sy(val), bw, base - sy(val), fill=col, r=4)
        d.line(bx + bw / 2, sy(val + mcse), bx + bw / 2, sy(val - mcse),
               stroke=INK, sw=2)
        d.line(bx + bw / 2 - 22, sy(val + mcse), bx + bw / 2 + 22,
               sy(val + mcse), stroke=INK, sw=2)
        d.line(bx + bw / 2 - 22, sy(val - mcse), bx + bw / 2 + 22,
               sy(val - mcse), stroke=INK, sw=2)
        d.text(bx + bw / 2, sy(val + mcse) - 14,
               f"{val:.3f}".replace(".", ","),
               size=24, weight="bold", anchor="middle")
        d.text(bx + bw / 2, base + 32, lab, size=20, weight="bold",
               anchor="middle")
    d.text(x + w / 2, top + 440, "Barras de erro: \u00b11 MCSE. NREP = 400; "
           "n = 10/nivel; B = 199; bca = FALSE.", size=18, style="italic",
           anchor="middle")
    return h


def d_fwer_table(d, x, y, w):
    rows = [
        ("Beta (media)", (0.02, 0.07), OI["bluish_green"]),
        ("GAM", 0.03, OI["bluish_green"]),
        ("Ordinal", (0.04, 0.10), OI["bluish_green"]),
        ("CLMM 36 clusters", 0.04, OI["bluish_green"]),
        ("CLMM 12 clusters", 0.12, OI["orange"]),
        ("GEE 48 clusters", 0.10, OI["orange"]),
        ("GEE 24 clusters", 0.16, OI["orange"]),
        ("GEE 12 clusters", (0.24, 0.33), OI["vermillion"]),
    ]
    return _hbar_chart(
        d, x, y, w, 580,
        "FWER sob nulo completo por familia \u2014 Fase C (NREP = 100)",
        rows, xmax=0.40, nominal=0.05,
        note="Faixas = minimo\u2013maximo entre os cenarios da familia.")


def d_recovery_bars(d, x, y, w):
    rows = [
        ("CLMM, 12 clusters", 0.06, OI["vermillion"]),
        ("Ordinal, n40", 0.18, OI["vermillion"]),
        ("GEE binomial, 40 cl.", 0.24, OI["orange"]),
        ("Beta precisao, n50", 0.38, OI["orange"]),
        ("Beta media", (0.93, 0.98), OI["bluish_green"]),
        ("GAM", (0.95, 0.96), OI["bluish_green"]),
    ]
    return _hbar_chart(
        d, x, y, w, 500,
        "Recuperacao exata da particao verdadeira (alternativa estruturada)",
        rows, xmax=1.0, nominal=None, fmt="{:.2f}",
        note="Poder (qualquer split verdadeiro) nesses cenarios: 0,98\u20131,00.")


# ---------------- demais diagramas ----------------

def d_target_grid(d, x, y, w):
    h = 460
    top = frame(d, x, y, w, h, "Alvos por familia de modelo (esquematico)")
    rows = [
        ("betareg", ["mean", "precision", "variance"], OI["blue"]),
        ("clm / clmm", ["latent", "probability", "cumulative_probability",
                         "mean_class"],
         OI["orange"]),
        ("glmmTMB", ["cond", "zi", "disp", "response", "cmean"],
         OI["bluish_green"]),
        ("GAMLSS", ["mu", "sigma", "nu", "tau", "+ funcionais"],
         OI["vermillion"]),
    ]
    yy = top + 24
    for fam, tgts, col in rows:
        d.text(x + PAD, yy + 26, fam, size=21, weight="bold", fill=col)
        xx = x + 250
        for t in tgts:
            tw = 34 + len(t) * 11
            d.rect(xx, yy, tw, 44, fill="#F7F7F7", stroke=col, sw=1.5, r=8)
            d.text(xx + tw / 2, yy + 30, t, size=19, anchor="middle")
            xx += tw + 12
        yy += 72
    d.text(x + PAD, yy + 26, "target = o que agrupar; component = de qual "
           "parte do modelo. Mudar o alvo muda a pergunta.", size=19,
           style="italic")
    return h


def d_scales_flow(d, x, y, w):
    h = 460
    top = frame(d, x, y, w, h, "Tres escalas, tres decisoes (esquematico)")
    rows = [
        ("averaging.scale", "em que escala as EMMs sao mediadas",
         ["model", "response"]),
        ("inference.scale", "em que escala o teste e feito",
         ["model", "response"]),
        ("display.scale", "em que escala o grafico mostra",
         ["response", "model", "link"]),
    ]
    yy = top + 24
    for name, desc, vals in rows:
        d.text(x + PAD, yy + 26, name, size=21, weight="bold",
               fill=OI["blue"])
        d.text(x + 330, yy + 26, desc, size=19, fill=MUTED)
        xx = x + 760
        for v in vals:
            tw = 30 + len(v) * 12
            d.rect(xx, yy, tw, 44, fill="#EAF3FA", stroke=OI["blue"], sw=1.5,
                   r=8)
            d.text(xx + tw / 2, yy + 30, v, size=19, anchor="middle")
            xx += tw + 10
        yy += 74
    d.arrow(x + w / 2, top + 250, x + w / 2, top + 300, stroke=INK, sw=2)
    d.text(x + w / 2, top + 340, "Exemplo: modelo em logito, teste na "
           "escala do modelo, exibicao em probabilidade.", size=19,
           anchor="middle")
    d.text(x + w / 2, top + 372, "A mesma particao em escalas diferentes "
           "pode mudar.", size=19, style="italic", anchor="middle")
    return h


def d_refgrid(d, x, y, w):
    h = 420
    top = frame(d, x, y, w, h, "Grade de referencia (esquematico)")
    d.text(x + PAD, top + 30, "Cada EMM e calculada num ponto da grade:",
           size=20, weight="bold")
    headers = ["nivel", "covariavel (at)", "peso (weights)", "estrato (by)"]
    colx = [x + PAD, x + 300, x + 620, x + 880]
    ry = top + 84
    for j, hh in enumerate(headers):
        d.text(colx[j], ry, hh, size=19, weight="bold", fill=MUTED)
    d.line(x + PAD, ry + 12, x + w - PAD, ry + 12, stroke=RULE, sw=1.5)
    rows = [("A", "x = media", "equal", "\u2014"),
            ("B", "x = media", "equal", "\u2014"),
            ("C", "x = media", "equal", "\u2014")]
    for i, r in enumerate(rows):
        for j, c in enumerate(r):
            d.text(colx[j], ry + 48 + i * 36, c, size=20)
    d.text(x + PAD, top + 300, "A grade fica registrada no objeto SK: o "
           "estimando pode ser reproduzido depois.", size=19,
           style="italic")
    d.text(x + PAD, top + 334, "Mudar at / weights / by muda as EMMs \u2014 "
           "e pode mudar os grupos.", size=19)
    return h


def d_interaction(d, x, y, w):
    h = 460
    top = frame(d, x, y, w, h, "Interacao: efeitos simples (esquematico)")
    # grafico de interacao: eixo x = A1/A2, linhas B=b1/b2
    ox, oy = x + 130, top + 300
    d.line(ox, oy, ox + 700, oy, stroke=INK, sw=2)
    d.line(ox, oy, ox, top + 60, stroke=INK, sw=2)
    ax1, ax2 = ox + 180, ox + 520
    d.text(ax1, oy + 34, "A1", size=20, weight="bold", anchor="middle")
    d.text(ax2, oy + 34, "A2", size=20, weight="bold", anchor="middle")
    # b1: sobe; b2: desce (cruzam)
    d.line(ax1, oy - 60, ax2, oy - 200, stroke=OI["blue"], sw=3)
    d.line(ax1, oy - 190, ax2, oy - 70, stroke=OI["orange"], sw=3)
    for px, py, col in [(ax1, oy - 60, OI["blue"]), (ax2, oy - 200, OI["blue"]),
                        (ax1, oy - 190, OI["orange"]),
                        (ax2, oy - 70, OI["orange"])]:
        d.circle(px, py, 9, col)
    d.text(ax2 + 40, oy - 200, "B = b1", size=20, weight="bold",
           fill=OI["blue"])
    d.text(ax2 + 40, oy - 70, "B = b2", size=20, weight="bold",
           fill=OI["orange"])
    d.text(x + w / 2, top + 402, "Efeito de A depende de B: particione A "
           "dentro de cada nivel de B.", size=19, anchor="middle")
    return h


def d_strata(d, x, y, w):
    h = 470
    top = frame(d, x, y, w, h, "Um SK por estrato (esquematico)")
    pw = (w - 2 * PAD - 40) / 2
    panels = [
        ("Estrato 1", [("A", "a", OI["blue"]), ("B", "a", OI["blue"]),
                       ("C", "b", OI["orange"])]),
        ("Estrato 2", [("A", "a", OI["blue"]), ("B", "b", OI["orange"]),
                       ("C", "b", OI["orange"])]),
    ]
    xx = x + PAD
    for title, lv in panels:
        d.rect(xx, top + 20, pw, 300, fill="#FFFFFF", stroke=RULE, sw=1.5,
               r=8)
        d.text(xx + pw / 2, top + 58, title, size=21, weight="bold",
               anchor="middle")
        base = top + 260
        bw, gap = 90, 40
        x0 = xx + (pw - (3 * bw + 2 * gap)) / 2
        for i, (lab, letter, col) in enumerate(lv):
            bx = x0 + i * (bw + gap)
            hv = 90 if letter == "a" else 150
            d.rect(bx, base - hv, bw, hv, fill=col, r=4)
            d.text(bx + bw / 2, base - hv - 18, letter, size=28,
                   weight="bold", fill=col, anchor="middle")
            d.text(bx + bw / 2, base + 30, lab, size=19, weight="bold",
                   anchor="middle")
        xx += pw + 40
    d.text(x + w / 2, top + 400, "B muda de grupo entre estratos \u2014 e as "
           "letras de um estrato nao se comparam com as do outro.",
           size=19, anchor="middle")
    return h


def d_display_modes(d, x, y, w):
    h = 500
    top = frame(d, x, y, w, h, "group.display: tres jeitos de mostrar os grupos")
    cw3 = (w - 2 * PAD - 2 * 24) / 3
    xx = x + PAD
    # dados esquematicos: A a, B a, C b
    for mode in ("letters", "bands", "brackets"):
        d.rect(xx, top + 20, cw3, 380, fill="#FFFFFF", stroke=RULE, sw=1.5,
               r=8)
        d.text(xx + cw3 / 2, top + 56, f"\u201c{mode}\u201d", size=21,
               weight="bold", anchor="middle")
        base = top + 280
        bw, gap = 70, 34
        x0 = xx + (cw3 - (3 * bw + 2 * gap)) / 2
        heights = [110, 130, 190]
        cols = [OI["blue"], OI["blue"], OI["orange"]]
        letters = ["a", "a", "b"]
        if mode == "bands":
            d.rect(x0 - 14, base - 210, 2 * bw + gap + 28, 210,
                   fill="#DCEAF5", r=4)
            d.rect(x0 + 2 * (bw + gap) - 14, base - 210, bw + 28, 210,
                   fill="#FCE8D5", r=4)
        for i in range(3):
            bx = x0 + i * (bw + gap)
            d.rect(bx, base - heights[i], bw, heights[i], fill=cols[i], r=4)
            if mode == "letters":
                d.text(bx + bw / 2, base - heights[i] - 16, letters[i],
                       size=28, weight="bold", fill=cols[i], anchor="middle")
            d.text(bx + bw / 2, base + 30, "ABC"[i], size=19, weight="bold",
                   anchor="middle")
        if mode == "brackets":
            yb = base + 62
            d.line(x0, yb, x0 + 2 * bw + gap, yb, stroke=INK, sw=2)
            d.line(x0, yb, x0, yb - 12, stroke=INK, sw=2)
            d.line(x0 + 2 * bw + gap, yb, x0 + 2 * bw + gap, yb - 12,
                   stroke=INK, sw=2)
            d.text(x0 + bw + gap / 2, yb + 26, "a", size=22, weight="bold",
                   fill=OI["blue"], anchor="middle")
        xx += cw3 + 24
    d.text(x + w / 2, top + 420, "group.display = letters / bands / "
           "brackets / none", size=19, anchor="middle")
    return h


def d_checklist(d, x, y, w):
    h = 440
    top = frame(d, x, y, w, h, "Checklist de figura para publicacao")
    items = [
        "Letras, bandas ou colchetes legiveis no tamanho final",
        "Paleta Okabe-Ito (segura para daltonismo)",
        "Eixos e unidades com o estimando correto (escala de exibicao)",
        "Exportacao em 300 dpi (ou 600 dpi) ou vetor (PDF/SVG)",
        "Alt text com grupos e letras (SK_plot_alt_text())",
        "Tabela textual correspondente (SK_table())",
    ]
    yy = top + 40
    for it in items:
        d.rect(x + PAD, yy - 24, 34, 34, fill="#D9EAD3", stroke=OI["bluish_green"],
               sw=1.5, r=6)
        d.text(x + PAD + 17, yy + 4, "\u2713", size=24, weight="bold",
               fill=OI["bluish_green"], anchor="middle")
        d.text(x + PAD + 52, yy + 4, it, size=20)
        yy += 58
    return h


def d_alttext_flow(d, x, y, w):
    h = 430
    top = frame(d, x, y, w, h, "Da figura ao texto alternativo (esquematico)")
    bw, bh = 300, 110
    yy = top + 60
    steps = [("Figura", "SK_plot()"),
             ("Alt text", "SK_plot_alt_text()"),
             ("Arquivo .alt.txt", "SK_save_plot(alt.text = TRUE)")]
    bx = x + PAD
    for i, (t, s) in enumerate(steps):
        d.rect(bx, yy, bw, bh, fill="#EAF3FA", stroke=OI["blue"], sw=1.5, r=8)
        d.text(bx + bw / 2, yy + 46, t, size=21, weight="bold",
               anchor="middle")
        d.text(bx + bw / 2, yy + 78, s, size=17, fill=MUTED, anchor="middle")
        if i < 2:
            d.arrow(bx + bw + 4, yy + bh / 2, bx + bw + 60, yy + bh / 2,
                    stroke=INK, sw=2)
        bx += bw + 64
    d.rect(x + PAD, top + 250, w - 2 * PAD, 110, fill="#F7F7F7",
           stroke=RULE, sw=1.5, r=8)
    d.text(x + PAD + 24, top + 292, "\u201cGrafico de pontos com intervalos: "
           "grupo a: A, B; grupo b: C; grupo c: D.\u201d", size=20,
           style="italic")
    d.text(x + PAD + 24, top + 326, "Exemplo de frase de alt text "
           "(esquematico).", size=18, fill=MUTED)
    return h


def d_preflight_flow(d, x, y, w):
    h = 420
    top = frame(d, x, y, w, h, "Verificar antes de confiar (esquematico)")
    bw, bh = 232, 110
    yy = top + 60
    steps = [("SK_preflight()", "ajuste, estimando,\ncovariancia"),
             ("SK()", "particao"),
             ("SK_diagnostics()", "registro do que\nfoi feito"),
             ("SK_sensitivity()", "mvnorm vs\nbootstrap")]
    bx = x + PAD
    for i, (t, s) in enumerate(steps):
        d.rect(bx, yy, bw, bh, fill="#EAF3FA", stroke=OI["blue"], sw=1.5, r=8)
        d.text(bx + bw / 2, yy + 40, t, size=19, weight="bold",
               anchor="middle")
        for j, sl in enumerate(s.split("\n")):
            d.text(bx + bw / 2, yy + 70 + j * 24, sl, size=17, fill=MUTED,
                   anchor="middle")
        if i < 3:
            d.arrow(bx + bw + 4, yy + bh / 2, bx + bw + 40, yy + bh / 2,
                    stroke=INK, sw=2)
        bx += bw + 40
    d.text(x + w / 2, top + 250, "Status do preflight: ok / review / erro.",
           size=20, weight="bold", anchor="middle")
    d.text(x + w / 2, top + 292, "\u201creview\u201d (p. ex. glmerMod) e um "
           "aviso esperado, nao um erro: leia o diagnostico.", size=19,
           anchor="middle")
    return h
