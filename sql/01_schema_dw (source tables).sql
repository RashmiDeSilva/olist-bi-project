CREATE DATABASE olist;
GO
USE olist;
GO

CREATE TABLE geolocation (
  geolocation_zip_code_prefix INT PRIMARY KEY,
  lat FLOAT, lng FLOAT, city NVARCHAR(100), state VARCHAR(5));

CREATE TABLE customers (
  customer_id VARCHAR(50) PRIMARY KEY,
  customer_unique_id VARCHAR(50) NOT NULL,
  customer_zip_code_prefix INT,
  customer_city NVARCHAR(100), customer_state VARCHAR(5));

CREATE TABLE sellers (
  seller_id VARCHAR(50) PRIMARY KEY,
  seller_zip_code_prefix INT,
  seller_city NVARCHAR(100), seller_state VARCHAR(5));

CREATE TABLE products (
  product_id VARCHAR(50) PRIMARY KEY,
  product_category_name VARCHAR(100),
  product_name_length FLOAT, product_description_length FLOAT,
  product_photos_qty FLOAT, product_weight_g FLOAT,
  product_length_cm FLOAT, product_height_cm FLOAT, product_width_cm FLOAT,
  category_english VARCHAR(100));

CREATE TABLE orders (
  order_id VARCHAR(50) PRIMARY KEY,
  customer_id VARCHAR(50) NOT NULL REFERENCES customers(customer_id),
  order_status VARCHAR(20),
  order_purchase_timestamp DATETIME2, order_approved_at DATETIME2,
  order_delivered_carrier_date DATETIME2, order_delivered_customer_date DATETIME2,
  order_estimated_delivery_date DATETIME2,
  missing_delivery_date_flag BIT, payment_mismatch_flag BIT);

CREATE TABLE items (
  order_id VARCHAR(50) NOT NULL REFERENCES orders(order_id),
  order_item_id INT NOT NULL,
  product_id VARCHAR(50) REFERENCES products(product_id),
  seller_id VARCHAR(50) REFERENCES sellers(seller_id),
  shipping_limit_date DATETIME2, price FLOAT, freight_value FLOAT,
  item_sales_value FLOAT, item_total_value FLOAT,
  PRIMARY KEY (order_id, order_item_id));

CREATE TABLE payments (
  order_id VARCHAR(50) NOT NULL REFERENCES orders(order_id),
  payment_sequential INT NOT NULL,
  payment_type VARCHAR(30), payment_installments INT, payment_value FLOAT,
  zero_payment_flag BIT,
  PRIMARY KEY (order_id, payment_sequential));

CREATE TABLE reviews (
  review_id VARCHAR(50), order_id VARCHAR(50) REFERENCES orders(order_id),
  review_score INT, review_comment_title NVARCHAR(MAX), review_comment_message NVARCHAR(MAX),
  review_creation_date DATETIME2, review_answer_timestamp DATETIME2);

