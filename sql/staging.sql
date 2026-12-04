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
