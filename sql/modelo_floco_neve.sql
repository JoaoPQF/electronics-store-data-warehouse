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
