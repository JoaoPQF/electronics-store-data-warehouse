DO $validacao$
DECLARE
    esquema text;
    divergente boolean;
    origem record;
    destino record;
    quantidade_clientes bigint;
    quantidade_produtos bigint;
    quantidade_lojas bigint;
BEGIN
    SELECT COUNT(*) AS itens,
           COALESCE(SUM(i.quantidade), 0) AS quantidade,
           COALESCE(SUM(ROUND(i.quantidade * i.preco_unitario, 2)), 0) AS bruto,
           COALESCE(SUM(COALESCE(i.desconto, 0)), 0) AS desconto,
           COALESCE(SUM(ROUND(i.quantidade * i.preco_unitario - COALESCE(i.desconto, 0), 2)), 0) AS liquido
      INTO origem
      FROM public.item_pedido i
      JOIN public.pedido p ON p.id = i.pedido_id
     WHERE staging.normalizar_texto(p.status) <> 'CANCELADO';

    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format(
            'SELECT COUNT(*) AS itens, COALESCE(SUM(quantidade), 0) AS quantidade,
                    COALESCE(SUM(valor_bruto), 0) AS bruto,
                    COALESCE(SUM(desconto), 0) AS desconto,
                    COALESCE(SUM(valor_liquido), 0) AS liquido
               FROM %I.fato_venda', esquema)
          INTO destino;
        IF ROW(origem.itens, origem.quantidade, origem.bruto, origem.desconto, origem.liquido)
           IS DISTINCT FROM
           ROW(destino.itens, destino.quantidade, destino.bruto, destino.desconto, destino.liquido) THEN
            RAISE EXCEPTION '%: contagem ou somas divergem do OLTP. Origem %, destino %',
                esquema, origem, destino;
        END IF;

        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT item_pedido_id FROM %1$I.fato_venda
                GROUP BY item_pedido_id HAVING COUNT(*) > 1
            ) OR EXISTS (
                SELECT 1 FROM %1$I.fato_venda f
                LEFT JOIN %1$I.dim_tempo t ON t.tempo_sk = f.tempo_sk
                LEFT JOIN %1$I.dim_cliente c ON c.cliente_sk = f.cliente_sk
                LEFT JOIN %1$I.dim_produto r ON r.produto_sk = f.produto_sk
                LEFT JOIN %1$I.dim_loja l ON l.loja_sk = f.loja_sk
                WHERE t.tempo_sk IS NULL OR c.cliente_sk IS NULL
                   OR r.produto_sk IS NULL OR l.loja_sk IS NULL
            )
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: fato duplicado ou chave dimensional sem referência', esquema;
        END IF;

        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT 1 FROM %1$I.fato_venda f
                JOIN %1$I.dim_cliente c USING (cliente_sk)
                WHERE f.data_hora < c.validade_inicio
                   OR (c.validade_fim IS NOT NULL AND f.data_hora >= c.validade_fim)
            )
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: fato aponta para uma versão de cliente fora da vigência da venda', esquema;
        END IF;

        EXECUTE format($sql$
            WITH esperado AS (
                SELECT i.id, p.id AS pedido_id, p.cliente_id, i.produto_id, p.loja_id,
                       p.data_hora, p.data_hora::date AS data,
                       staging.normalizar_texto(p.status) AS status,
                       i.quantidade, i.preco_unitario, ROUND(i.quantidade * i.preco_unitario, 2) AS bruto,
                       COALESCE(i.desconto, 0) AS desconto,
                       ROUND(i.quantidade * i.preco_unitario - COALESCE(i.desconto, 0), 2) AS liquido
                FROM public.item_pedido i JOIN public.pedido p ON p.id = i.pedido_id
                WHERE staging.normalizar_texto(p.status) <> 'CANCELADO'
            ), obtido AS (
                SELECT f.item_pedido_id, f.pedido_id, c.cliente_id, r.produto_id, l.loja_id,
                       f.data_hora, t.data, f.status_pedido, f.quantidade, f.preco_unitario,
                       f.valor_bruto, f.desconto, f.valor_liquido
                FROM %1$I.fato_venda f
                JOIN %1$I.dim_tempo t ON t.tempo_sk = f.tempo_sk
                JOIN %1$I.dim_cliente c ON c.cliente_sk = f.cliente_sk
                JOIN %1$I.dim_produto r ON r.produto_sk = f.produto_sk
                JOIN %1$I.dim_loja l ON l.loja_sk = f.loja_sk
            ), diferencas AS (
                (SELECT * FROM esperado EXCEPT ALL SELECT * FROM obtido)
                UNION ALL
                (SELECT * FROM obtido EXCEPT ALL SELECT * FROM esperado)
            ) SELECT EXISTS (SELECT 1 FROM diferencas)
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: itens, medidas ou chaves naturais divergem da origem', esquema;
        END IF;

        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT cliente_id FROM %1$I.dim_cliente
                GROUP BY cliente_id
                HAVING COUNT(*) FILTER (WHERE atual) <> 1
                    OR MIN(validade_inicio) <> '-infinity'::timestamp
            ) OR EXISTS (
                SELECT 1 FROM %1$I.dim_cliente a JOIN %1$I.dim_cliente b
                  ON a.cliente_id = b.cliente_id AND a.cliente_sk < b.cliente_sk
                 AND a.validade_inicio < COALESCE(b.validade_fim, 'infinity'::timestamp)
                 AND b.validade_inicio < COALESCE(a.validade_fim, 'infinity'::timestamp)
            ) OR EXISTS (
                SELECT 1 FROM %1$I.dim_cliente
                WHERE (atual AND validade_fim IS NOT NULL)
                   OR (NOT atual AND (validade_fim IS NULL OR validade_fim <= validade_inicio))
            ) OR EXISTS (
                SELECT 1 FROM (
                    SELECT validade_inicio,
                           LAG(validade_fim) OVER (
                               PARTITION BY cliente_id ORDER BY validade_inicio
                           ) AS fim_anterior,
                           ROW_NUMBER() OVER (
                               PARTITION BY cliente_id ORDER BY validade_inicio
                           ) AS ordem
                    FROM %1$I.dim_cliente
                ) v WHERE ordem > 1 AND fim_anterior IS DISTINCT FROM validade_inicio
            )
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: SCD2 sem versão atual única, com sobreposição ou lacuna', esquema;
        END IF;

        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT c.id,
                       staging.normalizar_texto(p.nome),
                       COALESCE(NULLIF(LOWER(BTRIM(p.email)), ''), 'nao informado'),
                       COALESCE(NULLIF(BTRIM(c.cpf), ''), 'NAO INFORMADO'),
                       staging.normalizar_texto(p.logradouro),
                       staging.normalizar_texto(p.cidade),
                       staging.normalizar_texto(p.uf, 'NI')
                FROM public.cliente c JOIN public.pessoa p ON p.id = c.id
                EXCEPT
                SELECT cliente_id, nome, email, cpf, logradouro, cidade, uf
                FROM %1$I.dim_cliente WHERE atual
            ) OR EXISTS (
                SELECT r.id,
                       staging.normalizar_texto(r.sku, 'SKU-' || r.id),
                       staging.normalizar_texto(r.nome),
                       r.preco, COALESCE(r.ativo, false) FROM public.produto r
                EXCEPT
                SELECT produto_id, sku, nome, preco_atual, ativo FROM %1$I.dim_produto
            ) OR EXISTS (
                SELECT l.id,
                       staging.normalizar_texto(l.nome),
                       staging.normalizar_texto(l.logradouro),
                       staging.normalizar_texto(l.canal) FROM public.loja l
                EXCEPT
                SELECT loja_id, nome, logradouro, canal FROM %1$I.dim_loja
            )
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: dimensão sem cadastro atual ou com atributos divergentes', esquema;
        END IF;

        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT p.data_hora::date FROM public.pedido p
                JOIN public.item_pedido i ON i.pedido_id = p.id
                WHERE staging.normalizar_texto(p.status) <> 'CANCELADO'
                EXCEPT SELECT data FROM %1$I.dim_tempo
            ) OR EXISTS (
                SELECT d::date FROM generate_series(
                    (SELECT MIN(data) FROM %1$I.dim_tempo),
                    (SELECT MAX(data) FROM %1$I.dim_tempo), INTERVAL '1 day'
                ) d
                EXCEPT SELECT data FROM %1$I.dim_tempo
            ) OR EXISTS (
                SELECT 1 FROM %1$I.dim_tempo
                WHERE tempo_sk <> EXTRACT(YEAR FROM data)::integer * 10000
                                  + EXTRACT(MONTH FROM data)::integer * 100
                                  + EXTRACT(DAY FROM data)::integer
                   OR dia <> EXTRACT(DAY FROM data)
                   OR mes <> EXTRACT(MONTH FROM data)
                   OR trimestre <> EXTRACT(QUARTER FROM data)
                   OR semestre <> CASE WHEN EXTRACT(MONTH FROM data) <= 6 THEN 1 ELSE 2 END
                   OR ano <> EXTRACT(YEAR FROM data)
                   OR dia_semana <> EXTRACT(ISODOW FROM data)
            )
        $sql$, esquema) INTO divergente;
        IF divergente THEN
            RAISE EXCEPTION '%: dimensão tempo incompleta ou com calendário incorreto', esquema;
        END IF;

        EXECUTE format(
            'SELECT (SELECT COUNT(*) FROM %1$I.dim_cliente WHERE atual),
                    (SELECT COUNT(*) FROM %1$I.dim_produto),
                    (SELECT COUNT(*) FROM %1$I.dim_loja)', esquema)
          INTO quantidade_clientes, quantidade_produtos, quantidade_lojas;
        RAISE NOTICE '% OK: % itens, quantidade %, bruto %, desconto %, líquido %. Dimensões: % clientes atuais, % produtos, % lojas.',
            esquema, destino.itens, destino.quantidade, destino.bruto, destino.desconto,
            destino.liquido, quantidade_clientes, quantidade_produtos, quantidade_lojas;
    END LOOP;

    IF EXISTS (
        WITH estrela AS (
            SELECT produto_id, sku, nome, categoria_id, categoria, departamento, preco_atual, ativo
            FROM dw_estrela.dim_produto
        ), floco AS (
            SELECT p.produto_id, p.sku, p.nome, c.categoria_id, c.nome, d.nome, p.preco_atual, p.ativo
            FROM dw_floco.dim_produto p
            JOIN dw_floco.dim_categoria c ON c.categoria_sk = p.categoria_sk
            JOIN dw_floco.dim_departamento d ON d.departamento_sk = c.departamento_sk
        ), diferencas AS (
            (SELECT * FROM estrela EXCEPT ALL SELECT * FROM floco)
            UNION ALL (SELECT * FROM floco EXCEPT ALL SELECT * FROM estrela)
        ) SELECT 1 FROM diferencas
    ) OR EXISTS (
        WITH estrela AS (
            SELECT loja_id, nome, logradouro, cidade, uf, canal FROM dw_estrela.dim_loja
        ), floco AS (
            SELECT l.loja_id, l.nome, l.logradouro, c.nome, e.uf, l.canal
            FROM dw_floco.dim_loja l JOIN dw_floco.dim_cidade c ON c.cidade_sk = l.cidade_sk
            JOIN dw_floco.dim_estado e ON e.estado_sk = c.estado_sk
        ), diferencas AS (
            (SELECT * FROM estrela EXCEPT ALL SELECT * FROM floco)
            UNION ALL (SELECT * FROM floco EXCEPT ALL SELECT * FROM estrela)
        ) SELECT 1 FROM diferencas
    ) OR EXISTS (
        WITH diferencas AS (
            (SELECT cliente_id, nome, email, cpf, logradouro, cidade, uf, validade_inicio, validade_fim, atual
             FROM dw_estrela.dim_cliente EXCEPT ALL
             SELECT cliente_id, nome, email, cpf, logradouro, cidade, uf, validade_inicio, validade_fim, atual
             FROM dw_floco.dim_cliente)
            UNION ALL
            (SELECT cliente_id, nome, email, cpf, logradouro, cidade, uf, validade_inicio, validade_fim, atual
             FROM dw_floco.dim_cliente EXCEPT ALL
             SELECT cliente_id, nome, email, cpf, logradouro, cidade, uf, validade_inicio, validade_fim, atual
             FROM dw_estrela.dim_cliente)
        ) SELECT 1 FROM diferencas
    ) OR EXISTS (
        WITH diferencas AS (
            (SELECT * FROM dw_estrela.dim_tempo EXCEPT ALL SELECT * FROM dw_floco.dim_tempo)
            UNION ALL
            (SELECT * FROM dw_floco.dim_tempo EXCEPT ALL SELECT * FROM dw_estrela.dim_tempo)
        ) SELECT 1 FROM diferencas
    ) THEN
        RAISE EXCEPTION 'Os modelos estrela e floco possuem dimensões semanticamente diferentes';
    END IF;

    IF EXISTS (
        WITH estrela AS (
            SELECT f.item_pedido_id, c.cliente_id, c.validade_inicio
            FROM dw_estrela.fato_venda f
            JOIN dw_estrela.dim_cliente c ON c.cliente_sk = f.cliente_sk
        ), floco AS (
            SELECT f.item_pedido_id, c.cliente_id, c.validade_inicio
            FROM dw_floco.fato_venda f
            JOIN dw_floco.dim_cliente c ON c.cliente_sk = f.cliente_sk
        ), diferencas AS (
            (SELECT * FROM estrela EXCEPT ALL SELECT * FROM floco)
            UNION ALL (SELECT * FROM floco EXCEPT ALL SELECT * FROM estrela)
        ) SELECT 1 FROM diferencas
    ) THEN
        RAISE EXCEPTION 'Os fatos dos dois DWs apontam para versões SCD2 diferentes';
    END IF;

    IF EXISTS (
        SELECT r.id, c.id,
               staging.normalizar_texto(c.nome),
               staging.normalizar_texto(c.departamento)
        FROM public.produto r JOIN public.categoria c ON c.id = r.categoria_id
        EXCEPT
        SELECT produto_id, categoria_id, categoria, departamento FROM dw_estrela.dim_produto
    ) OR EXISTS (
        SELECT id,
               staging.normalizar_texto(cidade),
               staging.normalizar_texto(uf, 'NI') FROM public.loja
        EXCEPT SELECT loja_id, cidade, uf FROM dw_estrela.dim_loja
    ) THEN
        RAISE EXCEPTION 'Hierarquias de produto ou geografia da loja divergem da origem';
    END IF;

    IF EXISTS (
        SELECT 1 FROM pg_constraint c
        JOIN pg_namespace n ON n.oid = c.connamespace
        WHERE n.nspname IN ('dw_estrela', 'dw_floco')
          AND c.contype IN ('f', 'c') AND NOT c.convalidated
    ) THEN
        RAISE EXCEPTION 'Há chaves estrangeiras ou CHECKs não validados nos DWs';
    END IF;
    RAISE NOTICE 'Validação concluída: OLTP e os dois DWs reconciliados.';
END
$validacao$;
