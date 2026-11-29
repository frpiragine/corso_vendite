-- Task: silver_vendite
-- Parametri (passati dal job): :catalog, :schema
-- I nomi di catalogo/schema arrivano come stringhe: IDENTIFIER() li trasforma in identificatori.

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA IDENTIFIER(:schema);

CREATE OR REPLACE TABLE vendite
COMMENT 'Silver - transazioni Bakehouse arricchite con la franchise'
AS
SELECT
  t.transactionID            AS id_transazione,
  CAST(t.dateTime AS DATE)   AS data,
  t.dateTime                 AS ts_vendita,
  t.customerID               AS id_cliente,
  f.franchiseID              AS id_franchise,
  f.name                     AS franchise,
  f.city                     AS citta,
  f.country                  AS paese,
  t.product                  AS prodotto,
  t.quantity                 AS quantita,
  t.unitPrice                AS prezzo_unitario,
  t.totalPrice               AS importo,
  t.paymentMethod            AS metodo_pagamento
FROM samples.bakehouse.sales_transactions AS t
JOIN samples.bakehouse.sales_franchises  AS f
  ON t.franchiseID = f.franchiseID;
