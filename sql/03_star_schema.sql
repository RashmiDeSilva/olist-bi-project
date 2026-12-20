-- 1. Create the dimension and fact table --

USE olist;
GO
CREATE SCHEMA dw;
GO

-- ===== Dimensions =====
CREATE TABLE dw.Dim_Date (
  date_key INT PRIMARY KEY,            -- yyyymmdd
  full_date DATE NOT NULL,
  year INT, quarter INT, month INT, month_name VARCHAR(10),
  year_month CHAR(7), week_of_year INT, day_of_month INT,
  day_name VARCHAR(10), is_weekend BIT);

CREATE TABLE dw.Dim_Geography (
  geography_key INT IDENTITY(1,1) PRIMARY KEY,
  zip_code_prefix INT NOT NULL UNIQUE,
  city NVARCHAR(100), state VARCHAR(5), lat FLOAT, lng FLOAT);

CREATE TABLE dw.Dim_Customer (          -- one row per real person
  customer_key INT IDENTITY(1,1) PRIMARY KEY,
  customer_unique_id VARCHAR(50) NOT NULL,
  zip_code_prefix INT, city NVARCHAR(100), state VARCHAR(5),
  effective_start_date DATE NOT NULL,   -- ready for SCD Type 2 later
  effective_end_date DATE NOT NULL,
  is_current BIT NOT NULL);

CREATE TABLE dw.Dim_Seller (
  seller_key INT IDENTITY(1,1) PRIMARY KEY,
  seller_id VARCHAR(50) NOT NULL UNIQUE,
  geography_key INT REFERENCES dw.Dim_Geography(geography_key),
  city NVARCHAR(100), state VARCHAR(5));

CREATE TABLE dw.Dim_Product (
  product_key INT IDENTITY(1,1) PRIMARY KEY,
  product_id VARCHAR(50) NOT NULL UNIQUE,
  category_name_pt VARCHAR(100), category_english VARCHAR(100),
  weight_g FLOAT, length_cm FLOAT, height_cm FLOAT, width_cm FLOAT,
  photos_qty FLOAT);

CREATE TABLE dw.Dim_Payment_Type (
  payment_type_key INT IDENTITY(1,1) PRIMARY KEY,
  payment_type VARCHAR(30) NOT NULL UNIQUE);

CREATE TABLE dw.Dim_Order_Status (
  order_status_key INT IDENTITY(1,1) PRIMARY KEY,
  order_status VARCHAR(20) NOT NULL UNIQUE,
  is_realised_sale BIT NOT NULL);

-- ===== Facts =====
CREATE TABLE dw.Fact_Orders (           -- grain: one row per order
  order_id VARCHAR(50) PRIMARY KEY,
  customer_key INT REFERENCES dw.Dim_Customer(customer_key),
  order_status_key INT REFERENCES dw.Dim_Order_Status(order_status_key),
  purchase_date_key INT REFERENCES dw.Dim_Date(date_key),
  delivered_date_key INT NULL,
  estimated_date_key INT NULL,
  delivery_days INT NULL,
  delivery_delay_days INT NULL,         -- positive = late
  review_score FLOAT NULL,
  missing_delivery_date_flag BIT, payment_mismatch_flag BIT);

CREATE TABLE dw.Fact_Order_Items (      -- grain: one row per order item
  order_id VARCHAR(50) NOT NULL REFERENCES dw.Fact_Orders(order_id),
  order_item_id INT NOT NULL,
  product_key INT REFERENCES dw.Dim_Product(product_key),
  seller_key INT REFERENCES dw.Dim_Seller(seller_key),
  customer_key INT REFERENCES dw.Dim_Customer(customer_key),
  order_status_key INT REFERENCES dw.Dim_Order_Status(order_status_key),
  purchase_date_key INT REFERENCES dw.Dim_Date(date_key),
  price FLOAT, freight_value FLOAT, item_sales_value FLOAT, item_total_value FLOAT,
  PRIMARY KEY (order_id, order_item_id));

CREATE TABLE dw.Fact_Payments (         -- grain: one row per payment record
  order_id VARCHAR(50) NOT NULL REFERENCES dw.Fact_Orders(order_id),
  payment_sequential INT NOT NULL,
  payment_type_key INT REFERENCES dw.Dim_Payment_Type(payment_type_key),
  purchase_date_key INT REFERENCES dw.Dim_Date(date_key),
  payment_installments INT, payment_value FLOAT, zero_payment_flag BIT,
  PRIMARY KEY (order_id, payment_sequential));



  -- 2. Populate dimensions -- 

  -- Dim_Date: 2016-01-01 to 2018-12-31
WITH d AS (
  SELECT CAST('2016-01-01' AS DATE) AS dt
  UNION ALL SELECT DATEADD(DAY,1,dt) FROM d WHERE dt < '2018-12-31')
INSERT dw.Dim_Date
SELECT YEAR(dt)*10000+MONTH(dt)*100+DAY(dt), dt, YEAR(dt), DATEPART(QUARTER,dt),
       MONTH(dt), DATENAME(MONTH,dt), FORMAT(dt,'yyyy-MM'), DATEPART(ISO_WEEK,dt),
       DAY(dt), DATENAME(WEEKDAY,dt), CASE WHEN DATENAME(WEEKDAY,dt) IN ('Saturday','Sunday') THEN 1 ELSE 0 END
FROM d OPTION (MAXRECURSION 0);

-- Dim_Geography: every zip used by customers, sellers or the geolocation table
INSERT dw.Dim_Geography (zip_code_prefix, city, state, lat, lng)
SELECT z.zip,
       COALESCE(g.city, c.customer_city, s.seller_city),
       COALESCE(g.state, c.customer_state, s.seller_state),
       g.lat, g.lng
FROM (SELECT customer_zip_code_prefix AS zip FROM customers
      UNION SELECT seller_zip_code_prefix FROM sellers
      UNION SELECT geolocation_zip_code_prefix FROM geolocation) z
LEFT JOIN geolocation g ON g.geolocation_zip_code_prefix = z.zip
OUTER APPLY (SELECT TOP 1 customer_city, customer_state FROM customers
             WHERE customer_zip_code_prefix = z.zip) c
OUTER APPLY (SELECT TOP 1 seller_city, seller_state FROM sellers
             WHERE seller_zip_code_prefix = z.zip) s;

-- Dim_Customer: one row per customer_unique_id, using the location of their latest order
WITH r AS (
  SELECT c.customer_unique_id, c.customer_zip_code_prefix, c.customer_city, c.customer_state,
         ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                            ORDER BY o.order_purchase_timestamp DESC) rn
  FROM customers c JOIN orders o ON o.customer_id = c.customer_id)
INSERT dw.Dim_Customer (customer_unique_id, zip_code_prefix, city, state,
                        effective_start_date, effective_end_date, is_current)
SELECT customer_unique_id, customer_zip_code_prefix, customer_city, customer_state,
       '2016-01-01', '9999-12-31', 1
FROM r WHERE rn = 1;

INSERT dw.Dim_Seller (seller_id, geography_key, city, state)
SELECT s.seller_id, g.geography_key, s.seller_city, s.seller_state
FROM sellers s LEFT JOIN dw.Dim_Geography g ON g.zip_code_prefix = s.seller_zip_code_prefix;

INSERT dw.Dim_Product (product_id, category_name_pt, category_english,
                       weight_g, length_cm, height_cm, width_cm, photos_qty)
SELECT product_id, product_category_name, category_english,
       product_weight_g, product_length_cm, product_height_cm, product_width_cm, product_photos_qty
FROM products;

INSERT dw.Dim_Payment_Type (payment_type) SELECT DISTINCT payment_type FROM payments;

INSERT dw.Dim_Order_Status (order_status, is_realised_sale)
SELECT DISTINCT order_status, CASE WHEN order_status = 'delivered' THEN 1 ELSE 0 END FROM orders;



-- 3. Populate facts -- 

INSERT dw.Fact_Orders
SELECT o.order_id, dc.customer_key, st.order_status_key,
       YEAR(o.order_purchase_timestamp)*10000+MONTH(o.order_purchase_timestamp)*100+DAY(o.order_purchase_timestamp),
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            ELSE YEAR(o.order_delivered_customer_date)*10000+MONTH(o.order_delivered_customer_date)*100+DAY(o.order_delivered_customer_date) END,
       YEAR(o.order_estimated_delivery_date)*10000+MONTH(o.order_estimated_delivery_date)*100+DAY(o.order_estimated_delivery_date),
       DATEDIFF(DAY, o.order_purchase_timestamp, o.order_delivered_customer_date),
       DATEDIFF(DAY, o.order_estimated_delivery_date, o.order_delivered_customer_date),
       rv.avg_score, o.missing_delivery_date_flag, o.payment_mismatch_flag
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN dw.Dim_Customer dc ON dc.customer_unique_id = c.customer_unique_id
JOIN dw.Dim_Order_Status st ON st.order_status = o.order_status
LEFT JOIN (SELECT order_id, AVG(CAST(review_score AS FLOAT)) avg_score
           FROM reviews GROUP BY order_id) rv ON rv.order_id = o.order_id;

INSERT dw.Fact_Order_Items
SELECT i.order_id, i.order_item_id, p.product_key, s.seller_key, f.customer_key,
       f.order_status_key, f.purchase_date_key,
       i.price, i.freight_value, i.item_sales_value, i.item_total_value
FROM items i
JOIN dw.Fact_Orders f ON f.order_id = i.order_id
JOIN dw.Dim_Product p ON p.product_id = i.product_id
JOIN dw.Dim_Seller s ON s.seller_id = i.seller_id;

INSERT dw.Fact_Payments
SELECT pm.order_id, pm.payment_sequential, pt.payment_type_key, f.purchase_date_key,
       pm.payment_installments, pm.payment_value, pm.zero_payment_flag
FROM payments pm
JOIN dw.Fact_Orders f ON f.order_id = pm.order_id
JOIN dw.Dim_Payment_Type pt ON pt.payment_type = pm.payment_type;



-- 4. Validate (reconciliation) --

SELECT 'Fact_Orders' t, COUNT(*) n FROM dw.Fact_Orders          -- expect 99441
UNION ALL SELECT 'Fact_Order_Items', COUNT(*) FROM dw.Fact_Order_Items   -- 112650
UNION ALL SELECT 'Fact_Payments', COUNT(*) FROM dw.Fact_Payments         -- 103886
UNION ALL SELECT 'Dim_Customer', COUNT(*) FROM dw.Dim_Customer;          -- 96096

-- totals must match the source tables exactly
SELECT (SELECT SUM(price) FROM items)               AS src_items,
       (SELECT SUM(price) FROM dw.Fact_Order_Items) AS dw_items,
       (SELECT SUM(payment_value) FROM payments)    AS src_pay,
       (SELECT SUM(payment_value) FROM dw.Fact_Payments) AS dw_pay;

-- the star schema should reproduce your Q1 numbers
SELECT d.year_month, COUNT(DISTINCT f.order_id) orders, ROUND(SUM(f.price),2) sales
FROM dw.Fact_Order_Items f
JOIN dw.Dim_Date d ON d.date_key = f.purchase_date_key
JOIN dw.Dim_Order_Status s ON s.order_status_key = f.order_status_key
WHERE s.is_realised_sale = 1
GROUP BY d.year_month ORDER BY d.year_month;
