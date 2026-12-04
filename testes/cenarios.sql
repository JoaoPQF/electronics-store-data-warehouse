
BEGIN ISOLATION LEVEL REPEATABLE READ;
CREATE TEMP TABLE teste_e2_estado_original (
    esquema text, tabela text, quantidade bigint, assinatura text,
    PRIMARY KEY (esquema, tabela)
) ON COMMIT PRESERVE ROWS;

DO $fotografia$
DECLARE
    tabela record;
    quantidade bigint;
    assinatura text;
BEGIN
    FOR tabela IN
        SELECT schemaname, tablename FROM pg_tables
        WHERE schemaname IN ('dw_estrela', 'dw_floco', 'staging')
           OR (schemaname = 'public' AND tablename IN ('pessoa', 'pedido', 'item_pedido'))
        ORDER BY schemaname, tablename
    LOOP
        EXECUTE format(
            'SELECT COUNT(*), MD5(COALESCE(STRING_AGG(TO_JSONB(t)::text, chr(10)
                     ORDER BY TO_JSONB(t)::text), '''')) FROM %I.%I t',
            tabela.schemaname, tabela.tablename) INTO quantidade, assinatura;
        INSERT INTO teste_e2_estado_original
        VALUES (tabela.schemaname, tabela.tablename, quantidade, assinatura);
    END LOOP;
END
$fotografia$;
COMMIT;

BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT staging.executar_etl('incremental') AS execucao_preparacao;

CREATE TEMP TABLE teste_e2_idempotencia (
    esquema text, tabela text, quantidade bigint, assinatura text
) ON COMMIT DROP;

DO $idempotencia$
DECLARE
    tabela record;
    quantidade bigint;
    assinatura text;
    execucao bigint;
BEGIN
    FOR tabela IN
        SELECT schemaname, tablename FROM pg_tables
        WHERE schemaname IN ('dw_estrela', 'dw_floco')
           OR (schemaname = 'staging' AND tablename = 'estado_item')
        ORDER BY schemaname, tablename
    LOOP
        EXECUTE format(
            'SELECT COUNT(*), MD5(COALESCE(STRING_AGG(TO_JSONB(t)::text, chr(10)
                     ORDER BY TO_JSONB(t)::text), '''')) FROM %I.%I t',
            tabela.schemaname, tabela.tablename) INTO quantidade, assinatura;
        INSERT INTO teste_e2_idempotencia
        VALUES (tabela.schemaname, tabela.tablename, quantidade, assinatura);
    END LOOP;

    execucao := staging.executar_etl('incremental');
    IF EXISTS (
        SELECT 1 FROM staging.execucao_etl WHERE execucao_id = execucao
        AND (inseridos <> 0 OR atualizados <> 0 OR removidos <> 0 OR clientes_versionados <> 0)
    ) THEN
        RAISE EXCEPTION 'Reexecução sem alterações registrou mudanças na auditoria';
    END IF;
    FOR tabela IN SELECT * FROM teste_e2_idempotencia LOOP
        EXECUTE format(
            'SELECT COUNT(*), MD5(COALESCE(STRING_AGG(TO_JSONB(t)::text, chr(10)
                     ORDER BY TO_JSONB(t)::text), '''')) FROM %I.%I t',
            tabela.esquema, tabela.tabela) INTO quantidade, assinatura;
        IF ROW(quantidade, assinatura) IS DISTINCT FROM ROW(tabela.quantidade, tabela.assinatura) THEN
            RAISE EXCEPTION 'Idempotência falhou em %.%', tabela.esquema, tabela.tabela;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: reexecução incremental idempotente, inclusive medidas e chaves dos fatos.';
END
$idempotencia$;

DO $cenarios$
DECLARE
    amostra record;
    outra_cidade record;
    antigo record;
    esquema text;
    pedido_teste bigint;
    item_teste bigint;
    logradouro_novo text;
    inicio_endereco_novo timestamp;
    execucao_reparo bigint;
    divergente boolean;
    tem_outra_cidade boolean;
BEGIN
    SELECT i.id AS item_id, p.id AS pedido_id, p.cliente_id,
           i.quantidade, i.preco_unitario, COALESCE(i.desconto, 0) AS desconto,
           pe.logradouro, pe.cidade, pe.uf
      INTO amostra
      FROM public.item_pedido i JOIN public.pedido p ON p.id = i.pedido_id
      JOIN public.cliente c ON c.id = p.cliente_id
      JOIN public.pessoa pe ON pe.id = c.id
     WHERE p.status <> 'CANCELADO'
     ORDER BY p.id, i.id LIMIT 1;
    IF NOT FOUND THEN
        RAISE NOTICE 'SEM AMOSTRA: base sem item elegível. Idempotência executada; cenários de alteração dispensados.';
        RETURN;
    END IF;

    CREATE TEMP TABLE teste_e2_cliente_original ON COMMIT DROP AS
    SELECT 'dw_estrela'::text AS esquema, c.cliente_sk, c.cliente_id, c.cidade, c.uf,
           (SELECT COUNT(*) FROM dw_estrela.dim_cliente v WHERE v.cliente_id = c.cliente_id) AS versoes
    FROM dw_estrela.dim_cliente c WHERE c.cliente_id = amostra.cliente_id AND c.atual
    UNION ALL
    SELECT 'dw_floco', c.cliente_sk, c.cliente_id, c.cidade, c.uf,
           (SELECT COUNT(*) FROM dw_floco.dim_cliente v WHERE v.cliente_id = c.cliente_id)
    FROM dw_floco.dim_cliente c WHERE c.cliente_id = amostra.cliente_id AND c.atual;

    CREATE TEMP TABLE teste_e2_vinculos ON COMMIT DROP AS
    SELECT 'dw_estrela'::text AS esquema, f.item_pedido_id, f.cliente_sk
    FROM dw_estrela.fato_venda f JOIN dw_estrela.dim_cliente c ON c.cliente_sk = f.cliente_sk
    WHERE c.cliente_id = amostra.cliente_id
    UNION ALL
    SELECT 'dw_floco', f.item_pedido_id, f.cliente_sk
    FROM dw_floco.fato_venda f JOIN dw_floco.dim_cliente c ON c.cliente_sk = f.cliente_sk
    WHERE c.cliente_id = amostra.cliente_id;

    SELECT cidade, uf INTO outra_cidade FROM public.pessoa
    WHERE ROW(staging.normalizar_texto(cidade), staging.normalizar_texto(uf, 'NI'))
          IS DISTINCT FROM
          ROW(staging.normalizar_texto(amostra.cidade), staging.normalizar_texto(amostra.uf, 'NI'))
      AND NULLIF(BTRIM(cidade), '') IS NOT NULL AND NULLIF(BTRIM(uf), '') IS NOT NULL
    ORDER BY id LIMIT 1;
    tem_outra_cidade := FOUND;

    IF tem_outra_cidade THEN
        UPDATE public.pessoa SET cidade = outra_cidade.cidade, uf = outra_cidade.uf,
                                 versao = versao + 1
        WHERE id = amostra.cliente_id;
        PERFORM staging.executar_etl('incremental');

        FOR antigo IN SELECT * FROM teste_e2_cliente_original LOOP
            EXECUTE format($sql$
                SELECT COUNT(*) <> $2 + 1
                    OR COUNT(*) FILTER (WHERE atual) <> 1
                    OR NOT BOOL_OR(atual AND cliente_sk <> $3
                        AND cidade = $4 AND uf = $5)
                FROM %I.dim_cliente WHERE cliente_id = $1
            $sql$, antigo.esquema) INTO divergente
            USING amostra.cliente_id, antigo.versoes, antigo.cliente_sk,
                  staging.normalizar_texto(outra_cidade.cidade), staging.normalizar_texto(outra_cidade.uf, 'NI');
            IF divergente THEN
                RAISE EXCEPTION '%: mudança de cidade não criou exatamente uma versão SCD2', antigo.esquema;
            END IF;
            EXECUTE format($sql$
                SELECT NOT EXISTS (
                    SELECT 1 FROM %1$I.dim_cliente a JOIN %1$I.dim_cliente n
                      ON n.cliente_id = a.cliente_id AND n.atual
                    WHERE a.cliente_sk = $1 AND NOT a.atual
                      AND a.validade_fim = n.validade_inicio AND a.cidade = $2 AND a.uf = $3
                ) OR EXISTS (
                    SELECT 1 FROM teste_e2_vinculos v
                    LEFT JOIN %1$I.fato_venda f ON f.item_pedido_id = v.item_pedido_id
                    JOIN %1$I.dim_cliente n ON n.cliente_id = $5 AND n.atual
                    WHERE v.esquema = $4 AND (f.item_pedido_id IS NULL OR
                        (f.data_hora < n.validade_inicio AND f.cliente_sk <> v.cliente_sk))
                )
            $sql$, antigo.esquema) INTO divergente
            USING antigo.cliente_sk, antigo.cidade, antigo.uf, antigo.esquema, amostra.cliente_id;
            IF divergente THEN
                RAISE EXCEPTION '%: SCD2 alterou a versão antiga ou os vínculos históricos dos fatos', antigo.esquema;
            END IF;
        END LOOP;
        RAISE NOTICE 'OK: cidade real alternativa gerou SCD2 e preservou fatos históricos.';
    ELSE
        RAISE NOTICE 'SEM AMOSTRA SCD2: não existe outra cidade/UF na base para este teste.';
    END IF;

    logradouro_novo := CASE WHEN staging.normalizar_texto(amostra.logradouro) = 'RUA DO TESTE SCD2'
                            THEN 'AVENIDA DO TESTE SCD2' ELSE 'RUA DO TESTE SCD2' END;
    UPDATE public.pessoa SET logradouro = logradouro_novo, versao = versao + 1
    WHERE id = amostra.cliente_id;
    PERFORM staging.executar_etl('incremental');
    SELECT validade_inicio INTO STRICT inicio_endereco_novo FROM dw_estrela.dim_cliente
    WHERE cliente_id = amostra.cliente_id AND atual;
    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            SELECT NOT EXISTS (
                SELECT 1 FROM %1$I.dim_cliente n JOIN %1$I.dim_cliente a
                  ON a.cliente_id = n.cliente_id AND a.validade_fim = n.validade_inicio
                WHERE n.cliente_id = $1 AND n.atual AND n.validade_inicio = $2
                  AND n.logradouro = $3 AND a.logradouro = $4
                  AND (n.cidade, n.uf) = (a.cidade, a.uf)
            )
        $sql$, esquema) INTO divergente
        USING amostra.cliente_id, inicio_endereco_novo, logradouro_novo, staging.normalizar_texto(amostra.logradouro);
        IF divergente THEN
            RAISE EXCEPTION '%: mudar apenas o logradouro não preservou o endereço anterior', esquema;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: mudança apenas de logradouro criou nova vigência nos dois DWs.';

    SELECT LEAST(COALESCE(MIN(id), 0), 0) - 1 INTO pedido_teste FROM public.pedido;
    SELECT LEAST(COALESCE(MIN(id), 0), 0) - 1 INTO item_teste FROM public.item_pedido;
    INSERT INTO public.pedido (id, data_hora, status, cliente_id, loja_id, pagamento_id)
    OVERRIDING SYSTEM VALUE
    SELECT novos.id, novos.data_hora, p.status, p.cliente_id, p.loja_id, NULL
    FROM public.pedido p
    CROSS JOIN LATERAL (VALUES
        (pedido_teste, LEAST(p.data_hora, inicio_endereco_novo - interval '1 microsecond')),
        (pedido_teste - 1, inicio_endereco_novo)
    ) novos(id, data_hora)
    WHERE p.id = amostra.pedido_id;
    INSERT INTO public.item_pedido
        (id, pedido_id, produto_id, quantidade, preco_unitario, desconto, valor_bruto, valor_liquido)
    OVERRIDING SYSTEM VALUE
    SELECT novos.item_id, novos.pedido_id, produto_id, quantidade, preco_unitario,
           COALESCE(desconto, 0), quantidade * preco_unitario,
           quantidade * preco_unitario - COALESCE(desconto, 0)
    FROM public.item_pedido
    CROSS JOIN (VALUES (item_teste, pedido_teste), (item_teste - 1, pedido_teste - 1)) novos(item_id, pedido_id)
    WHERE id = amostra.item_id;
    PERFORM staging.executar_etl('incremental');

    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            SELECT COUNT(*) <> 2 OR NOT BOOL_AND(
                (f.item_pedido_id, f.pedido_id) IN (($1, $2), ($1 - 1, $2 - 1))
                AND c.cliente_id = $3
                AND c.atual = (f.item_pedido_id = $1 - 1)
                AND f.data_hora >= c.validade_inicio
                AND (c.validade_fim IS NULL OR f.data_hora < c.validade_fim)
                AND f.quantidade = $4 AND f.preco_unitario = $5 AND f.desconto = $6
                AND f.valor_bruto = $4 * $5 AND f.valor_liquido = $4 * $5 - $6
            ) FROM %1$I.fato_venda f JOIN %1$I.dim_cliente c USING(cliente_sk)
            WHERE f.item_pedido_id IN ($1, $1 - 1)
        $sql$, esquema) INTO divergente
        USING item_teste, pedido_teste, amostra.cliente_id,
              amostra.quantidade, amostra.preco_unitario, amostra.desconto;
        IF divergente THEN
            RAISE EXCEPTION '%: venda tardia ou venda no início da nova vigência recebeu versão ou medidas incorretas', esquema;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: venda tardia conservou o endereço da compra; venda no início da nova vigência recebeu o endereço novo.';

    -- Simula um fato legado vinculado à versão atual pelo ETL antigo em apenas um dos DWs.
    UPDATE dw_floco.fato_venda f SET cliente_sk = c.cliente_sk
    FROM dw_floco.dim_cliente c
    WHERE f.item_pedido_id = item_teste AND c.cliente_id = amostra.cliente_id AND c.atual;
    execucao_reparo := staging.executar_etl('incremental');
    IF NOT EXISTS (SELECT 1 FROM staging.execucao_etl WHERE execucao_id = execucao_reparo
                   AND atualizados = 1 AND inseridos = 0 AND removidos = 0)
       OR NOT EXISTS (
           SELECT 1 FROM dw_floco.fato_venda f JOIN dw_floco.dim_cliente c USING(cliente_sk)
           WHERE f.item_pedido_id = item_teste AND c.cliente_id = amostra.cliente_id
             AND f.data_hora >= c.validade_inicio AND f.data_hora < c.validade_fim
       ) THEN
        RAISE EXCEPTION 'Reexecução não reparou o vínculo histórico legado com a origem inalterada';
    END IF;
    RAISE NOTICE 'OK: carga incremental reparou o vínculo histórico na primeira reexecução sem alteração na origem.';

    UPDATE public.item_pedido
       SET quantidade = quantidade + 1,
           valor_bruto = (quantidade + 1) * preco_unitario,
           valor_liquido = (quantidade + 1) * preco_unitario - COALESCE(desconto, 0)
     WHERE id = amostra.item_id;
    PERFORM staging.executar_etl('incremental');

    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            SELECT NOT EXISTS (
                SELECT 1 FROM %1$I.fato_venda f JOIN %1$I.dim_cliente c USING(cliente_sk)
                WHERE f.item_pedido_id = $1 AND f.quantidade = $3 + 1
                  AND f.valor_bruto = ($3 + 1) * $4
                  AND f.valor_liquido = ($3 + 1) * $4 - $5
                  AND c.cliente_id = $2 AND f.data_hora >= c.validade_inicio
                  AND (c.validade_fim IS NULL OR f.data_hora < c.validade_fim)
            )
        $sql$, esquema) INTO divergente
        USING amostra.item_id, amostra.cliente_id, amostra.quantidade, amostra.preco_unitario, amostra.desconto;
        IF divergente THEN
            RAISE EXCEPTION '%: alteração do item não atualizou medidas preservando o cliente histórico', esquema;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: alteração incremental atualizou as medidas do item existente.';

    UPDATE public.pedido SET status = 'CANCELADO' WHERE id = amostra.pedido_id;
    PERFORM staging.executar_etl('incremental');
    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format(
            'SELECT EXISTS (SELECT 1 FROM %1$I.fato_venda WHERE pedido_id = $1)
                 OR NOT EXISTS (SELECT 1 FROM %1$I.fato_venda WHERE item_pedido_id = $2)', esquema)
          INTO divergente USING amostra.pedido_id, item_teste;
        IF divergente THEN
            RAISE EXCEPTION '%: cancelamento não removeu somente os fatos do pedido cancelado', esquema;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: cancelamento retirou todos os itens do pedido dos dois DWs.';

    DELETE FROM public.item_pedido WHERE id = item_teste;
    DELETE FROM public.pedido WHERE id = pedido_teste;
    PERFORM staging.executar_etl('incremental');
    IF EXISTS (SELECT 1 FROM dw_estrela.fato_venda WHERE item_pedido_id = item_teste)
       OR EXISTS (SELECT 1 FROM dw_floco.fato_venda WHERE item_pedido_id = item_teste)
       OR EXISTS (SELECT 1 FROM staging.estado_item WHERE item_pedido_id = item_teste) THEN
        RAISE EXCEPTION 'Exclusão na origem deixou fato ou assinatura incremental residual';
    END IF;
    RAISE NOTICE 'OK: exclusão física na origem foi reconciliada.';
END
$cenarios$;

ROLLBACK;

DO $restauracao$
DECLARE
    tabela record;
    quantidade bigint;
    assinatura text;
BEGIN
    FOR tabela IN SELECT * FROM teste_e2_estado_original LOOP
        EXECUTE format(
            'SELECT COUNT(*), MD5(COALESCE(STRING_AGG(TO_JSONB(t)::text, chr(10)
                     ORDER BY TO_JSONB(t)::text), '''')) FROM %I.%I t',
            tabela.esquema, tabela.tabela) INTO quantidade, assinatura;
        IF ROW(quantidade, assinatura) IS DISTINCT FROM ROW(tabela.quantidade, tabela.assinatura) THEN
            RAISE EXCEPTION 'Restauração divergiu em %.%', tabela.esquema, tabela.tabela;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: ROLLBACK restaurou integralmente o conteúdo das tabelas OLTP, staging e DW verificadas.';
END
$restauracao$;
DROP TABLE teste_e2_estado_original;

-- Execute após a carga inicial. As alterações dos cadastros são revertidas no final.
BEGIN ISOLATION LEVEL REPEATABLE READ;

DO $teste$
DECLARE
    amostra record;
    email_teste text;
    cidade_equivalente text := 'Sao Jose';
    esquema text;
    confere boolean;
    execucao bigint;
BEGIN
    IF staging.normalizar_texto(E'\t  São  José dos Pinhais \n') <> 'SAO JOSE DOS PINHAIS'
       OR staging.normalizar_texto('ÁÀÂÃ ÉÊ Í ÓÔÕ ÚÜ Ç') <> 'AAAA EE I OOO UU C'
       OR staging.normalizar_texto(E'\t\n', 'NI') <> 'NI'
       OR staging.normalizar_texto(NULL) <> 'NAO INFORMADO' THEN
        RAISE EXCEPTION 'Acentos, espaços ou valores ausentes foram normalizados incorretamente';
    END IF;
    IF getdatabaseencoding() = 'UTF8' THEN
        cidade_equivalente := normalize('São José', NFD);
        IF staging.normalizar_texto(normalize('Conceição', NFD)) <> 'CONCEICAO' THEN
            RAISE EXCEPTION 'A grafia decomposta de Conceição divergiu da forma composta';
        END IF;
    END IF;

    SELECT pe.cliente_id, pe.loja_id, pr.id AS produto_id, pr.categoria_id, c.cpf
    INTO amostra
    FROM public.pedido pe JOIN public.item_pedido i ON i.pedido_id = pe.id
    JOIN public.produto pr ON pr.id = i.produto_id
    JOIN public.cliente c ON c.id = pe.cliente_id
    WHERE staging.normalizar_texto(pe.status) <> 'CANCELADO'
    ORDER BY i.id LIMIT 1;
    IF NOT FOUND THEN
        RAISE NOTICE 'Sem item elegível para o cenário de acentos nos cadastros.';
        RETURN;
    END IF;

    email_teste := 'teste.ação.' || amostra.cliente_id || '@example.invalid';
    UPDATE public.pessoa SET nome = '  João  Luís  ', logradouro = 'Rua da Conceição',
        cidade = 'São José', email = '  ' || replace(email_teste, 'teste', 'TESTE') || '  '
    WHERE id = amostra.cliente_id;
    UPDATE public.categoria SET nome = 'Áudio técnico', departamento = 'Eletrônicos de precisão'
    WHERE id = amostra.categoria_id;
    UPDATE public.loja SET cidade = cidade_equivalente WHERE id = amostra.loja_id;
    PERFORM staging.executar_etl('incremental');

    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            SELECT EXISTS (
                SELECT 1 FROM %I.dim_cliente WHERE atual AND cliente_id = $1
                  AND (nome, logradouro, cidade, email, cpf) = ('JOAO LUIS', 'RUA DA CONCEICAO', 'SAO JOSE', $2, $3)
            )
        $sql$, esquema) INTO confere USING amostra.cliente_id, email_teste, btrim(amostra.cpf);
        IF NOT confere THEN
            RAISE EXCEPTION '%: nome/endereço, e-mail ou CPF divergiu da regra de carga', esquema;
        END IF;
    END LOOP;
    IF NOT EXISTS (
        SELECT 1 FROM dw_estrela.dim_produto WHERE produto_id = amostra.produto_id
          AND (categoria, departamento) = ('AUDIO TECNICO', 'ELETRONICOS DE PRECISAO')
    ) OR NOT EXISTS (
        SELECT 1 FROM dw_floco.dim_produto p JOIN dw_floco.dim_categoria c USING (categoria_sk)
        JOIN dw_floco.dim_departamento d USING (departamento_sk)
        WHERE p.produto_id = amostra.produto_id AND (c.nome, d.nome) = ('AUDIO TECNICO', 'ELETRONICOS DE PRECISAO')
    ) OR NOT EXISTS (
        SELECT 1 FROM dw_estrela.dim_loja WHERE loja_id = amostra.loja_id AND cidade = 'SAO JOSE'
    ) OR NOT EXISTS (
        SELECT 1 FROM dw_floco.dim_loja JOIN dw_floco.dim_cidade c USING (cidade_sk)
        WHERE loja_id = amostra.loja_id AND c.nome = 'SAO JOSE'
    ) THEN
        RAISE EXCEPTION 'Acentos divergiram nas hierarquias analíticas de produto ou de loja';
    END IF;

    UPDATE public.pessoa SET cidade = cidade_equivalente WHERE id = amostra.cliente_id;
    execucao := staging.executar_etl('incremental');
    IF (SELECT clientes_versionados FROM staging.execucao_etl WHERE execucao_id = execucao) <> 0 THEN
        RAISE EXCEPTION 'A grafia equivalente criou uma versão SCD2';
    END IF;
    RAISE NOTICE 'OK: dados acentuados chegam aos dois modelos e grafias equivalentes preservam o histórico.';
END
$teste$;

ROLLBACK;
