CREATE OR REPLACE VIEW gold_crypto_latest AS 
SELECT *
FROM "crypto_analytics_db"."market_data"
WHERE CAST(year AS int) = (SELECT MAX(CAST(year AS int)) FROM "crypto_analytics_db"."market_data")
  AND CAST(month AS int) = (SELECT MAX(CAST(month AS int)) FROM "crypto_analytics_db"."market_data" WHERE CAST(year AS int) = (SELECT MAX(CAST(year AS int)) FROM "crypto_analytics_db"."market_data"))
  AND CAST(day AS int) = (SELECT MAX(CAST(day AS int)) FROM "crypto_analytics_db"."market_data" WHERE CAST(month AS int) = (SELECT MAX(CAST(month AS int)) FROM "crypto_analytics_db"."market_data"));