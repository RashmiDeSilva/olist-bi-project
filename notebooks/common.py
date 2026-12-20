import pandas as pd
from pathlib import Path

CLEAN = Path(__file__).resolve().parent.parent / "data" / "clean"
START, END = "2017-01-01", "2018-09-01"

def load_sales():
    d = {n: pd.read_csv(CLEAN / f"{n}_clean.csv")
         for n in ["orders", "items", "products", "customers"]}
    o = d["orders"]
    o["order_purchase_timestamp"] = pd.to_datetime(o["order_purchase_timestamp"])
    base = (d["items"]
        .merge(o[["order_id", "customer_id", "order_status", "order_purchase_timestamp"]], on="order_id")
        .merge(d["customers"][["customer_id", "customer_unique_id", "customer_state"]], on="customer_id")
        .merge(d["products"][["product_id", "category_english"]], on="product_id"))
    assert len(base) == len(d["items"])
    sales = base[(base.order_status == "delivered")
                 & (base.order_purchase_timestamp >= START)
                 & (base.order_purchase_timestamp < END)].copy()
    sales["month"] = sales.order_purchase_timestamp.dt.to_period("M")
    return sales