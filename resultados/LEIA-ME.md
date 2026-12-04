# Resultados de referência

Os resultados de OLAP, tempos e K-means são referências da carga inicial em PostgreSQL 16. As contagens do ETL e a demonstração PIX foram atualizadas em PostgreSQL 18.3. A carga inicial por SQL e a carga pelo menu Java produziram o mesmo conteúdo.

| Arquivo | Conteúdo |
|---|---|
| `etl_execucoes_e_contagens.txt` | Log do ETL (`staging.execucao_etl`) e contagens OLTP x estrela x floco |
| `olap_resultados.txt` | Resultado das consultas OLAP (primeiras 15 linhas de cada) e conferência estrela x floco |
| `comparacao_tempos.csv` | Mediana/média/mín/máx de 30 execuções: OLTP x estrela x floco |
| `silhueta_por_k.csv`, `*_k2.csv`, `*_k3.csv`, `kmeans_saida_k_automatico.txt` | K-means |
| `demo_insercao_para_dw.txt` | SQL executável do plano B e saída de referência da venda PIX e da mudança de cidade |


