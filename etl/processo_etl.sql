CREATE OR REPLACE FUNCTION staging.executar_etl(p_modo text DEFAULT 'incremental')
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE
    v_execucao bigint;
    v_instante timestamp;
    v_esquema text;
    v_versoes bigint;
    v_antes bigint;
    v_inseridos bigint;
    v_atualizados bigint;
    v_removidos bigint;
BEGIN
    IF p_modo NOT IN ('inicial', 'incremental') OR p_modo IS NULL THEN
        RAISE EXCEPTION 'Modo invalido. Use inicial ou incremental.';
    END IF;
    IF current_setting('transaction_isolation') NOT IN ('repeatable read', 'serializable') THEN
        RAISE EXCEPTION 'Abra BEGIN ISOLATION LEVEL REPEATABLE READ antes de executar o ETL.';
    END IF;
    PERFORM pg_advisory_xact_lock(207026, 2);
    v_instante := clock_timestamp() AT TIME ZONE 'America/Sao_Paulo';
    SELECT count(*) INTO v_antes FROM dw_estrela.fato_venda;
    INSERT INTO staging.execucao_etl(inicio, modo, fatos_antes)
    VALUES (v_instante, p_modo, v_antes) RETURNING execucao_id INTO v_execucao;

    TRUNCATE staging.cliente, staging.produto, staging.loja,
             staging.item, staging.item_alterado;

    INSERT INTO staging.cliente
    SELECT c.id, staging.normalizar_texto(p.nome),
           lower(COALESCE(NULLIF(btrim(p.email), ''), 'nao informado')),
           COALESCE(NULLIF(btrim(c.cpf), ''), 'NAO INFORMADO'),
           staging.normalizar_texto(p.logradouro), staging.normalizar_texto(p.cidade),
           staging.normalizar_texto(p.uf, 'NI')
      FROM public.cliente c JOIN public.pessoa p ON p.id = c.id;

    INSERT INTO staging.produto
    SELECT p.id, staging.normalizar_texto(p.sku, 'SKU-' || p.id),
           staging.normalizar_texto(p.nome), p.categoria_id,
           staging.normalizar_texto(c.nome), staging.normalizar_texto(c.departamento),
           p.preco, COALESCE(p.ativo, false)
      FROM public.produto p JOIN public.categoria c ON c.id = p.categoria_id;

    INSERT INTO staging.loja
    SELECT id, staging.normalizar_texto(nome), staging.normalizar_texto(logradouro),
           staging.normalizar_texto(cidade), staging.normalizar_texto(uf, 'NI'),
           staging.normalizar_texto(canal)
      FROM public.loja;

    INSERT INTO staging.item
    SELECT i.id, p.id, p.cliente_id, i.produto_id, p.loja_id,
           p.data_hora, staging.normalizar_texto(p.status),
           i.quantidade, i.preco_unitario,
           round(i.quantidade * i.preco_unitario, 2), COALESCE(i.desconto, 0),
           round(i.quantidade * i.preco_unitario - COALESCE(i.desconto, 0), 2),
           md5(jsonb_build_array(p.id, p.cliente_id, i.produto_id, p.loja_id,
               p.data_hora, staging.normalizar_texto(p.status),
               i.quantidade, i.preco_unitario, COALESCE(i.desconto, 0))::text)
      FROM public.item_pedido i JOIN public.pedido p ON p.id = i.pedido_id;

    IF (SELECT count(*) FROM staging.cliente) <> (SELECT count(*) FROM public.cliente)
       OR (SELECT count(*) FROM staging.produto) <> (SELECT count(*) FROM public.produto)
       OR (SELECT count(*) FROM staging.item) <> (SELECT count(*) FROM public.item_pedido)
       OR EXISTS (
           SELECT 1 FROM staging.item i
           LEFT JOIN staging.cliente c USING(cliente_id)
           LEFT JOIN staging.produto p USING(produto_id)
           LEFT JOIN staging.loja l USING(loja_id)
           WHERE c.cliente_id IS NULL OR p.produto_id IS NULL OR l.loja_id IS NULL
       ) THEN
        RAISE EXCEPTION 'Origem com relacionamento ausente. Nenhum resultado desta carga sera confirmado.';
    END IF;

    v_versoes := staging.carregar_clientes_scd2(v_instante);

    FOREACH v_esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            INSERT INTO %I.dim_tempo
                (tempo_sk, data, dia, mes, trimestre, semestre, ano, dia_semana, nome_dia)
            SELECT to_char(d, 'YYYYMMDD')::integer, d::date,
                   extract(day FROM d)::smallint, extract(month FROM d)::smallint,
                   extract(quarter FROM d)::smallint,
                   CASE WHEN extract(month FROM d) <= 6 THEN 1 ELSE 2 END,
                   extract(year FROM d)::integer, extract(isodow FROM d)::smallint,
                   (ARRAY['SEGUNDA-FEIRA','TERCA-FEIRA','QUARTA-FEIRA','QUINTA-FEIRA',
                          'SEXTA-FEIRA','SABADO','DOMINGO'])[extract(isodow FROM d)::integer]
              FROM generate_series(
                  (SELECT date_trunc('year', min(data_hora)) FROM staging.item),
                  (SELECT date_trunc('year', max(data_hora)) + interval '1 year - 1 day' FROM staging.item),
                  interval '1 day') d
            ON CONFLICT (tempo_sk) DO NOTHING
        $sql$, v_esquema);
    END LOOP;

    INSERT INTO dw_estrela.dim_produto
        (produto_id, sku, nome, categoria_id, categoria, departamento, preco_atual, ativo)
    SELECT produto_id, sku, nome, categoria_id, categoria, departamento, preco_atual, ativo
      FROM staging.produto
    ON CONFLICT (produto_id) DO UPDATE SET
        sku = EXCLUDED.sku, nome = EXCLUDED.nome, categoria_id = EXCLUDED.categoria_id,
        categoria = EXCLUDED.categoria, departamento = EXCLUDED.departamento,
        preco_atual = EXCLUDED.preco_atual, ativo = EXCLUDED.ativo
    WHERE (dim_produto.sku, dim_produto.nome, dim_produto.categoria_id, dim_produto.categoria,
           dim_produto.departamento, dim_produto.preco_atual, dim_produto.ativo)
          IS DISTINCT FROM (EXCLUDED.sku, EXCLUDED.nome, EXCLUDED.categoria_id, EXCLUDED.categoria,
           EXCLUDED.departamento, EXCLUDED.preco_atual, EXCLUDED.ativo);

    INSERT INTO dw_estrela.dim_loja(loja_id, nome, logradouro, cidade, uf, canal)
    SELECT loja_id, nome, logradouro, cidade, uf, canal FROM staging.loja
    ON CONFLICT (loja_id) DO UPDATE SET
        nome = EXCLUDED.nome, logradouro = EXCLUDED.logradouro, cidade = EXCLUDED.cidade,
        uf = EXCLUDED.uf, canal = EXCLUDED.canal
    WHERE (dim_loja.nome, dim_loja.logradouro, dim_loja.cidade, dim_loja.uf, dim_loja.canal)
          IS DISTINCT FROM (EXCLUDED.nome, EXCLUDED.logradouro, EXCLUDED.cidade, EXCLUDED.uf, EXCLUDED.canal);

    INSERT INTO dw_floco.dim_departamento(nome)
    SELECT DISTINCT departamento FROM staging.produto
    ON CONFLICT (nome) DO NOTHING;

    INSERT INTO dw_floco.dim_categoria(categoria_id, nome, departamento_sk)
    SELECT DISTINCT p.categoria_id, p.categoria, d.departamento_sk
      FROM staging.produto p JOIN dw_floco.dim_departamento d ON d.nome = p.departamento
    ON CONFLICT (categoria_id) DO UPDATE SET
        nome = EXCLUDED.nome, departamento_sk = EXCLUDED.departamento_sk
    WHERE (dim_categoria.nome, dim_categoria.departamento_sk)
          IS DISTINCT FROM (EXCLUDED.nome, EXCLUDED.departamento_sk);

    INSERT INTO dw_floco.dim_produto(produto_id, sku, nome, categoria_sk, preco_atual, ativo)
    SELECT p.produto_id, p.sku, p.nome, c.categoria_sk, p.preco_atual, p.ativo
      FROM staging.produto p JOIN dw_floco.dim_categoria c USING(categoria_id)
    ON CONFLICT (produto_id) DO UPDATE SET
        sku = EXCLUDED.sku, nome = EXCLUDED.nome, categoria_sk = EXCLUDED.categoria_sk,
        preco_atual = EXCLUDED.preco_atual, ativo = EXCLUDED.ativo
    WHERE (dim_produto.sku, dim_produto.nome, dim_produto.categoria_sk, dim_produto.preco_atual, dim_produto.ativo)
          IS DISTINCT FROM (EXCLUDED.sku, EXCLUDED.nome, EXCLUDED.categoria_sk, EXCLUDED.preco_atual, EXCLUDED.ativo);

    INSERT INTO dw_floco.dim_estado(uf)
    SELECT DISTINCT uf FROM staging.loja ON CONFLICT (uf) DO NOTHING;
    INSERT INTO dw_floco.dim_cidade(nome, estado_sk)
    SELECT DISTINCT l.cidade, e.estado_sk
      FROM staging.loja l JOIN dw_floco.dim_estado e USING(uf)
    ON CONFLICT (nome, estado_sk) DO NOTHING;
    INSERT INTO dw_floco.dim_loja(loja_id, nome, logradouro, cidade_sk, canal)
    SELECT l.loja_id, l.nome, l.logradouro, c.cidade_sk, l.canal
      FROM staging.loja l JOIN dw_floco.dim_estado e USING(uf)
      JOIN dw_floco.dim_cidade c ON c.nome = l.cidade AND c.estado_sk = e.estado_sk
    ON CONFLICT (loja_id) DO UPDATE SET
        nome = EXCLUDED.nome, logradouro = EXCLUDED.logradouro,
        cidade_sk = EXCLUDED.cidade_sk, canal = EXCLUDED.canal
    WHERE (dim_loja.nome, dim_loja.logradouro, dim_loja.cidade_sk, dim_loja.canal)
          IS DISTINCT FROM (EXCLUDED.nome, EXCLUDED.logradouro, EXCLUDED.cidade_sk, EXCLUDED.canal);

    INSERT INTO staging.item_alterado
    SELECT i.item_pedido_id FROM staging.item i
    LEFT JOIN staging.estado_item e USING(item_pedido_id)
    WHERE i.status_pedido <> 'CANCELADO' AND e.assinatura IS DISTINCT FROM i.assinatura;

    -- Uma venda antiga pode ter sido carregada com a versão atual do cliente.
    -- A assinatura dos dados de origem não detecta esse vínculo incorreto.
    FOREACH v_esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            INSERT INTO staging.item_alterado
            SELECT i.item_pedido_id FROM staging.item i
            WHERE i.status_pedido <> 'CANCELADO' AND NOT EXISTS (
                SELECT 1 FROM %1$I.fato_venda f
                JOIN %1$I.dim_cliente c ON c.cliente_sk = f.cliente_sk
                WHERE f.item_pedido_id = i.item_pedido_id AND c.cliente_id = i.cliente_id
                  AND i.data_hora >= c.validade_inicio
                  AND (c.validade_fim IS NULL OR i.data_hora < c.validade_fim)
            )
            ON CONFLICT (item_pedido_id) DO NOTHING
        $sql$, v_esquema);
    END LOOP;

    SELECT count(*) FILTER (WHERE f.item_pedido_id IS NULL),
           count(*) FILTER (WHERE f.item_pedido_id IS NOT NULL)
      INTO v_inseridos, v_atualizados
      FROM staging.item_alterado a LEFT JOIN dw_estrela.fato_venda f USING(item_pedido_id);
    SELECT count(*) INTO v_removidos FROM dw_estrela.fato_venda f
     WHERE NOT EXISTS (SELECT 1 FROM staging.item i
                       WHERE i.item_pedido_id = f.item_pedido_id AND i.status_pedido <> 'CANCELADO');

    FOREACH v_esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            DELETE FROM %I.fato_venda f
             WHERE NOT EXISTS (SELECT 1 FROM staging.item i
                               WHERE i.item_pedido_id = f.item_pedido_id AND i.status_pedido <> 'CANCELADO')
        $sql$, v_esquema);

        EXECUTE format($sql$
            INSERT INTO %1$I.fato_venda AS destino
                (item_pedido_id, pedido_id, tempo_sk, cliente_sk, produto_sk, loja_sk,
                 data_hora, status_pedido, quantidade, preco_unitario, valor_bruto,
                 desconto, valor_liquido, assinatura_origem, carregado_em, atualizado_em)
            SELECT i.item_pedido_id, i.pedido_id, to_char(i.data_hora, 'YYYYMMDD')::integer,
                   c.cliente_sk, p.produto_sk, l.loja_sk, i.data_hora, i.status_pedido,
                   i.quantidade, i.preco_unitario, i.valor_bruto, i.desconto, i.valor_liquido,
                   i.assinatura, $1, $1
              FROM staging.item i JOIN staging.item_alterado a USING(item_pedido_id)
              JOIN %1$I.dim_cliente c ON c.cliente_id = i.cliente_id
               AND i.data_hora >= c.validade_inicio
               AND (c.validade_fim IS NULL OR i.data_hora < c.validade_fim)
              JOIN %1$I.dim_produto p USING(produto_id)
              JOIN %1$I.dim_loja l USING(loja_id)
            ON CONFLICT (item_pedido_id) DO UPDATE SET
                pedido_id = EXCLUDED.pedido_id, tempo_sk = EXCLUDED.tempo_sk,
                cliente_sk = EXCLUDED.cliente_sk, produto_sk = EXCLUDED.produto_sk,
                loja_sk = EXCLUDED.loja_sk, data_hora = EXCLUDED.data_hora,
                status_pedido = EXCLUDED.status_pedido, quantidade = EXCLUDED.quantidade,
                preco_unitario = EXCLUDED.preco_unitario, valor_bruto = EXCLUDED.valor_bruto,
                desconto = EXCLUDED.desconto, valor_liquido = EXCLUDED.valor_liquido,
                assinatura_origem = EXCLUDED.assinatura_origem, atualizado_em = EXCLUDED.atualizado_em
            WHERE (destino.assinatura_origem, destino.cliente_sk)
                  IS DISTINCT FROM (EXCLUDED.assinatura_origem, EXCLUDED.cliente_sk)
        $sql$, v_esquema) USING v_instante;
    END LOOP;

    DELETE FROM staging.estado_item e
     WHERE NOT EXISTS (SELECT 1 FROM staging.item i
                       WHERE i.item_pedido_id = e.item_pedido_id AND i.status_pedido <> 'CANCELADO');
    INSERT INTO staging.estado_item(item_pedido_id, assinatura)
    SELECT i.item_pedido_id, i.assinatura FROM staging.item i
    JOIN staging.item_alterado a USING(item_pedido_id)
    ON CONFLICT (item_pedido_id) DO UPDATE SET assinatura = EXCLUDED.assinatura;

    IF (SELECT count(*) FROM dw_estrela.fato_venda) <>
       (SELECT count(*) FROM staging.item WHERE status_pedido <> 'CANCELADO')
       OR (SELECT count(*) FROM dw_floco.fato_venda) <> (SELECT count(*) FROM dw_estrela.fato_venda) THEN
        RAISE EXCEPTION 'Contagem da carga divergiu. Transacao sera revertida.';
    END IF;
    UPDATE staging.execucao_etl SET
        fim = clock_timestamp() AT TIME ZONE 'America/Sao_Paulo',
        pedidos_origem = (SELECT count(*) FROM public.pedido),
        itens_origem = (SELECT count(*) FROM staging.item),
        itens_elegiveis = (SELECT count(*) FROM staging.item WHERE status_pedido <> 'CANCELADO'),
        fatos_depois = (SELECT count(*) FROM dw_estrela.fato_venda),
        inseridos = v_inseridos, atualizados = v_atualizados, removidos = v_removidos,
        clientes_versionados = v_versoes
    WHERE execucao_id = v_execucao;
    RETURN v_execucao;
END;
$$;
