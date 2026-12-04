BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT staging.executar_etl('incremental') AS execucao_incremental;
COMMIT;
SELECT * FROM staging.execucao_etl ORDER BY execucao_id DESC LIMIT 1;
