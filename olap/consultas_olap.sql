


SELECT t.ano, t.trimestre, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY ROLLUP (t.ano, t.trimestre)
ORDER BY t.ano, t.trimestre;


SELECT t.ano, t.trimestre, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY ROLLUP (t.ano, t.trimestre)
ORDER BY t.ano, t.trimestre;


SELECT p.departamento, p.categoria, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
GROUP BY ROLLUP (p.departamento, p.categoria)
ORDER BY p.departamento, p.categoria;


SELECT d.nome AS departamento, c.nome AS categoria,
       SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
JOIN dw_floco.dim_departamento d ON d.departamento_sk = c.departamento_sk
GROUP BY ROLLUP (d.nome, c.nome)
ORDER BY d.nome, c.nome;


SELECT t.ano, t.mes, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY t.ano, t.mes
ORDER BY t.ano, t.mes;


SELECT t.ano, t.mes, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY t.ano, t.mes
ORDER BY t.ano, t.mes;


SELECT p.departamento, p.categoria, p.nome AS produto,
       SUM(f.quantidade) AS unidades, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
GROUP BY p.departamento, p.categoria, p.nome
ORDER BY p.departamento, p.categoria, p.nome;


SELECT d.nome AS departamento, c.nome AS categoria, p.nome AS produto,
       SUM(f.quantidade) AS unidades, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
JOIN dw_floco.dim_departamento d ON d.departamento_sk = c.departamento_sk
GROUP BY d.nome, c.nome, p.nome
ORDER BY d.nome, c.nome, p.nome;


SELECT t.ano, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
WHERE t.ano = 2025
GROUP BY t.ano;


SELECT t.ano, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
WHERE t.ano = 2025
GROUP BY t.ano;


SELECT l.canal, SUM(f.quantidade) AS unidades,
       SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_loja l ON l.loja_sk = f.loja_sk
WHERE l.canal = 'ONLINE'
GROUP BY l.canal;


SELECT l.canal, SUM(f.quantidade) AS unidades,
       SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_loja l ON l.loja_sk = f.loja_sk
WHERE l.canal = 'ONLINE'
GROUP BY l.canal;


SELECT t.ano, l.uf, p.departamento, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_estrela.dim_loja l ON l.loja_sk = f.loja_sk
JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
WHERE t.ano IN (2025, 2026)
  AND l.uf IN ('BA', 'SP')
  AND p.departamento IN ('COMPUTACAO', 'TELEFONIA')
GROUP BY t.ano, l.uf, p.departamento
ORDER BY t.ano, l.uf, p.departamento;


SELECT t.ano, e.uf, d.nome AS departamento,
       SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_floco.dim_loja l ON l.loja_sk = f.loja_sk
JOIN dw_floco.dim_cidade ci ON ci.cidade_sk = l.cidade_sk
JOIN dw_floco.dim_estado e ON e.estado_sk = ci.estado_sk
JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
JOIN dw_floco.dim_departamento d ON d.departamento_sk = c.departamento_sk
WHERE t.ano IN (2025, 2026)
  AND e.uf IN ('BA', 'SP')
  AND d.nome IN ('COMPUTACAO', 'TELEFONIA')
GROUP BY t.ano, e.uf, d.nome
ORDER BY t.ano, e.uf, d.nome;


SELECT t.ano, c.uf, l.canal, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_estrela.dim_cliente c ON c.cliente_sk = f.cliente_sk
JOIN dw_estrela.dim_loja l ON l.loja_sk = f.loja_sk
WHERE t.ano BETWEEN 2025 AND 2026
  AND c.uf IN ('BA', 'SP')
  AND l.canal IN ('ONLINE', 'FISICA')
GROUP BY t.ano, c.uf, l.canal
ORDER BY t.ano, c.uf, l.canal;


SELECT t.ano, c.uf, l.canal, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_floco.dim_cliente c ON c.cliente_sk = f.cliente_sk
JOIN dw_floco.dim_loja l ON l.loja_sk = f.loja_sk
WHERE t.ano BETWEEN 2025 AND 2026
  AND c.uf IN ('BA', 'SP')
  AND l.canal IN ('ONLINE', 'FISICA')
GROUP BY t.ano, c.uf, l.canal
ORDER BY t.ano, c.uf, l.canal;



SELECT p.departamento,
       SUM(f.valor_liquido) FILTER (WHERE l.canal = 'ONLINE') AS online,
       SUM(f.valor_liquido) FILTER (WHERE l.canal = 'FISICA') AS loja_fisica,
       SUM(f.valor_liquido) AS total
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_estrela.dim_loja l ON l.loja_sk = f.loja_sk
GROUP BY p.departamento
ORDER BY p.departamento;


SELECT d.nome AS departamento,
       SUM(f.valor_liquido) FILTER (WHERE l.canal = 'ONLINE') AS online,
       SUM(f.valor_liquido) FILTER (WHERE l.canal = 'FISICA') AS loja_fisica,
       SUM(f.valor_liquido) AS total
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
JOIN dw_floco.dim_departamento d ON d.departamento_sk = c.departamento_sk
JOIN dw_floco.dim_loja l ON l.loja_sk = f.loja_sk
GROUP BY d.nome
ORDER BY d.nome;


SELECT t.ano,
       SUM(f.valor_liquido) FILTER (WHERE t.semestre = 1) AS primeiro_semestre,
       SUM(f.valor_liquido) FILTER (WHERE t.semestre = 2) AS segundo_semestre,
       SUM(f.valor_liquido) AS total
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY t.ano
ORDER BY t.ano;


SELECT t.ano,
       SUM(f.valor_liquido) FILTER (WHERE t.semestre = 1) AS primeiro_semestre,
       SUM(f.valor_liquido) FILTER (WHERE t.semestre = 2) AS segundo_semestre,
       SUM(f.valor_liquido) AS total
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
GROUP BY t.ano
ORDER BY t.ano;



EXPLAIN (ANALYZE, BUFFERS)
SELECT EXTRACT(YEAR FROM pe.data_hora)::int AS ano, staging.normalizar_texto(ca.nome) AS categoria,
       SUM(ROUND(ip.quantidade * ip.preco_unitario - COALESCE(ip.desconto, 0), 2)) AS total_vendas
FROM public.item_pedido ip
JOIN public.pedido pe ON pe.id = ip.pedido_id
JOIN public.produto pr ON pr.id = ip.produto_id
JOIN public.categoria ca ON ca.id = pr.categoria_id
WHERE staging.normalizar_texto(pe.status) <> 'CANCELADO'
GROUP BY 1, 2;


EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ano, p.categoria, SUM(f.valor_liquido) AS total_vendas
FROM dw_estrela.fato_venda f
JOIN dw_estrela.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_estrela.dim_produto p ON p.produto_sk = f.produto_sk
GROUP BY t.ano, p.categoria;


EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ano, c.nome AS categoria, SUM(f.valor_liquido) AS total_vendas
FROM dw_floco.fato_venda f
JOIN dw_floco.dim_tempo t ON t.tempo_sk = f.tempo_sk
JOIN dw_floco.dim_produto p ON p.produto_sk = f.produto_sk
JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
GROUP BY t.ano, c.nome;
