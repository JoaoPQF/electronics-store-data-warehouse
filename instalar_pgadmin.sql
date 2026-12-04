BEGIN ISOLATION LEVEL REPEATABLE READ;
CREATE SCHEMA IF NOT EXISTS dw_estrela;

CREATE TABLE IF NOT EXISTS dw_estrela.dim_tempo (
    tempo_sk integer PRIMARY KEY,
    data date NOT NULL UNIQUE,
    dia smallint NOT NULL,
    mes smallint NOT NULL,
    trimestre smallint NOT NULL,
    semestre smallint NOT NULL,
    ano integer NOT NULL,
    dia_semana smallint NOT NULL,
    nome_dia text NOT NULL,
    CONSTRAINT ck_dim_tempo_calendario CHECK (
        tempo_sk = ano * 10000 + mes * 100 + dia
        AND dia = EXTRACT(DAY FROM data)
        AND mes = EXTRACT(MONTH FROM data)
        AND trimestre = EXTRACT(QUARTER FROM data)
        AND semestre = CASE WHEN mes <= 6 THEN 1 ELSE 2 END
        AND ano = EXTRACT(YEAR FROM data)
        AND dia_semana = EXTRACT(ISODOW FROM data)
        AND dia_semana BETWEEN 1 AND 7
    )
);

CREATE TABLE IF NOT EXISTS dw_estrela.dim_cliente (
    cliente_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cliente_id bigint NOT NULL,
    nome text NOT NULL,
    email text NOT NULL,
    cpf text NOT NULL,
    logradouro text NOT NULL,
    cidade text NOT NULL,
    uf text NOT NULL,
    validade_inicio timestamp NOT NULL DEFAULT '-infinity',
    validade_fim timestamp,
    atual boolean NOT NULL,
    CONSTRAINT uq_dim_cliente_versao UNIQUE (cliente_id, validade_inicio),
    CONSTRAINT ck_dim_cliente_validade CHECK (
        (atual AND validade_fim IS NULL)
        OR (
            NOT atual
            AND validade_fim IS NOT NULL
            AND validade_fim > validade_inicio
        )
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_dim_cliente_atual
    ON dw_estrela.dim_cliente (cliente_id) WHERE atual;

CREATE TABLE IF NOT EXISTS dw_estrela.dim_produto (
    produto_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    produto_id bigint NOT NULL UNIQUE,
    sku text NOT NULL,
    nome text NOT NULL,
    categoria_id bigint NOT NULL,
    categoria text NOT NULL,
    departamento text NOT NULL,
    preco_atual numeric(18, 2) NOT NULL,
    ativo boolean NOT NULL
);

CREATE TABLE IF NOT EXISTS dw_estrela.dim_loja (
    loja_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    loja_id bigint NOT NULL UNIQUE,
    nome text NOT NULL,
    logradouro text NOT NULL,
    cidade text NOT NULL,
    uf text NOT NULL,
    canal text NOT NULL
);

CREATE TABLE IF NOT EXISTS dw_estrela.fato_venda (
    venda_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_pedido_id bigint NOT NULL UNIQUE,
    pedido_id bigint NOT NULL,
    tempo_sk integer NOT NULL REFERENCES dw_estrela.dim_tempo (tempo_sk),
    cliente_sk bigint NOT NULL REFERENCES dw_estrela.dim_cliente (cliente_sk),
    produto_sk bigint NOT NULL REFERENCES dw_estrela.dim_produto (produto_sk),
    loja_sk bigint NOT NULL REFERENCES dw_estrela.dim_loja (loja_sk),
    data_hora timestamp NOT NULL,
    status_pedido text NOT NULL,
    quantidade integer NOT NULL,
    preco_unitario numeric(18, 2) NOT NULL,
    valor_bruto numeric(18, 2) NOT NULL,
    desconto numeric(18, 2) NOT NULL,
    valor_liquido numeric(18, 2) NOT NULL,
    assinatura_origem text NOT NULL,
    carregado_em timestamp NOT NULL,
    atualizado_em timestamp NOT NULL,
    CONSTRAINT ck_fato_venda_valores CHECK (
        quantidade > 0
        AND preco_unitario > 0
        AND desconto >= 0
        AND desconto <= valor_bruto
        AND valor_bruto = quantidade * preco_unitario
        AND valor_liquido = valor_bruto - desconto
    )
);

CREATE INDEX IF NOT EXISTS ix_fato_venda_tempo
    ON dw_estrela.fato_venda (tempo_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_cliente
    ON dw_estrela.fato_venda (cliente_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_produto
    ON dw_estrela.fato_venda (produto_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_loja
    ON dw_estrela.fato_venda (loja_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_pedido
    ON dw_estrela.fato_venda (pedido_id);
CREATE SCHEMA IF NOT EXISTS dw_floco;

CREATE TABLE IF NOT EXISTS dw_floco.dim_tempo (
    tempo_sk integer PRIMARY KEY,
    data date NOT NULL UNIQUE,
    dia smallint NOT NULL,
    mes smallint NOT NULL,
    trimestre smallint NOT NULL,
    semestre smallint NOT NULL,
    ano integer NOT NULL,
    dia_semana smallint NOT NULL,
    nome_dia text NOT NULL,
    CONSTRAINT ck_dim_tempo_calendario CHECK (
        tempo_sk = ano * 10000 + mes * 100 + dia
        AND dia = EXTRACT(DAY FROM data)
        AND mes = EXTRACT(MONTH FROM data)
        AND trimestre = EXTRACT(QUARTER FROM data)
        AND semestre = CASE WHEN mes <= 6 THEN 1 ELSE 2 END
        AND ano = EXTRACT(YEAR FROM data)
        AND dia_semana = EXTRACT(ISODOW FROM data)
        AND dia_semana BETWEEN 1 AND 7
    )
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_cliente (
    cliente_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cliente_id bigint NOT NULL,
    nome text NOT NULL,
    email text NOT NULL,
    cpf text NOT NULL,
    logradouro text NOT NULL,
    cidade text NOT NULL,
    uf text NOT NULL,
    validade_inicio timestamp NOT NULL DEFAULT '-infinity',
    validade_fim timestamp,
    atual boolean NOT NULL,
    CONSTRAINT uq_dim_cliente_versao UNIQUE (cliente_id, validade_inicio),
    CONSTRAINT ck_dim_cliente_validade CHECK (
        (atual AND validade_fim IS NULL)
        OR (
            NOT atual
            AND validade_fim IS NOT NULL
            AND validade_fim > validade_inicio
        )
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_dim_cliente_atual
    ON dw_floco.dim_cliente (cliente_id) WHERE atual;

CREATE TABLE IF NOT EXISTS dw_floco.dim_departamento (
    departamento_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome text NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_categoria (
    categoria_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    categoria_id bigint NOT NULL UNIQUE,
    nome text NOT NULL,
    departamento_sk bigint NOT NULL
        REFERENCES dw_floco.dim_departamento (departamento_sk)
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_produto (
    produto_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    produto_id bigint NOT NULL UNIQUE,
    sku text NOT NULL,
    nome text NOT NULL,
    categoria_sk bigint NOT NULL REFERENCES dw_floco.dim_categoria (categoria_sk),
    preco_atual numeric(18, 2) NOT NULL,
    ativo boolean NOT NULL
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_estado (
    estado_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uf text NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_cidade (
    cidade_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome text NOT NULL,
    estado_sk bigint NOT NULL REFERENCES dw_floco.dim_estado (estado_sk),
    CONSTRAINT uq_dim_cidade_nome_estado UNIQUE (nome, estado_sk)
);

CREATE TABLE IF NOT EXISTS dw_floco.dim_loja (
    loja_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    loja_id bigint NOT NULL UNIQUE,
    nome text NOT NULL,
    logradouro text NOT NULL,
    cidade_sk bigint NOT NULL REFERENCES dw_floco.dim_cidade (cidade_sk),
    canal text NOT NULL
);

CREATE TABLE IF NOT EXISTS dw_floco.fato_venda (
    venda_sk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_pedido_id bigint NOT NULL UNIQUE,
    pedido_id bigint NOT NULL,
    tempo_sk integer NOT NULL REFERENCES dw_floco.dim_tempo (tempo_sk),
    cliente_sk bigint NOT NULL REFERENCES dw_floco.dim_cliente (cliente_sk),
    produto_sk bigint NOT NULL REFERENCES dw_floco.dim_produto (produto_sk),
    loja_sk bigint NOT NULL REFERENCES dw_floco.dim_loja (loja_sk),
    data_hora timestamp NOT NULL,
    status_pedido text NOT NULL,
    quantidade integer NOT NULL,
    preco_unitario numeric(18, 2) NOT NULL,
    valor_bruto numeric(18, 2) NOT NULL,
    desconto numeric(18, 2) NOT NULL,
    valor_liquido numeric(18, 2) NOT NULL,
    assinatura_origem text NOT NULL,
    carregado_em timestamp NOT NULL,
    atualizado_em timestamp NOT NULL,
    CONSTRAINT ck_fato_venda_valores CHECK (
        quantidade > 0
        AND preco_unitario > 0
        AND desconto >= 0
        AND desconto <= valor_bruto
        AND valor_bruto = quantidade * preco_unitario
        AND valor_liquido = valor_bruto - desconto
    )
);

CREATE INDEX IF NOT EXISTS ix_dim_categoria_departamento
    ON dw_floco.dim_categoria (departamento_sk);
CREATE INDEX IF NOT EXISTS ix_dim_produto_categoria
    ON dw_floco.dim_produto (categoria_sk);
CREATE INDEX IF NOT EXISTS ix_dim_cidade_estado
    ON dw_floco.dim_cidade (estado_sk);
CREATE INDEX IF NOT EXISTS ix_dim_loja_cidade
    ON dw_floco.dim_loja (cidade_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_tempo
    ON dw_floco.fato_venda (tempo_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_cliente
    ON dw_floco.fato_venda (cliente_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_produto
    ON dw_floco.fato_venda (produto_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_loja
    ON dw_floco.fato_venda (loja_sk);
CREATE INDEX IF NOT EXISTS ix_fato_venda_pedido
    ON dw_floco.fato_venda (pedido_id);
CREATE SCHEMA IF NOT EXISTS staging;

CREATE OR REPLACE FUNCTION staging.normalizar_texto(valor text, padrao text DEFAULT 'NAO INFORMADO')
RETURNS text LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE AS $$
DECLARE
    texto text;
BEGIN
    -- Em UTF8, NFD separa a letra e a marca de acento tanto para "ã" quanto para "a" + til.
    -- WIN1252 e LATIN1 só representam a grafia composta dos acentos portugueses.
    IF getdatabaseencoding() = 'UTF8' THEN
        texto := normalize(regexp_replace(normalize(valor, NFD) COLLATE "C",
                                         $marcas$[\u0300-\u036F]$marcas$, '', 'g'), NFC);
    ELSE
        texto := translate(valor,
            'ÀÁÂÃÄÇÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜàáâãäçèéêëìíîïòóôõöùúûü',
            'AAAAACEEEEIIIIOOOOOUUUUaaaaaceeeeiiiiooooouuuu');
    END IF;
    RETURN COALESCE(NULLIF(btrim(upper(regexp_replace(texto COLLATE "C", '\s+', ' ', 'g'))), ''), padrao);
END;
$$;

-- Ao reinstalar sobre um DW anterior, preserve as chaves e datas do histórico SCD2.
-- Na hierarquia do floco, reúna grafias equivalentes antes de retirar a grafia antiga.
DO $normalizar_legado$
DECLARE
    esquema text;
BEGIN
    PERFORM pg_advisory_xact_lock(207026, 2);
    FOREACH esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        IF to_regclass(esquema || '.dim_cliente') IS NOT NULL THEN
            EXECUTE format($sql$
                UPDATE %I.dim_cliente
                SET nome = staging.normalizar_texto(nome),
                    logradouro = staging.normalizar_texto(logradouro),
                    cidade = staging.normalizar_texto(cidade),
                    uf = staging.normalizar_texto(uf, 'NI')
                WHERE (nome, logradouro, cidade, uf) IS DISTINCT FROM
                      (staging.normalizar_texto(nome), staging.normalizar_texto(logradouro),
                       staging.normalizar_texto(cidade), staging.normalizar_texto(uf, 'NI'))
            $sql$, esquema);
        END IF;
    END LOOP;
    IF to_regclass('dw_floco.dim_loja') IS NULL THEN
        RETURN;
    END IF;

    INSERT INTO dw_floco.dim_departamento(nome)
    SELECT DISTINCT staging.normalizar_texto(nome) FROM dw_floco.dim_departamento
    WHERE nome <> staging.normalizar_texto(nome)
    ON CONFLICT (nome) DO NOTHING;
    UPDATE dw_floco.dim_categoria c SET departamento_sk = novo.departamento_sk
    FROM dw_floco.dim_departamento antigo
    JOIN dw_floco.dim_departamento novo ON novo.nome = staging.normalizar_texto(antigo.nome)
    WHERE c.departamento_sk = antigo.departamento_sk AND antigo.departamento_sk <> novo.departamento_sk;
    DELETE FROM dw_floco.dim_departamento WHERE nome <> staging.normalizar_texto(nome);

    INSERT INTO dw_floco.dim_estado(uf)
    SELECT DISTINCT staging.normalizar_texto(uf, 'NI') FROM dw_floco.dim_estado
    WHERE uf <> staging.normalizar_texto(uf, 'NI')
    ON CONFLICT (uf) DO NOTHING;
    INSERT INTO dw_floco.dim_cidade(nome, estado_sk)
    SELECT DISTINCT staging.normalizar_texto(c.nome), novo.estado_sk
    FROM dw_floco.dim_cidade c JOIN dw_floco.dim_estado e USING (estado_sk)
    JOIN dw_floco.dim_estado novo ON novo.uf = staging.normalizar_texto(e.uf, 'NI')
    WHERE c.nome <> staging.normalizar_texto(c.nome) OR e.estado_sk <> novo.estado_sk
    ON CONFLICT (nome, estado_sk) DO NOTHING;
    UPDATE dw_floco.dim_loja l SET cidade_sk = nova.cidade_sk
    FROM dw_floco.dim_cidade antiga JOIN dw_floco.dim_estado e USING (estado_sk)
    JOIN dw_floco.dim_estado novo ON novo.uf = staging.normalizar_texto(e.uf, 'NI')
    JOIN dw_floco.dim_cidade nova ON nova.estado_sk = novo.estado_sk
                                 AND nova.nome = staging.normalizar_texto(antiga.nome)
    WHERE l.cidade_sk = antiga.cidade_sk AND antiga.cidade_sk <> nova.cidade_sk;
    DELETE FROM dw_floco.dim_cidade c USING dw_floco.dim_estado e
    WHERE c.estado_sk = e.estado_sk
      AND (c.nome <> staging.normalizar_texto(c.nome) OR e.uf <> staging.normalizar_texto(e.uf, 'NI'));
    DELETE FROM dw_floco.dim_estado WHERE uf <> staging.normalizar_texto(uf, 'NI');
END
$normalizar_legado$;

CREATE TABLE IF NOT EXISTS staging.cliente (
    cliente_id bigint PRIMARY KEY,
    nome text NOT NULL, email text NOT NULL, cpf text NOT NULL,
    logradouro text NOT NULL, cidade text NOT NULL, uf text NOT NULL
);

CREATE TABLE IF NOT EXISTS staging.produto (
    produto_id bigint PRIMARY KEY, sku text NOT NULL, nome text NOT NULL,
    categoria_id bigint NOT NULL, categoria text NOT NULL, departamento text NOT NULL,
    preco_atual numeric(18,2) NOT NULL CHECK (preco_atual > 0), ativo boolean NOT NULL
);

CREATE TABLE IF NOT EXISTS staging.loja (
    loja_id bigint PRIMARY KEY, nome text NOT NULL, logradouro text NOT NULL,
    cidade text NOT NULL, uf text NOT NULL, canal text NOT NULL
);

CREATE TABLE IF NOT EXISTS staging.item (
    item_pedido_id bigint PRIMARY KEY, pedido_id bigint NOT NULL,
    cliente_id bigint NOT NULL, produto_id bigint NOT NULL, loja_id bigint NOT NULL,
    data_hora timestamp NOT NULL, status_pedido text NOT NULL,
    quantidade integer NOT NULL CHECK (quantidade > 0),
    preco_unitario numeric(18,2) NOT NULL CHECK (preco_unitario > 0),
    valor_bruto numeric(18,2) NOT NULL,
    desconto numeric(18,2) NOT NULL CHECK (desconto >= 0 AND desconto <= valor_bruto),
    valor_liquido numeric(18,2) NOT NULL,
    assinatura text NOT NULL,
    CHECK (valor_bruto = quantidade * preco_unitario),
    CHECK (valor_liquido = valor_bruto - desconto)
);
CREATE INDEX IF NOT EXISTS ix_staging_item_pedido ON staging.item(pedido_id);

CREATE TABLE IF NOT EXISTS staging.estado_item (
    item_pedido_id bigint PRIMARY KEY,
    assinatura text NOT NULL
);
CREATE TABLE IF NOT EXISTS staging.item_alterado (
    item_pedido_id bigint PRIMARY KEY
);

CREATE TABLE IF NOT EXISTS staging.execucao_etl (
    execucao_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inicio timestamp NOT NULL, fim timestamp,
    modo text NOT NULL CHECK (modo IN ('inicial', 'incremental')),
    pedidos_origem bigint NOT NULL DEFAULT 0,
    itens_origem bigint NOT NULL DEFAULT 0,
    itens_elegiveis bigint NOT NULL DEFAULT 0,
    fatos_antes bigint NOT NULL DEFAULT 0,
    fatos_depois bigint NOT NULL DEFAULT 0,
    inseridos bigint NOT NULL DEFAULT 0,
    atualizados bigint NOT NULL DEFAULT 0,
    removidos bigint NOT NULL DEFAULT 0,
    clientes_versionados bigint NOT NULL DEFAULT 0
);
CREATE OR REPLACE FUNCTION staging.carregar_clientes_scd2(p_instante timestamp)
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE
    v_esquema text;
    v_alterados bigint;
    v_total bigint := 0;
BEGIN
    FOREACH v_esquema IN ARRAY ARRAY['dw_estrela', 'dw_floco'] LOOP
        EXECUTE format($sql$
            UPDATE %I.dim_cliente d
               SET atual = false, validade_fim = $1
              FROM staging.cliente s
             WHERE d.cliente_id = s.cliente_id AND d.atual
               AND (d.logradouro, d.cidade, d.uf)
                   IS DISTINCT FROM (s.logradouro, s.cidade, s.uf)
        $sql$, v_esquema) USING p_instante;
        GET DIAGNOSTICS v_alterados = ROW_COUNT;
        IF v_esquema = 'dw_estrela' THEN
            v_total := v_alterados;
        END IF;

        EXECUTE format($sql$
            INSERT INTO %1$I.dim_cliente
                (cliente_id, nome, email, cpf, logradouro, cidade, uf,
                 validade_inicio, validade_fim, atual)
            SELECT s.cliente_id, s.nome, s.email, s.cpf, s.logradouro, s.cidade, s.uf,
                   CASE WHEN EXISTS (
                       SELECT 1 FROM %1$I.dim_cliente anterior
                       WHERE anterior.cliente_id = s.cliente_id
                   ) THEN $1 ELSE '-infinity'::timestamp END,
                   NULL, true
              FROM staging.cliente s
             WHERE NOT EXISTS (
                 SELECT 1 FROM %1$I.dim_cliente d
                  WHERE d.cliente_id = s.cliente_id AND d.atual
             )
             ORDER BY s.cliente_id
        $sql$, v_esquema) USING p_instante;

        EXECUTE format($sql$
            UPDATE %I.dim_cliente d
               SET nome = s.nome, email = s.email, cpf = s.cpf
              FROM staging.cliente s
             WHERE d.cliente_id = s.cliente_id AND d.atual
               AND (d.nome, d.email, d.cpf) IS DISTINCT FROM (s.nome, s.email, s.cpf)
        $sql$, v_esquema);
    END LOOP;
    RETURN v_total;
END;
$$;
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
SELECT staging.executar_etl('inicial');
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
COMMIT;
SELECT * FROM staging.execucao_etl ORDER BY execucao_id DESC LIMIT 1;
