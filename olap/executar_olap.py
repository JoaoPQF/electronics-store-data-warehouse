"""Executa todas as consultas de olap/consultas_olap.sql, confere estrela x floco de neve
e grava os resultados em resultados/olap_resultados.txt (material para o relatorio).

Uso: python olap/executar_olap.py     (variaveis DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD)
"""
import os
import re
from decimal import Decimal
from pathlib import Path

import psycopg2

RAIZ = Path(__file__).resolve().parent
sql = (RAIZ / "consultas_olap.sql").read_text(encoding="utf-8")
blocos = [b.strip() for b in sql.split(";") if re.search(r"\bSELECT\b", b)]

con = psycopg2.connect(host=os.getenv("DB_HOST", "localhost"), port=os.getenv("DB_PORT", "5432"),
                       dbname=os.getenv("DB_NAME", "ecommerce_bd2"), user=os.getenv("DB_USER", "postgres"),
                       password=os.getenv("DB_PASSWORD", "postgres"))
cur = con.cursor()


def fmt(v):
    if isinstance(v, Decimal):
        return f"{v:,.2f}"
    return "-" if v is None else str(v)


saida, resultados = [], {}
for bloco in blocos:
    titulo = next((l for l in bloco.splitlines() if re.match(r"-- \d\.\d", l)), "-- consulta")[3:]
    corpo = "\n".join(l for l in bloco.splitlines() if not l.startswith("--"))
    if corpo.lstrip().upper().startswith("EXPLAIN"):
        continue
    cur.execute(corpo)
    colunas = [d[0] for d in cur.description]
    linhas = cur.fetchall()
    resultados[titulo] = sorted(tuple(fmt(v) for v in l) for l in linhas)
    saida.append(f"### {titulo}  ({len(linhas)} linhas)")
    saida.append(" | ".join(colunas))
    for l in linhas[:15]:
        saida.append(" | ".join(fmt(v) for v in l))
    if len(linhas) > 15:
        saida.append(f"... (+{len(linhas) - 15} linhas)")
    saida.append("")

# Estrela x floco: titulos "N.M Estrela: ..." e "N.M Floco de neve..."
pares, divergentes = 0, []
for titulo, linhas in resultados.items():
    m = re.match(r"(\d\.\d) Estrela", titulo)
    if not m:
        continue
    outro = next(t for t in resultados if t.startswith(m.group(1) + " Floco"))
    pares += 1
    if resultados[outro] != linhas:
        divergentes.append(m.group(1))
vazias = [t for t, l in resultados.items() if not l]
resumo = (f"Pares estrela x floco conferidos: {pares} | divergentes: {divergentes or 'nenhum'} | "
          f"consultas sem linhas: {vazias or 'nenhuma'}")
saida.insert(0, resumo + "\n")
destino = RAIZ.parent / "resultados" / "olap_resultados.txt"
destino.parent.mkdir(exist_ok=True)
destino.write_text("\n".join(saida), encoding="utf-8")
print(resumo)
print("Arquivo:", destino)
