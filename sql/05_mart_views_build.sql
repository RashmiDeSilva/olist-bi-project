/* =====================================================================
   Olist BI project - DATA MARTS (analytical views)
   Database : olist (SQL Server)      Source : dw_sf (snowflake schema)
   Creates  : mart.Sales, mart.Customer, mart.Payments_Delivery
   Run the whole script in SSMS (F5). Safe to re-run.
   Reporting window (same as Excel and Power BI): delivered orders,
   purchased 2017-01-01 to 2018-08-31. Recency snapshot date: 2018-08-31.
   ===================================================================== */
USE olist;
GO
IF SCHEMA_ID('mart') IS NULL EXEC('CREATE SCHEMA mart');
GO

/* ---------- 1. mart.Sales : one row per order item ---------- */
CREATE OR ALTER VIEW mart.Sales AS
SELECT  f.order_id,
        f.order_item_id,
        d.full_date                AS purchase_date,
        m.year_month,
        m.[year]                   AS sales_year,
        m.[quarter]                AS sales_quarter,
        m.month_name,
        c.category_english,
        s.seller_id,
        sg.city                    AS seller_city,
        sst.state_code             AS seller_state,
        sr.region_name             AS seller_region,
        cu.customer_unique_id,
        cst.state_code             AS customer_state,
        cr.region_name             AS customer_region,
        os.order_status,
        CAST(CASE WHEN os.order_status = 'delivered'
                   AND d.full_date BETWEEN '2017-01-01' AND '2018-08-31'
                  THEN 1 ELSE 0 END AS bit) AS is_reported_sale,
        f.price,
        f.freight_value,
        f.item_total_value
FROM    dw_sf.Fact_Order_Items f
LEFT JOIN dw_sf.Dim_Date          d   ON d.date_key         = f.purchase_date_key
LEFT JOIN dw_sf.Dim_Month         m   ON m.month_key        = d.month_key
LEFT JOIN dw_sf.Dim_Product       p   ON p.product_key      = f.product_key
LEFT JOIN dw_sf.Dim_Category      c   ON c.category_key     = p.category_key
LEFT JOIN dw_sf.Dim_Seller        s   ON s.seller_key       = f.seller_key
LEFT JOIN dw_sf.Dim_Geography     sg  ON sg.geography_key   = s.geography_key
LEFT JOIN dw_sf.Dim_State         sst ON sst.state_key      = sg.state_key
LEFT JOIN dw_sf.Dim_Region        sr  ON sr.region_key      = sst.region_key
LEFT JOIN dw_sf.Dim_Customer      cu  ON cu.customer_key    = f.customer_key
LEFT JOIN dw_sf.Dim_Geography     cg  ON cg.geography_key   = cu.geography_key
LEFT JOIN dw_sf.Dim_State         cst ON cst.state_key      = cg.state_key
LEFT JOIN dw_sf.Dim_Region        cr  ON cr.region_key      = cst.region_key
LEFT JOIN dw_sf.Dim_Order_Status  os  ON os.order_status_key = f.order_status_key;
GO

/* ---------- 2. mart.Customer : one row per customer (reported window) ---------- */
CREATE OR ALTER VIEW mart.Customer AS
WITH o AS (                         -- one row per customer per order
    SELECT cu.customer_unique_id, f.order_id, d.full_date, SUM(f.price) AS order_value
    FROM   dw_sf.Fact_Order_Items f
    JOIN   dw_sf.Dim_Order_Status os ON os.order_status_key = f.order_status_key AND os.order_status = 'delivered'
    JOIN   dw_sf.Dim_Date         d  ON d.date_key          = f.purchase_date_key
    JOIN   dw_sf.Dim_Customer     cu ON cu.customer_key     = f.customer_key
    WHERE  d.full_date BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY cu.customer_unique_id, f.order_id, d.full_date
),
a AS (
    SELECT customer_unique_id,
           COUNT(*)         AS frequency,
           SUM(order_value) AS monetary,
           MIN(full_date)   AS first_purchase_date,
           MAX(full_date)   AS last_purchase_date
    FROM   o
    GROUP BY customer_unique_id
)
SELECT  a.customer_unique_id,
        a.frequency,
        a.monetary,
        a.first_purchase_date,
        a.last_purchase_date,
        DATEDIFF(DAY, a.last_purchase_date, '2018-08-31') AS recency_days,
        CASE WHEN DATEDIFF(DAY, a.last_purchase_date, '2018-08-31') > 180 THEN 'High'
             WHEN DATEDIFF(DAY, a.last_purchase_date, '2018-08-31') > 90  THEN 'Medium'
             ELSE 'Low' END                                AS inactivity_risk,
        CASE WHEN a.frequency > 1 THEN 1 ELSE 0 END        AS is_repeat_customer,
        loc.state_code                                     AS customer_state,
        loc.region_name                                    AS customer_region
FROM    a
OUTER APPLY (
        SELECT TOP 1 st.state_code, r.region_name
        FROM   dw_sf.Dim_Customer cu
        LEFT JOIN dw_sf.Dim_Geography g ON g.geography_key = cu.geography_key
        LEFT JOIN dw_sf.Dim_State     st ON st.state_key    = g.state_key
        LEFT JOIN dw_sf.Dim_Region    r  ON r.region_key    = st.region_key
        WHERE  cu.customer_unique_id = a.customer_unique_id
        ORDER BY cu.effective_start_date DESC
) loc;
GO

/* ---------- 3. mart.Payments_Delivery : one row per order ---------- */
CREATE OR ALTER VIEW mart.Payments_Delivery AS
WITH pay AS (
    SELECT fp.order_id,
           SUM(fp.payment_value) AS total_payment_value,
           COUNT(*)              AS payment_count,
           MAX(CASE WHEN fp.zero_payment_flag = 1 THEN 1 ELSE 0 END) AS has_zero_payment
    FROM   dw_sf.Fact_Payments fp
    GROUP BY fp.order_id
),
main_type AS (                      -- payment type with the largest value in the order
    SELECT order_id, payment_type
    FROM (SELECT fp.order_id, pt.payment_type,
                 ROW_NUMBER() OVER (PARTITION BY fp.order_id
                                    ORDER BY fp.payment_value DESC, fp.payment_sequential) AS rn
          FROM dw_sf.Fact_Payments fp
          LEFT JOIN dw_sf.Dim_Payment_Type pt ON pt.payment_type_key = fp.payment_type_key) x
    WHERE rn = 1
)
SELECT  o.order_id,
        os.order_status,
        dp.full_date  AS purchase_date,
        dd.full_date  AS delivered_date,
        de.full_date  AS estimated_date,
        o.delivery_days,
        o.delivery_delay_days,
        CASE WHEN dd.full_date IS NULL THEN NULL
             WHEN dd.full_date > de.full_date THEN 1 ELSE 0 END AS is_late,
        o.review_score,
        mt.payment_type AS main_payment_type,
        pay.payment_count,
        pay.total_payment_value,
        pay.has_zero_payment
FROM    dw_sf.Fact_Orders o
LEFT JOIN dw_sf.Dim_Order_Status os ON os.order_status_key = o.order_status_key
LEFT JOIN dw_sf.Dim_Date dp ON dp.date_key = o.purchase_date_key
LEFT JOIN dw_sf.Dim_Date dd ON dd.date_key = o.delivered_date_key
LEFT JOIN dw_sf.Dim_Date de ON de.date_key = o.estimated_date_key
LEFT JOIN pay       ON pay.order_id = o.order_id
LEFT JOIN main_type mt ON mt.order_id = o.order_id;
GO

/* =====================================================================
   VALIDATION  (read the four result grids; send me a screenshot)
   ===================================================================== */
-- A) mart.Sales: rows and sales must equal the fact table; reported sales must be 13,181,027.13
SELECT (SELECT COUNT(*)   FROM dw_sf.Fact_Order_Items)                       AS fact_rows,
       COUNT(*)                                                              AS mart_rows,
       (SELECT SUM(price) FROM dw_sf.Fact_Order_Items)                       AS fact_sales,
       SUM(price)                                                            AS mart_sales,
       SUM(CASE WHEN is_reported_sale = 1 THEN price END)                    AS reported_sales,
       COUNT(DISTINCT CASE WHEN is_reported_sale = 1 THEN order_id END)      AS reported_orders
FROM   mart.Sales;

-- B) mart.Customer: expect 93104 customers, 96211 orders, 13181027.13 sales
SELECT COUNT(*) AS customers, SUM(frequency) AS orders, SUM(monetary) AS sales,
       SUM(CASE WHEN inactivity_risk='High'   THEN 1 ELSE 0 END) AS risk_high,
       SUM(CASE WHEN inactivity_risk='Medium' THEN 1 ELSE 0 END) AS risk_medium,
       SUM(CASE WHEN inactivity_risk='Low'    THEN 1 ELSE 0 END) AS risk_low
FROM   mart.Customer;

-- C) mart.Payments_Delivery: rows must equal Fact_Orders; payment total must equal Fact_Payments
SELECT (SELECT COUNT(*) FROM dw_sf.Fact_Orders)            AS fact_orders,
       COUNT(*)                                            AS mart_rows,
       (SELECT SUM(payment_value) FROM dw_sf.Fact_Payments) AS fact_payments,
       SUM(total_payment_value)                            AS mart_payments
FROM   mart.Payments_Delivery;

-- D) unresolved links in mart.Sales (all should be 0)
SELECT SUM(CASE WHEN purchase_date     IS NULL THEN 1 ELSE 0 END) AS no_date,
       SUM(CASE WHEN category_english  IS NULL THEN 1 ELSE 0 END) AS no_category,
       SUM(CASE WHEN seller_state      IS NULL THEN 1 ELSE 0 END) AS no_seller_state,
       SUM(CASE WHEN customer_state    IS NULL THEN 1 ELSE 0 END) AS no_customer_state,
       SUM(CASE WHEN order_status      IS NULL THEN 1 ELSE 0 END) AS no_status
FROM   mart.Sales;
