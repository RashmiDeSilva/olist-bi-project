# Sales Performance Monitoring & Customer Insights
**An end-to-end Business Intelligence project on the Olist Brazilian E-Commerce dataset**

Python · SQL Server (SSMS) · Snowflake · Excel · Power BI · Machine Learning
BSc (Hons) Information Technology (Data Science), SLIIT. Individual project.

---

## 1. Overview
This project builds a complete BI pipeline: raw CSV files are profiled, cleaned and loaded into a relational database, modelled as a **snowflake-schema data warehouse**, mirrored to **Snowflake**, analysed in Python, reported in **Excel**, and presented in a five-page **Power BI** dashboard with forecasting, anomaly detection and customer-risk analytics.

**Business questions answered**
- How are sales, orders and average order value trending, and where is growth coming from?
- Which sellers, categories and regions drive revenue?
- Who are the customers, how often do they return, and who is at risk of churning?
- Which categories are bought together?
- What will sales look like next, and what explains the recent change?

> **Data note:** Olist is a historical dataset (2016–2018). All figures describe that period, not live operations. Sales targets and commission rates used in the Excel workbook are illustrative project assumptions.

## 2. Architecture
```mermaid
flowchart LR
    A[Olist CSV files] --> B[Python: profile, quality checks, clean]
    B --> C[(SQL Server: olist)]
    C --> D[dw star schema]
    D --> E[dw_sf snowflake schema]
    E --> F[mart views: Sales, Customer, Payments_Delivery]
    E --> G[(Snowflake: OLIST_DB)]
    F --> G
    C --> H[Python: EDA, RFM, forecasting, anomalies, market basket]
    H --> I[Excel report workbook]
    E --> J[Power BI dashboard]
    H --> J
```

## 3. Tech stack
| Layer | Tools |
|---|---|
| Data preparation and analytics | Python (pandas, NumPy, scikit-learn, statsmodels, matplotlib/seaborn) in Jupyter |
| Relational database and warehouse | SQL Server + SSMS (database `olist`; schemas `dw`, `dw_sf`, `mart`) |
| Cloud warehouse | Snowflake (`OLIST_DB`: `DW`, `DW_SF`, `MART`) |
| Reporting | Excel (formulas, lookups, one pivot table with slicer) |
| Dashboard | Power BI Desktop (Import mode, DAX) |

## 4. Pipeline stages
1. **Profiling and quality checks** of the nine source tables (nulls, duplicates, key integrity, date logic, payment mismatches).
2. **Cleaning** to a `clean` data layer, with issues logged.
3. **Load to SQL Server** (`olist` database).
4. **Star schema (`dw`)** with date, product, customer (SCD Type 2), seller, geography, order-status and payment-type dimensions and three fact tables.
5. **Snowflake schema (`dw_sf`)**: dimensions normalised into hierarchies (Date to Month, Product to Category, Seller/Customer to Geography to State to Region). Facts form a fact constellation (order items, orders, payments).
6. **Snowflake load** of `dw`, `dw_sf` and `mart` into `OLIST_DB`, with row-count and total reconciliation.
7. **Incremental ETL and SCD** demonstrations (Type 1 and Type 2).
8. **Python analysis**: EDA, RFM segmentation, inactivity risk, revenue-drop analysis, forecasting, anomaly detection, market-basket analysis.
9. **Excel report workbook** (eight report sheets).
10. **Power BI dashboard** (five pages).

## 5. Data model
**Snowflake schema `dw_sf`** (14 tables)

| Type | Tables |
|---|---|
| Dimensions | `Dim_Date` to `Dim_Month`; `Dim_Product` to `Dim_Category`; `Dim_Seller` and `Dim_Customer` to `Dim_Geography` to `Dim_State` to `Dim_Region`; `Dim_Order_Status`; `Dim_Payment_Type` |
| Facts | `Fact_Order_Items` (order-item grain), `Fact_Orders` (order grain), `Fact_Payments` (payment grain) |

**Data marts (`mart` schema, SQL Server and Snowflake)**

| View | Grain | Purpose |
|---|---|---|
| `mart.Sales` | order item | Flat sales view with date, category, seller and customer location, status; `is_reported_sale` marks the reporting window |
| `mart.Customer` | customer | Frequency, monetary value, recency, inactivity risk, location |
| `mart.Payments_Delivery` | order | Payment totals and main type, delivery dates, lateness, review score |

**Reporting definition used everywhere (Excel, Power BI, marts):** delivered orders purchased between 2017-01-01 and 2018-08-31. Recency snapshot date: 2018-08-31.

## 6. Power BI dashboard
| Page | Content |
|---|---|
| 1. Executive Sales Overview | KPI cards (sales, orders, items, AOV, payment value, growth), monthly trend, category and regional views |
| 2. Sales & Seller Performance | Active sellers, seller ranking, contribution %, monthly sales and sellers |
| 3. Customer Insights | RFM segments, purchase frequency, recency distribution, customer location, category-level inactivity |
| 4. Product & Growth | Category rankings, sales distribution, category combinations, cross-selling, regional category performance |
| 5. Forecasting & BI | Historical trend, sales forecast, forecast evaluation, revenue anomalies, revenue-decline investigation, churn-risk distribution |

### Dashboard pages

**1. Executive Sales Overview**
![Executive Sales Overview](docs/images/page1_overview.png)

**2. Sales and Seller Performance**
![Sales and Seller Performance](docs/images/page2_sales_sellers.png)

**3. Customer Insights**
![Customer Insights](docs/images/page3_customers.png)

**4. Product and Growth Insights**
![Product and Growth Insights](docs/images/page4_products.png)

**5. Forecasting and Business Intelligence**
![Forecasting and Business Intelligence](docs/images/page5_forecast.png)

Model: snowflake-schema relationships, `Dim_Date` marked as the date table, inactive relationships activated with `USERELATIONSHIP` where a measure needs them, and ML outputs loaded as standalone tables.

## 7. Key results
| Measure | Value |
|---|---|
| Sales (delivered, Jan 2017–Aug 2018) | R$ 13,181,027 |
| Orders / items | 96,211 / 109,880 |
| Average order value | R$ 137.00 |
| Unique customers | 93,104 |
| Repeat customers | 3.00% |
| Customers at high inactivity risk (more than 180 days) | 55,322 (59.4%) |

**Findings**
- **Growth plateau.** Monthly sales grew strongly through 2017 and levelled at roughly R$ 0.85–0.98 M in 2018.
- **Customer loyalty is the main weakness.** 97% of customers bought once; most of the base is more than 180 days since their last order.
- **Weak cross-selling.** Only 778 of 96,211 orders (0.8%) contain more than one category. The only strong affinity found is bed_bath_table with home_confort (lift 1.14).
- **Anomalies.** Seven daily revenue spikes, all in Black Friday week 2017 (24 Nov: R$ 149.9 K against a normal day near R$ 22.7 K), and one unusual drop on 7 Jul 2018.
- **Aug vs Jul 2018.** Reported sales are down 3.4% (-R$ 29.4 K), but August has only 29 days of data; per day, sales rose about 3.3%. Where there is a true decline, it is concentrated in `watches_gifts` (86% of the net change), `garden_tools`, `fixed_telephony` and `office_furniture`, partly offset by `health_beauty` and `telephony`.

## 8. Machine learning methods
| Task | Method | Result |
|---|---|---|
| Customer segmentation | RFM scoring, rule-based segments | 7 segments; Inactive 22,437 and New 21,645 are the largest |
| Inactivity (churn) risk | Rule-based on recency: High above 180 days, Medium 91–180, Low 90 or less | High 55,322, Medium 19,571, Low 18,211 |
| Sales forecast | Five models compared on a 4-month holdout (Apr–Jul 2018): naive, 3- and 6-month moving average, Holt damped trend, linear trend | 3-month moving average best (MAPE 6.1%); trend models 20–22%. Forecast about R$ 900 K per month with an 80% interval |
| Anomaly detection | Rolling 28-day median with robust z-score above 3.5 | 7 spikes, 1 drop |
| Market basket | Category pair support, confidence, lift (pairs with at least 10 orders) | See finding above |

Aug 2018 is excluded from model training because it is a partial month.

## 9. Validation
Totals were reconciled across every layer.

| Check | Result |
|---|---|
| Star vs snowflake schema row counts | Match |
| Total item sales, all statuses | R$ 13,591,643.70 in `dw`, `dw_sf`, `mart` and Snowflake |
| Reported sales (delivered, window) | R$ 13,181,027.13 in Excel, Power BI, `mart.Sales` and Snowflake |
| Orders / customers in the window | 96,211 / 93,104 |
| Payments, all orders | R$ 16,008,872.12 in `Fact_Payments`, `mart.Payments_Delivery` and Snowflake |
| Excel workbook | 1,455 formulas recalculated with 0 errors |

## 10. How to reproduce

1. **Set up Python.** Create a virtual environment and install the requirements:
   ```
   pip install -r requirements.txt
   ```
2. **Get the data.** Download the Olist dataset from Kaggle and place the CSV files in `data/raw/` (this folder is not stored in the repo).
3. **Prepare the data.** Run notebooks `01_data_exploration`, `02_data_quality` and `03_cleaning`. They write the cleaned files to `data/clean/`.
4. **Build the warehouse in SQL Server (SSMS).** Run the scripts in `sql/` in this order:
   ```
   01_schema_dw (source tables).sql
   03_star_schema.sql
   04_snowflake_schema_build.sql
   06_fk_constraints_facts.sql
   05_mart_views_build.sql
   ```
   Run notebook `04_sql_server_load` between scripts 01 and 03 to load the cleaned data.
5. **Copy to Snowflake.** Set your credentials as environment variables, then run `05_snowflake_load` and `06_incremental_load`:
   ```
   $env:SNOWFLAKE_ACCOUNT="your-account"
   $env:SNOWFLAKE_USER="your-user"
   ```
   The password is requested at run time and is never stored.
6. **Run the analysis.** Run notebooks `07_eda`, `08_rfm_churn_revenue`, `09_excel_export` and `10_forecast_anomaly_basket`.
7. **Open the reports.** The Excel workbook is in `excel/`, the Power BI file is in `powerbi/`, and the written reports are in `reports/`.

**Security:** never store credentials in notebooks or in this repository.

## 11. Limitations
- Historical data (2016–2018); no live feed.
- Targets and commission rates are assumptions, not Olist figures.
- Inactivity risk is a recency rule, not a supervised model. With 97% one-time buyers, a predictive churn model would have very few positive examples.
- Forecast history is 19 complete months, too short to learn yearly seasonality; the forecast is a level estimate, not a seasonal model.
- Aug 2018 contains 29 days of data, which affects month-over-month growth.
- The Excel workbook was verified with LibreOffice; the pivot and slicer need Excel 365.

## 12. Author
Rashmi De Silva , BSc (Hons) Information Technology (Data Science), SLIIT.
