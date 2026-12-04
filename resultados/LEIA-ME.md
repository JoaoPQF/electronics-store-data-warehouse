# Resultados de referência

Os resultados de OLAP, tempos e K-means são referências da carga inicial em PostgreSQL 16. As contagens do ETL e a demonstração PIX foram atualizadas em PostgreSQL 18.3. A carga inicial por SQL e a carga pelo menu Java produziram o mesmo conteúdo.

| Arquivo | Conteúdo |
|---|---|
| `etl_execucoes_e_contagens.txt` | Log do ETL (`staging.execucao_etl`) e contagens OLTP x estrela x floco |
| `olap_resultados.txt` | Resultado das consultas OLAP (primeiras 15 linhas de cada) e conferência estrela x floco |
| `comparacao_tempos.csv` | Mediana/média/mín/máx de 30 execuções: OLTP x estrela x floco |
| `silhueta_por_k.csv`, `*_k2.csv`, `*_k3.csv`, `kmeans_saida_k_automatico.txt` | K-means |
| `demo_insercao_para_dw.txt` | SQL executável do plano B e saída de referência da venda PIX e da mudança de cidade |

## Atenção

1. **Tempos dependem da máquina e oscilam entre execuções** (em duas rodadas aqui, a mediana do floco de neve foi de ~2,7 a ~4,4 ms; a da estrela ficou perto de 2,2 ms). Por isso o script repete 30 vezes. Reexecute `python olap/comparar_tempos.py 30` no computador da equipe e use
   esses números no relatório (cite hardware e versão do PostgreSQL). Aqui a fato tem só ~3,8 mil linhas, então as
   diferenças são de milissegundos; o relatório deve dizer isso e explicar o que muda com volume maior.
2. Na apresentação, atualize a cidade pelo menu 2, execute a carga incremental, registre a venda pelo menu 4 e repita a carga incremental. O plano B em SQL pode ser executado diretamente com `psql -X -v ON_ERROR_STOP=1 -d ecommerce_bd2 -f resultados/demo_insercao_para_dw.txt`.
3. Se a equipe popular o banco pelo Java e não pelo script SQL, confira que as contagens batem
   (220 clientes, 2.300 pedidos, 4.039 itens, 3.774 itens elegíveis ao DW) antes de usar estes resultados.
