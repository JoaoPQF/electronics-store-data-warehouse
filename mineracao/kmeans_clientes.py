"""Mineracao de clientes do e-commerce usando K-means (agrupamento por frequencia e valor de compra).

Requisitos: Python 3.10+, pandas, scikit-learn, SQLAlchemy e psycopg2-binary (requirements.txt).
Execute depois de instalar/carregar o Data Warehouse (instalar_pgadmin.sql).

O numero de grupos k NAO e fixado "no olho": o script testa k = 2..6, calcula o coeficiente de
silhueta de cada um e usa o melhor. Para forcar um valor:  K=3 python mineracao/kmeans_clientes.py

Saidas (pasta resultados/):
    clientes_classificados_kmeans_k<k>.csv, resumo_grupos_kmeans_k<k>.csv, silhueta_por_k.csv
"""
import os
from pathlib import Path

import pandas as pd
from sklearn.cluster import KMeans
from sklearn.metrics import silhouette_score
from sklearn.preprocessing import StandardScaler
from sqlalchemy import create_engine, text

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_NAME = os.getenv("DB_NAME", "ecommerce_bd2")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.getenv("DB_PASSWORD", "postgres")
SEMENTE = 42
SAIDA = Path(__file__).resolve().parent.parent / "resultados"
SAIDA.mkdir(exist_ok=True)

engine = create_engine(f"postgresql+psycopg2://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}")

consulta = text("""
    SELECT c.cliente_id,
           MAX(c.nome) AS nome_cliente,
           COUNT(DISTINCT f.pedido_id)::integer AS frequencia_pedidos,
           SUM(f.quantidade)::float AS quantidade_itens,
           SUM(f.valor_liquido)::float AS valor_total_gasto,
           (SUM(f.valor_liquido) / NULLIF(COUNT(DISTINCT f.pedido_id), 0))::float AS ticket_medio
    FROM dw_estrela.fato_venda f
    JOIN dw_estrela.dim_cliente c ON c.cliente_sk = f.cliente_sk
    GROUP BY c.cliente_id
    HAVING COUNT(DISTINCT f.pedido_id) > 0
    ORDER BY c.cliente_id
""")

with engine.connect() as conexao:
    dados = pd.read_sql(consulta, conexao)

if len(dados) < 7:
    raise SystemExit("A mineracao precisa de pelo menos 7 clientes com compras validas.")

atributos = ["frequencia_pedidos", "quantidade_itens", "valor_total_gasto", "ticket_medio"]
X = dados[atributos].fillna(0)

# Padronizacao (z-score): evita que valores monetarios dominem as demais variaveis.
X_padronizado = StandardScaler().fit_transform(X)

# Escolha de k pela silhueta (quanto maior, mais coesos e separados os grupos).
silhuetas = {}
for k in range(2, 7):
    rotulos_teste = KMeans(n_clusters=k, random_state=SEMENTE, n_init=10).fit_predict(X_padronizado)
    silhuetas[k] = silhouette_score(X_padronizado, rotulos_teste)
pd.Series(silhuetas, name="silhueta").rename_axis("k").round(4).to_csv(
    SAIDA / "silhueta_por_k.csv", encoding="utf-8-sig")
k_escolhido = int(os.getenv("K", max(silhuetas, key=silhuetas.get)))

modelo = KMeans(n_clusters=k_escolhido, random_state=SEMENTE, n_init=10)
dados["grupo"] = modelo.fit_predict(X_padronizado)

resumo = dados.groupby("grupo").agg(
    quantidade_clientes=("cliente_id", "count"),
    media_pedidos=("frequencia_pedidos", "mean"),
    media_itens=("quantidade_itens", "mean"),
    media_gasto=("valor_total_gasto", "mean"),
    ticket_medio=("ticket_medio", "mean"),
).round(2).sort_values("media_gasto", ascending=False)

# Rotulos pela media de gasto (a numeracao do algoritmo e arbitraria).
rotulos = (["Alto valor", "Valor intermediario", "Baixo valor"] if k_escolhido == 3
           else [f"Perfil {i + 1} (gasto {'maior' if i == 0 else 'decrescente'})" for i in range(k_escolhido)])
nomes = dict(zip(resumo.index, rotulos))
dados["perfil"] = dados["grupo"].map(nomes)
resumo.insert(0, "perfil", [nomes[g] for g in resumo.index])

dados.to_csv(SAIDA / f"clientes_classificados_kmeans_k{k_escolhido}.csv", index=False, encoding="utf-8-sig")
resumo.to_csv(SAIDA / f"resumo_grupos_kmeans_k{k_escolhido}.csv", encoding="utf-8-sig")

print("QUANTIDADE DE CLIENTES ANALISADOS:", len(dados))
print("\nSILHUETA POR k (parametro n_init=10, random_state=42):")
for k, s in silhuetas.items():
    print(f"  k={k}: {s:.4f}{'  <- escolhido' if k == k_escolhido else ''}")
print(f"\nRESUMO DOS GRUPOS (k={k_escolhido}):")
print(resumo.to_string())
print("\nCENTROIDES PADRONIZADOS (referencia tecnica):")
print(pd.DataFrame(modelo.cluster_centers_, columns=atributos).round(3).to_string())
print(f"\nArquivos gerados em {SAIDA}")
