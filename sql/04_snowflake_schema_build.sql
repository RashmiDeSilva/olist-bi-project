/* =====================================================================
   Olist - build SNOWFLAKE schema (dw_sf) from the existing star schema (dw)
   Run in SSMS: File > Open > File, press F5 (runs the whole script).
   Safe to re-run: it drops and rebuilds only schema dw_sf. Schema dw is not touched.

   Snowflaked dimensions
     Dim_Date     -> Dim_Month
     Dim_Product  -> Dim_Category
     Dim_Seller   -> Dim_Geography -> Dim_State -> Dim_Region
     Dim_Customer -> Dim_Geography  (same geography chain)
   Unchanged dimensions: Dim_Order_Status, Dim_Payment_Type
   Facts copied as they are: Fact_Orders, Fact_Order_Items, Fact_Payments
   ===================================================================== */
USE olist;
GO
SET NOCOUNT ON;
GO
IF SCHEMA_ID('dw_sf') IS NULL EXEC('CREATE SCHEMA dw_sf');
GO

-- drop existing FKs first so the script can be re-run
DECLARE @sql NVARCHAR(MAX) = '';
SELECT @sql += 'ALTER TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(parent_object_id)) + '.'
             + QUOTENAME(OBJECT_NAME(parent_object_id)) + ' DROP CONSTRAINT ' + QUOTENAME(name) + ';'
FROM sys.foreign_keys
WHERE OBJECT_SCHEMA_NAME(parent_object_id) = 'dw_sf'
  AND OBJECT_NAME(parent_object_id) IN ('Fact_Order_Items','Fact_Orders','Fact_Payments');
EXEC sp_executesql @sql;
GO

/* ---------- 0. clean slate (children first) ---------- */
DROP TABLE IF EXISTS dw_sf.Fact_Payments, dw_sf.Fact_Order_Items, dw_sf.Fact_Orders;
DROP TABLE IF EXISTS dw_sf.Dim_Customer, dw_sf.Dim_Seller, dw_sf.Dim_Geography, dw_sf.Dim_State, dw_sf.Dim_Region;
DROP TABLE IF EXISTS dw_sf.Dim_Product, dw_sf.Dim_Category, dw_sf.Dim_Date, dw_sf.Dim_Month;
DROP TABLE IF EXISTS dw_sf.Dim_Order_Status, dw_sf.Dim_Payment_Type;
GO

/* ---------- 1. Region and State (new sub-dimensions) ---------- */
CREATE TABLE dw_sf.Dim_Region (
    region_key  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Dim_Region PRIMARY KEY,
    region_name NVARCHAR(30) NOT NULL
);
INSERT dw_sf.Dim_Region (region_name)
VALUES (N'North'), (N'Northeast'), (N'Central-West'), (N'Southeast'), (N'South'), (N'Unknown');

CREATE TABLE dw_sf.Dim_State (
    state_key  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Dim_State PRIMARY KEY,
    state_code VARCHAR(10)   NOT NULL CONSTRAINT UQ_Dim_State_code UNIQUE,
    state_name NVARCHAR(40)  NOT NULL,
    region_key INT           NOT NULL CONSTRAINT FK_State_Region REFERENCES dw_sf.Dim_Region(region_key)
);

INSERT dw_sf.Dim_State (state_code, state_name, region_key)
SELECT v.code, v.nm, r.region_key
FROM (VALUES
 ('AC',N'Acre','North'),('AP',N'Amapá','North'),('AM',N'Amazonas','North'),('PA',N'Pará','North'),('RO',N'Rondônia','North'),('RR',N'Roraima','North'),('TO',N'Tocantins','North'),
 ('AL',N'Alagoas','Northeast'),('BA',N'Bahia','Northeast'),('CE',N'Ceará','Northeast'),('MA',N'Maranhão','Northeast'),('PB',N'Paraíba','Northeast'),
 ('PE',N'Pernambuco','Northeast'),('PI',N'Piauí','Northeast'),('RN',N'Rio Grande do Norte','Northeast'),('SE',N'Sergipe','Northeast'),
 ('DF',N'Distrito Federal','Central-West'),('GO',N'Goiás','Central-West'),('MT',N'Mato Grosso','Central-West'),('MS',N'Mato Grosso do Sul','Central-West'),
 ('ES',N'Espírito Santo','Southeast'),('MG',N'Minas Gerais','Southeast'),('RJ',N'Rio de Janeiro','Southeast'),('SP',N'São Paulo','Southeast'),
 ('PR',N'Paraná','South'),('RS',N'Rio Grande do Sul','South'),('SC',N'Santa Catarina','South')
) v(code, nm, reg)
JOIN dw_sf.Dim_Region r ON r.region_name = v.reg;

-- any state code found in the data but not in the list above goes to region 'Unknown'
INSERT dw_sf.Dim_State (state_code, state_name, region_key)
SELECT x.state, x.state, (SELECT region_key FROM dw_sf.Dim_Region WHERE region_name = N'Unknown')
FROM (SELECT state FROM dw.Dim_Geography UNION SELECT state FROM dw.Dim_Customer UNION SELECT state FROM dw.Dim_Seller) x
WHERE x.state IS NOT NULL AND x.state NOT IN (SELECT state_code FROM dw_sf.Dim_State);
GO

/* ---------- 2. Geography (state text replaced by state_key) ---------- */
SELECT CAST(g.geography_key AS INT) AS geography_key, g.zip_code_prefix, g.city,
       s.state_key, g.lat, g.lng
INTO   dw_sf.Dim_Geography
FROM   dw.Dim_Geography g
LEFT JOIN dw_sf.Dim_State s ON s.state_code = g.state;

-- customer zip codes that have no geolocation row: add them so no customer location is lost
INSERT dw_sf.Dim_Geography (geography_key, zip_code_prefix, city, state_key, lat, lng)
SELECT (SELECT MAX(geography_key) FROM dw_sf.Dim_Geography) + ROW_NUMBER() OVER (ORDER BY c.zip_code_prefix),
       c.zip_code_prefix, MIN(c.city), MIN(s.state_key), NULL, NULL
FROM   dw.Dim_Customer c
LEFT JOIN dw_sf.Dim_State s ON s.state_code = c.state
WHERE  NOT EXISTS (SELECT 1 FROM dw_sf.Dim_Geography g WHERE g.zip_code_prefix = c.zip_code_prefix)
GROUP BY c.zip_code_prefix;

ALTER TABLE dw_sf.Dim_Geography ALTER COLUMN geography_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Geography ADD CONSTRAINT PK_Dim_Geography PRIMARY KEY (geography_key);
ALTER TABLE dw_sf.Dim_Geography ADD CONSTRAINT FK_Geography_State FOREIGN KEY (state_key) REFERENCES dw_sf.Dim_State(state_key);
GO

/* ---------- 3. Seller and Customer (city/state replaced by geography_key) ---------- */
SELECT CAST(seller_key AS INT) AS seller_key, seller_id, geography_key
INTO   dw_sf.Dim_Seller
FROM   dw.Dim_Seller;
ALTER TABLE dw_sf.Dim_Seller ALTER COLUMN seller_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Seller ADD CONSTRAINT PK_Dim_Seller PRIMARY KEY (seller_key);
ALTER TABLE dw_sf.Dim_Seller ADD CONSTRAINT FK_Seller_Geography FOREIGN KEY (geography_key) REFERENCES dw_sf.Dim_Geography(geography_key);

SELECT CAST(c.customer_key AS INT) AS customer_key, c.customer_unique_id, gz.geography_key,
       c.effective_start_date, c.effective_end_date, c.is_current
INTO   dw_sf.Dim_Customer
FROM   dw.Dim_Customer c
LEFT JOIN (SELECT zip_code_prefix, MIN(geography_key) AS geography_key
           FROM dw_sf.Dim_Geography GROUP BY zip_code_prefix) gz
       ON gz.zip_code_prefix = c.zip_code_prefix;
ALTER TABLE dw_sf.Dim_Customer ALTER COLUMN customer_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Customer ADD CONSTRAINT PK_Dim_Customer PRIMARY KEY (customer_key);
ALTER TABLE dw_sf.Dim_Customer ADD CONSTRAINT FK_Customer_Geography FOREIGN KEY (geography_key) REFERENCES dw_sf.Dim_Geography(geography_key);
GO

/* ---------- 4. Category and Product ---------- */
SELECT CAST(ROW_NUMBER() OVER (ORDER BY category_english, category_name_pt) AS INT) AS category_key,
       category_name_pt, category_english
INTO   dw_sf.Dim_Category
FROM  (SELECT DISTINCT category_name_pt, category_english FROM dw.Dim_Product) x;
ALTER TABLE dw_sf.Dim_Category ALTER COLUMN category_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Category ADD CONSTRAINT PK_Dim_Category PRIMARY KEY (category_key);

SELECT CAST(p.product_key AS INT) AS product_key, p.product_id, c.category_key,
       p.weight_g, p.length_cm, p.height_cm, p.width_cm, p.photos_qty
INTO   dw_sf.Dim_Product
FROM   dw.Dim_Product p
LEFT JOIN dw_sf.Dim_Category c
       ON ISNULL(c.category_name_pt, '') = ISNULL(p.category_name_pt, '')
      AND ISNULL(c.category_english, '') = ISNULL(p.category_english, '');
ALTER TABLE dw_sf.Dim_Product ALTER COLUMN product_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Product ADD CONSTRAINT PK_Dim_Product PRIMARY KEY (product_key);
ALTER TABLE dw_sf.Dim_Product ADD CONSTRAINT FK_Product_Category FOREIGN KEY (category_key) REFERENCES dw_sf.Dim_Category(category_key);
GO

/* ---------- 5. Month and Date ---------- */
SELECT CAST(ROW_NUMBER() OVER (ORDER BY year_month) AS INT) AS month_key,
       year_month, [year], [quarter], [month], month_name
INTO   dw_sf.Dim_Month
FROM  (SELECT DISTINCT year_month, [year], [quarter], [month], month_name FROM dw.Dim_Date) x;
ALTER TABLE dw_sf.Dim_Month ALTER COLUMN month_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Month ADD CONSTRAINT PK_Dim_Month PRIMARY KEY (month_key);

SELECT CAST(d.date_key AS INT) AS date_key, d.full_date, m.month_key,
       d.week_of_year, d.day_of_month, d.day_name, d.is_weekend
INTO   dw_sf.Dim_Date
FROM   dw.Dim_Date d
LEFT JOIN dw_sf.Dim_Month m ON m.year_month = d.year_month;
ALTER TABLE dw_sf.Dim_Date ALTER COLUMN date_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Date ADD CONSTRAINT PK_Dim_Date PRIMARY KEY (date_key);
ALTER TABLE dw_sf.Dim_Date ADD CONSTRAINT FK_Date_Month FOREIGN KEY (month_key) REFERENCES dw_sf.Dim_Month(month_key);
GO

/* ---------- 6. Unchanged dimensions and the three fact tables ---------- */
SELECT CAST(order_status_key AS INT) AS order_status_key, order_status, is_realised_sale INTO dw_sf.Dim_Order_Status FROM dw.Dim_Order_Status;
ALTER TABLE dw_sf.Dim_Order_Status ALTER COLUMN order_status_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Order_Status ADD CONSTRAINT PK_Dim_Order_Status PRIMARY KEY (order_status_key);

SELECT CAST(payment_type_key AS INT) AS payment_type_key, payment_type INTO dw_sf.Dim_Payment_Type FROM dw.Dim_Payment_Type;
ALTER TABLE dw_sf.Dim_Payment_Type ALTER COLUMN payment_type_key INT NOT NULL;
ALTER TABLE dw_sf.Dim_Payment_Type ADD CONSTRAINT PK_Dim_Payment_Type PRIMARY KEY (payment_type_key);

SELECT * INTO dw_sf.Fact_Orders      FROM dw.Fact_Orders;
SELECT * INTO dw_sf.Fact_Order_Items FROM dw.Fact_Order_Items;
SELECT * INTO dw_sf.Fact_Payments    FROM dw.Fact_Payments;
GO

/* =====================================================================
   VALIDATION  (read the three result grids)
   ===================================================================== */
-- A) row counts: star (dw) vs snowflake (dw_sf) must match for facts and the main dimensions
SELECT t.name AS table_name,
       (SELECT SUM(p.rows) FROM sys.partitions p JOIN sys.tables x ON x.object_id = p.object_id
         WHERE x.name = t.name AND x.schema_id = SCHEMA_ID('dw') AND p.index_id IN (0,1)) AS star_rows,
       (SELECT SUM(p.rows) FROM sys.partitions p JOIN sys.tables x ON x.object_id = p.object_id
         WHERE x.name = t.name AND x.schema_id = SCHEMA_ID('dw_sf') AND p.index_id IN (0,1)) AS snowflake_rows
FROM sys.tables t WHERE t.schema_id = SCHEMA_ID('dw_sf') ORDER BY t.name;

-- B) sales through the full snowflake chain must equal sales in the star (difference = 0)
SELECT (SELECT SUM(price) FROM dw.Fact_Order_Items) AS star_sales,
       SUM(f.price) AS snowflake_sales,
       (SELECT SUM(price) FROM dw.Fact_Order_Items) - SUM(f.price) AS difference
FROM dw_sf.Fact_Order_Items f
LEFT JOIN dw_sf.Dim_Product  p  ON p.product_key  = f.product_key
LEFT JOIN dw_sf.Dim_Category cg ON cg.category_key = p.category_key
LEFT JOIN dw_sf.Dim_Seller   s  ON s.seller_key   = f.seller_key
LEFT JOIN dw_sf.Dim_Geography g ON g.geography_key = s.geography_key
LEFT JOIN dw_sf.Dim_State    st ON st.state_key   = g.state_key
LEFT JOIN dw_sf.Dim_Region   r  ON r.region_key   = st.region_key
LEFT JOIN dw_sf.Dim_Date     d  ON d.date_key     = f.purchase_date_key
LEFT JOIN dw_sf.Dim_Month    m  ON m.month_key    = d.month_key;

-- C) location/category links that did not resolve (all should be 0, otherwise tell me the numbers)
SELECT (SELECT COUNT(*) FROM dw_sf.Dim_Seller   WHERE geography_key IS NULL) AS sellers_without_geography,
       (SELECT COUNT(*) FROM dw_sf.Dim_Customer WHERE geography_key IS NULL) AS customers_without_geography,
       (SELECT COUNT(*) FROM dw_sf.Dim_Geography WHERE state_key IS NULL)    AS geography_without_state,
       (SELECT COUNT(*) FROM dw_sf.Dim_Product  WHERE category_key IS NULL)  AS products_without_category,
       (SELECT COUNT(*) FROM dw_sf.Dim_Date     WHERE month_key IS NULL)     AS dates_without_month;
