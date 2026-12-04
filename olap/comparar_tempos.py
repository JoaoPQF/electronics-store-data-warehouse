"""Compara o tempo da MESMA pergunta de negocio no OLTP, no modelo estrela e no floco de neve.

Pergunta: total liquido por ano e categoria.

Um unico EXPLAIN ANALYZE e ruidoso; por isso o script faz aquecimento e repete cada consulta N vezes,
registrando mediana, media, minimo e maximo do "Execution Time" informado pelo PostgreSQL.
Tambem confere se as tres consultas retornam os mesmos valores.

Uso:
    pip install psycopg2-binary
    python olap/comparar_tempos.py            # 30 repeticoes
    python olap/comparar_tempos.py 100        # 100 repeticoes
Variaveis de ambiente: DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD.
Saida: resultados/comparacao_tempos.csv
"""
import csv
import json
import os
import statistics
import sys
from pathlib import Path

import psycopg2

REPETICOES = int(sys.argv[1]) if len(sys.argv) > 1 else 30
AQUECIMENTO = 3

CONSULTAS = {
    "OLTP (public)": ("3 junções (item→pedido, produto, categoria)", """
        SELECT EXTRACT(YEAR FROM pe.data_hora)::int AS ano, staging.normalizar_texto(ca.nome) AS categoria,
               SUM(ROUND(ip.quantidade * ip.preco_unitario - COALESCE(ip.desconto, 0), 2)) AS total_vendas
        FROM public.item_pedido ip
        JOIN public.pedido pe ON pe.id = ip.pedido_id
        JOIN public.produto pr ON pr.id = ip.produto_id
        JOIN public.categoria ca ON ca.id = pr.categoria_id
        WHERE staging.normalizar_texto(pe.status) <> 'CANCELADO'
        GROUP BY 1, 2"""),
    "DW estrela": ("2 junções (tempo, produto)", """
        SELECT t.ano, p.categoria, SUM(f.valor_liquido) AS total_vendas
        FROM dw_estrela.fato_venda f
        JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
        JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
        GROUP BY t.ano, p.categoria"""),
    "DW floco de neve": ("3 junções (tempo, produto, categoria)", """
        SELECT t.ano, c.nome AS categoria, SUM(f.valor_liquido) AS total_vendas
        FROM dw_floco.fato_venda f
        JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
        JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
        JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
        GROUP BY t.ano, c.nome"""),
}


def conectar():
    return psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"), port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "ecommerce_bd2"), user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD", "postgres"))


def tempo_ms(cur, sql):
    cur.execute("EXPLAIN (ANALYZE, FORMAT JSON) " + sql)
    plano = cur.fetchone()[0]
    if isinstance(plano, str):
        plano = json.loads(plano)
    return float(plano[0]["Execution Time"])


def main():
    con = conectar()
    cur = con.cursor()

    # 1) As tres consultas precisam responder o mesmo.
    resultados = {}
    for nome, (_, sql) in CONSULTAS.items():
        cur.execute(sql)
        resultados[nome] = sorted(cur.fetchall())
    referencia = resultados["OLTP (public)"]
    for nome, linhas in resultados.items():
        if linhas != referencia:
            raise ValueError(f"Resultado de {nome} diverge do OLTP!")
    print(f"Equivalência OK: as 3 consultas retornam as mesmas {len(referencia)} linhas.\n")

    # 2) Tempos
    linhas_csv = []
    print(f"{'Modelo':20} {'Junções':42} {'mediana':>9} {'média':>9} {'mín':>8} {'máx':>8}  (ms, n={REPETICOES})")
    for nome, (juncoes, sql) in CONSULTAS.items():
        for _ in range(AQUECIMENTO):
            tempo_ms(cur, sql)
        medidas = [tempo_ms(cur, sql) for _ in range(REPETICOES)]
        mediana, media = statistics.median(medidas), statistics.fmean(medidas)
        print(f"{nome:20} {juncoes:42} {mediana:9.3f} {media:9.3f} {min(medidas):8.3f} {max(medidas):8.3f}")
        linhas_csv.append([nome, juncoes, REPETICOES, round(mediana, 3), round(media, 3),
                           round(min(medidas), 3), round(max(medidas), 3)])

    saida = Path(__file__).resolve().parent.parent / "resultados" / "comparacao_tempos.csv"
    saida.parent.mkdir(exist_ok=True)
    with saida.open("w", newline="", encoding="utf-8-sig") as arq:
        escritor = csv.writer(arq)
        escritor.writerow(["modelo", "juncoes", "repeticoes", "mediana_ms", "media_ms", "min_ms", "max_ms"])
        escritor.writerows(linhas_csv)
    print(f"\nArquivo gerado: {saida}")
    cur.execute("SELECT count(*) FROM dw_estrela.fato_venda")
    print(f"Linhas na fato: {cur.fetchone()[0]} (volume pequeno: as diferenças absolutas são de milissegundos).")


if __name__ == "__main__":
    main()
