-- Task: gold_kpi_giornalieri
-- Parametri (passati dal job): :catalog, :schema

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA IDENTIFIER(:schema);

CREATE OR REPLACE TABLE kpi_giornalieri
COMMENT 'Gold - KPI vendite per giorno e paese'
AS
SELECT
  data,
  paese,
  COUNT(*)                         AS transazioni,
  SUM(quantita)                    AS pezzi,
  ROUND(SUM(importo), 2)           AS ricavi,
  ROUND(SUM(importo) / COUNT(*), 2) AS scontrino_medio
FROM vendite
GROUP BY ALL;
