-- Task: controlli_qualita
-- Se un controllo fallisce la query solleva un errore: il task (e il job) va in FAILED
-- e parte la notifica email configurata nel job.

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA IDENTIFIER(:schema);

-- 1. Le tabelle gold non devono essere vuote
SELECT assert_true(COUNT(*) > 0, 'kpi_giornalieri e vuota') FROM kpi_giornalieri;
SELECT assert_true(COUNT(*) > 0, 'kpi_prodotti e vuota')    FROM kpi_prodotti;

-- 2. Nessun ricavo negativo
SELECT assert_true(COUNT(*) = 0, 'Trovati ricavi negativi in kpi_giornalieri')
FROM kpi_giornalieri
WHERE ricavi < 0;

-- 3. Riconciliazione silver -> gold: i totali devono coincidere
SELECT assert_true(
         ABS((SELECT SUM(importo) FROM vendite) - (SELECT SUM(ricavi) FROM kpi_giornalieri)) < 1,
         'Totale ricavi gold non riconciliato con silverr'
       );
