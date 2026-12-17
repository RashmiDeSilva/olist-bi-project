USE olist;
GO
-- Fact_Order_Items
ALTER TABLE dw_sf.Fact_Order_Items WITH CHECK ADD CONSTRAINT FK_FOI_Product  FOREIGN KEY (product_key)       REFERENCES dw_sf.Dim_Product(product_key);
ALTER TABLE dw_sf.Fact_Order_Items WITH CHECK ADD CONSTRAINT FK_FOI_Seller   FOREIGN KEY (seller_key)        REFERENCES dw_sf.Dim_Seller(seller_key);
ALTER TABLE dw_sf.Fact_Order_Items WITH CHECK ADD CONSTRAINT FK_FOI_Customer FOREIGN KEY (customer_key)      REFERENCES dw_sf.Dim_Customer(customer_key);
ALTER TABLE dw_sf.Fact_Order_Items WITH CHECK ADD CONSTRAINT FK_FOI_Status   FOREIGN KEY (order_status_key)  REFERENCES dw_sf.Dim_Order_Status(order_status_key);
ALTER TABLE dw_sf.Fact_Order_Items WITH CHECK ADD CONSTRAINT FK_FOI_Date     FOREIGN KEY (purchase_date_key) REFERENCES dw_sf.Dim_Date(date_key);
-- Fact_Orders
ALTER TABLE dw_sf.Fact_Orders WITH CHECK ADD CONSTRAINT FK_FO_Customer  FOREIGN KEY (customer_key)       REFERENCES dw_sf.Dim_Customer(customer_key);
ALTER TABLE dw_sf.Fact_Orders WITH CHECK ADD CONSTRAINT FK_FO_Status    FOREIGN KEY (order_status_key)   REFERENCES dw_sf.Dim_Order_Status(order_status_key);
ALTER TABLE dw_sf.Fact_Orders WITH CHECK ADD CONSTRAINT FK_FO_Purchase  FOREIGN KEY (purchase_date_key)  REFERENCES dw_sf.Dim_Date(date_key);
ALTER TABLE dw_sf.Fact_Orders WITH CHECK ADD CONSTRAINT FK_FO_Delivered FOREIGN KEY (delivered_date_key) REFERENCES dw_sf.Dim_Date(date_key);
ALTER TABLE dw_sf.Fact_Orders WITH CHECK ADD CONSTRAINT FK_FO_Estimated FOREIGN KEY (estimated_date_key) REFERENCES dw_sf.Dim_Date(date_key);
-- Fact_Payments
ALTER TABLE dw_sf.Fact_Payments WITH CHECK ADD CONSTRAINT FK_FP_PayType FOREIGN KEY (payment_type_key)  REFERENCES dw_sf.Dim_Payment_Type(payment_type_key);
ALTER TABLE dw_sf.Fact_Payments WITH CHECK ADD CONSTRAINT FK_FP_Date    FOREIGN KEY (purchase_date_key) REFERENCES dw_sf.Dim_Date(date_key);