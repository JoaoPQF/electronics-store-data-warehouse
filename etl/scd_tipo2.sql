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
