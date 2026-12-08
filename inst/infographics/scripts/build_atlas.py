#!/usr/bin/env python3
"""Monta o atlas PDF dos 24 infograficos (1 pagina A4 por infografico).

Uso:
    python3 build_atlas.py

Le os SVGs de ../svg/, converte cada um para PDF com cairosvg, encaixa
o conteudo (1200x1700 px) numa pagina A4 (595,28 x 841,89 pt) centrado,
e adiciona um marcador (outline) por infografico. Saida:
../atlas-infograficos.pdf
"""
import io
import os
import re
import sys

import cairosvg
from pypdf import PdfReader, PdfWriter
from pypdf.generic import NameObject

HERE = os.path.dirname(os.path.abspath(__file__))
SVG_DIR = os.path.join(HERE, "..", "svg")
OUT = os.path.join(HERE, "..", "atlas-infograficos.pdf")

A4_W, A4_H = 595.28, 841.89
SVG_W, SVG_H = 1200.0, 1700.0


def title_from_filename(fn):
    # INFOGRAFICO-07-motor-mvnorm-....svg -> "07 - Motor mvnorm ..."
    m = re.match(r"INFOGRAFICO-(\d+)-(.+)\.svg$", fn)
    num, slug = m.group(1), m.group(2)
    title = slug.replace("-", " ").strip()
    return num, title


def main():
    files = sorted(f for f in os.listdir(SVG_DIR) if f.endswith(".svg"))
    assert len(files) == 24, f"esperava 24 SVGs, achei {len(files)}"
    scale = min(A4_W / SVG_W, A4_H / SVG_H)
    tx = (A4_W - SVG_W * scale) / 2
    ty = (A4_H - SVG_H * scale) / 2
    writer = PdfWriter()
    for fn in files:
        num, title = title_from_filename(fn)
        pdf_bytes = cairosvg.svg2pdf(url=os.path.join(SVG_DIR, fn))
        reader = PdfReader(io.BytesIO(pdf_bytes))
        assert len(reader.pages) == 1, fn
        src = reader.pages[0]
        page = writer.add_blank_page(A4_W, A4_H)
        # merge_page com transformacao: escala + translacao
        page.merge_transformed_page(
            src, [scale, 0, 0, scale, tx, ty])
        writer.add_outline_item(f"{num} - {title}", len(writer.pages) - 1)
        print(f"{num} {title}")
    with open(OUT, "wb") as fh:
        writer.write(fh)
    print(f"OK: {OUT} ({len(files)} paginas)")


if __name__ == "__main__":
    sys.exit(main())
