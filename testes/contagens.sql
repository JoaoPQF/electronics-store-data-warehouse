BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SELECT count(*) AS pedidos_oltp,
       count(*) FILTER (WHERE staging.normalizar_texto(status) <> 'CANCELADO') AS pedidos_validos
FROM public.pedido;

SELECT 'OLTP' AS origem, count(*) AS itens, sum(i.quantidade) AS unidades,
       sum(i.quantidade * i.preco_unitario) AS bruto,
       sum(COALESCE(i.desconto, 0)) AS desconto,
       sum(i.quantidade * i.preco_unitario - COALESCE(i.desconto, 0)) AS liquido
FROM public.item_pedido i JOIN public.pedido p ON p.id = i.pedido_id
WHERE staging.normalizar_texto(p.status) <> 'CANCELADO'
UNION ALL
SELECT 'Estrela', count(*), sum(quantidade), sum(valor_bruto), sum(desconto), sum(valor_liquido)
FROM dw_estrela.fato_venda
UNION ALL
SELECT 'Floco', count(*), sum(quantidade), sum(valor_bruto), sum(desconto), sum(valor_liquido)
FROM dw_floco.fato_venda;

SELECT 'dw_estrela' AS esquema, 'dim_tempo' AS dimensao, count(*) AS linhas FROM dw_estrela.dim_tempo
UNION ALL SELECT 'dw_estrela', 'dim_cliente', count(*) FROM dw_estrela.dim_cliente
UNION ALL SELECT 'dw_estrela', 'dim_produto', count(*) FROM dw_estrela.dim_produto
UNION ALL SELECT 'dw_estrela', 'dim_loja', count(*) FROM dw_estrela.dim_loja
UNION ALL SELECT 'dw_floco', 'dim_tempo', count(*) FROM dw_floco.dim_tempo
UNION ALL SELECT 'dw_floco', 'dim_cliente', count(*) FROM dw_floco.dim_cliente
UNION ALL SELECT 'dw_floco', 'dim_produto', count(*) FROM dw_floco.dim_produto
UNION ALL SELECT 'dw_floco', 'dim_loja', count(*) FROM dw_floco.dim_loja
UNION ALL SELECT 'dw_floco', 'dim_categoria', count(*) FROM dw_floco.dim_categoria
UNION ALL SELECT 'dw_floco', 'dim_departamento', count(*) FROM dw_floco.dim_departamento
UNION ALL SELECT 'dw_floco', 'dim_cidade', count(*) FROM dw_floco.dim_cidade
UNION ALL SELECT 'dw_floco', 'dim_estado', count(*) FROM dw_floco.dim_estado
ORDER BY 1, 2;

SELECT * FROM staging.execucao_etl ORDER BY execucao_id DESC LIMIT 10;
COMMIT;
