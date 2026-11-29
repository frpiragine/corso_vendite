-- Task: gold_kpi_prodotti
-- Parametri (passati dal job): :catalog, :schema

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA IDENTIFIER(:schema);

CREATE OR REPLACE TABLE kpi_prodotti
COMMENT 'Gold - classifica prodotti per paese'
AS
SELECT
  paese,
  prodotto,
  SUM(quantita)                                                  AS pezzi,
  ROUND(SUM(importo), 2)                                         AS ricavi,
  RANK() OVER (PARTITION BY paese ORDER BY SUM(importo) DESC)    AS posizione
FROM vendite
GROUP BY ALL;
