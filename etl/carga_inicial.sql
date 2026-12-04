BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT staging.executar_etl('inicial') AS execucao_inicial;
COMMIT;
SELECT * FROM staging.execucao_etl ORDER BY execucao_id DESC LIMIT 1;
