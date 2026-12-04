# Banco de Dados II — Loja de Eletrônicos (Equipe 7) — projeto integrado

Sistema OLTP em JPA/Hibernate → ETL → Data Warehouse (estrela e floco de neve) → OLAP → mineração (K-means).
**Domínio:** loja de eletrônicos (e-commerce). **Fato:** item de pedido (granularidade: um item vendido por pedido).

## Estrutura

```text
java/                    Etapa 1: projeto Maven (JPA/Hibernate), console, carga de dados
origem/                  oltp_dados_iniciais.sql: esquema OLTP + dados (alternativa à carga pelo Java)
sql/                     DDL do DW: modelo_estrela.sql, modelo_floco_neve.sql, staging.sql
etl/                     processo_etl.sql, scd_tipo2.sql, carga_inicial.sql, carga_incremental.sql
instalar_pgadmin.sql     Instala tudo do DW (DDL + staging + ETL) e roda a carga inicial
testes/                  validacao.sql, cenarios.sql, contagens.sql
olap/                    consultas_olap.sql (5 operações x 2 consultas) + scripts Python de execução/tempos
mineracao/               kmeans_clientes.py, base_clientes_kmeans.sql, requirements.txt
diagramas/               01 UML, 02 relacional OLTP, 03 estrela, 04 floco (PNG + SVG) e o gerador
resultados/              Saídas reais das execuções (veja resultados/LEIA-ME.md)
docs/                    Checklist do PDF, roteiro da demonstração, modelos (ata, IA, e-mail ao professor)
```

## Como executar (PostgreSQL, banco `ecommerce_bd2`)

Use **um único banco** para OLTP e DW: o ETL lê `public.*` e cria `dw_estrela`, `dw_floco` e `staging` ao lado.

```bash
createdb ecommerce_bd2
```

**1. Popular o OLTP — escolha UM caminho (o banco precisa estar vazio):**

- **A (SQL):** `psql -d ecommerce_bd2 -f origem/oltp_dados_iniciais.sql`
- **B (Java):** `cd java`, defina `DB_PASSWORD`, rode `mvn clean compile && mvn exec:java` e use o **menu 1**.

Os dois geram a mesma massa (mesmo `GeradorDados`, semente fixa): 220 clientes, 100 produtos, 10 categorias,
5 lojas (+5 funcionários), 2.300 pedidos de 01/01/2024 a 31/10/2026.

**2. Data Warehouse + ETL inicial:** `psql -d ecommerce_bd2 -f instalar_pgadmin.sql`

Para atualizar uma instalação anterior, execute apenas `psql -X -v ON_ERROR_STOP=1 -d ecommerce_bd2 -f instalar_pgadmin.sql` no banco já carregado. O instalador atualiza as funções, normaliza o histórico existente, reconcilia os fatos e valida os dois modelos na mesma transação.

**3. Validação:** `psql -d ecommerce_bd2 -f testes/validacao.sql` e `-f testes/cenarios.sql`
(os cenários rodam dentro de uma transação e terminam com ROLLBACK, sem sujar o banco).

**4. OLAP:**

```bash
pip install -r mineracao/requirements.txt
psql -d ecommerce_bd2 -f olap/consultas_olap.sql   # ou abra no pgAdmin
python olap/executar_olap.py                        # roda tudo e confere estrela x floco
python olap/comparar_tempos.py 30                   # OLTP x estrela x floco, 30 repetições
```

**5. Mineração:** `python mineracao/kmeans_clientes.py` (testa k=2..6 por silhueta; `K=3` força 3 grupos).

**6. Demonstração ao vivo:** siga `docs/ROTEIRO_DEMONSTRACAO.md`.

## Regras de negócio do ETL (cite no relatório)

- Entram na fato os itens de pedidos com status **diferente de CANCELADO** (venda efetiva ou em andamento).
- Textos são padronizados em **MAIÚSCULAS sem acento** (ex.: `COMPUTACAO`, não `Computacao`).
- A dimensão de cliente abre uma versão quando o ETL observa mudança de logradouro, cidade ou UF. Cada fato usa o endereço vigente na data e hora da compra, inclusive em vendas recebidas com atraso.
- Carga incremental por **assinatura MD5** do item: insere novos, atualiza alterados, remove cancelados/excluídos.

## Verificação da entrega

Os menus Java foram executados com Hibernate e PostgreSQL 18.3, usando JDK 25.0.5.1 LTS e Apache Maven 3.9.16. As cargas iniciais por Java e SQL produziram o mesmo conteúdo nas dez tabelas do OLTP. Os resultados e as correções estão no [registro de verificação](CORRECOES_REALIZADAS.md).

- **Versões:** o projeto usa JDK 25, Jakarta Persistence 3.2 e Hibernate 7.4.16 (existe no Maven Central), e não
  JPA 2.1 / Hibernate 5.2.10 / JDK 8 do PDF. **Confirme com o professor** (modelo de mensagem em `docs/MODELOS.md`).
