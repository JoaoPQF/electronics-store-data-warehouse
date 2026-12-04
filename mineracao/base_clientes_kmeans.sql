-- Base agregada para mineração K-means: uma linha por cliente.
-- Execute no banco ecommerce_bd2 após carregar o DW.
SELECT
    c.cliente_id,
    MAX(c.nome) AS nome_cliente,
    COUNT(DISTINCT f.pedido_id)::integer AS frequencia_pedidos,
    SUM(f.quantidade)::numeric(18,2) AS quantidade_itens,
    SUM(f.valor_liquido)::numeric(18,2) AS valor_total_gasto,
    (SUM(f.valor_liquido) / NULLIF(COUNT(DISTINCT f.pedido_id), 0))::numeric(18,2)
        AS ticket_medio
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_cliente c ON c.cliente_sk = f.cliente_sk
GROUP BY c.cliente_id
HAVING COUNT(DISTINCT f.pedido_id) > 0
ORDER BY c.cliente_id;
