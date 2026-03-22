"""
Preprocess Olist CSV datasets into compact columnar JSON for the interactive dashboard.
Sends order-level data so the frontend can cross-filter in real time.
"""
import pandas as pd
import numpy as np
import json

DATA_DIR = "data/olist_datasets/"

print("Loading datasets...")
customers = pd.read_csv(f"{DATA_DIR}olist_customers_dataset.csv")
orders = pd.read_csv(f"{DATA_DIR}olist_orders_dataset.csv")
order_items = pd.read_csv(f"{DATA_DIR}olist_order_items_dataset.csv")
payments = pd.read_csv(f"{DATA_DIR}olist_order_payments_dataset.csv")
reviews = pd.read_csv(f"{DATA_DIR}olist_order_reviews_dataset.csv")
products = pd.read_csv(f"{DATA_DIR}olist_products_dataset.csv")
sellers = pd.read_csv(f"{DATA_DIR}olist_sellers_dataset.csv")
geo = pd.read_csv(f"{DATA_DIR}olist_geolocation_dataset.csv")
translations = pd.read_csv(f"{DATA_DIR}product_category_name_translation.csv")
cat_trans = dict(zip(translations["product_category_name"], translations["product_category_name_english"]))

# Parse dates
for col in ["order_purchase_timestamp", "order_approved_at",
            "order_delivered_carrier_date", "order_delivered_customer_date",
            "order_estimated_delivery_date"]:
    orders[col] = pd.to_datetime(orders[col])

reviews["review_creation_date"] = pd.to_datetime(reviews["review_creation_date"])

# ── Merge everything at order level ──
print("Merging datasets...")

# Orders + Customers
df = orders.merge(customers, on="customer_id", how="left")

# Aggregated payments per order
pay_agg = payments.groupby("order_id").agg(
    total_payment=("payment_value", "sum"),
    payment_type=("payment_type", "first")
).reset_index()
df = df.merge(pay_agg, on="order_id", how="left")

# Aggregated items per order + primary category
items_ext = order_items.merge(products[["product_id", "product_category_name"]], on="product_id", how="left")
# Primary category = category with highest revenue in that order
primary_cat = items_ext.sort_values("price", ascending=False).drop_duplicates("order_id")[["order_id", "product_category_name"]]
primary_cat.columns = ["order_id", "primary_category"]

item_agg = order_items.groupby("order_id").agg(
    total_order_value=("price", "sum"),
    total_freight_value=("freight_value", "sum"),
    item_count=("order_item_id", "count")
).reset_index()
df = df.merge(item_agg, on="order_id", how="left")
df = df.merge(primary_cat, on="order_id", how="left")

# Reviews per order
rev_agg = reviews.groupby("order_id").agg(
    review_score=("review_score", "mean"),
    has_comment=("review_comment_message", lambda x: int(x.notna().any()))
).reset_index()
df = df.merge(rev_agg, on="order_id", how="left")

# ── Derived columns ──
df["order_month"] = df["order_purchase_timestamp"].dt.to_period("M").astype(str)
df["day_of_week"] = df["order_purchase_timestamp"].dt.dayofweek  # 0=Mon
df["is_delivered_on_time"] = (
    df["order_delivered_customer_date"] <= df["order_estimated_delivery_date"]
).astype(float)
df.loc[df["order_delivered_customer_date"].isna() | df["order_estimated_delivery_date"].isna(), "is_delivered_on_time"] = np.nan

# New vs repeat
first_order = df.groupby("customer_unique_id")["order_purchase_timestamp"].min().reset_index()
first_order.columns = ["customer_unique_id", "first_order_ts"]
df = df.merge(first_order, on="customer_unique_id", how="left")
df["is_new"] = (df["order_purchase_timestamp"] == df["first_order_ts"]).astype(int)

# Translate category
df["category_en"] = df["primary_category"].map(cat_trans).fillna(df["primary_category"]).fillna("unknown")

# Event classification
def classify_event(ts):
    if pd.isna(ts):
        return "Other"
    m, d = ts.month, ts.day
    if m == 5 and 7 <= d <= 20:
        return "Mother's/Father's Day"
    if m == 8 and 1 <= d <= 20:
        return "Mother's/Father's Day"
    if m == 11 and 20 <= d <= 30:
        return "Black Friday"
    if m == 12:
        return "Christmas"
    if m == 6 and 1 <= d <= 15:
        return "Valentine's Day"
    return "Other"

df["event_type"] = df["order_purchase_timestamp"].apply(classify_event)

# Review month (for the reviews time chart — use review creation date)
reviews["review_month"] = reviews["review_creation_date"].dt.to_period("M").astype(str)

# ── Build dimension dictionaries ──
print("Building columnar format...")

months = sorted(df["order_month"].dropna().unique().tolist())
states = sorted(df["customer_state"].dropna().unique().tolist())
categories = sorted(df["category_en"].dropna().unique().tolist())
payment_types = sorted(df["payment_type"].dropna().unique().tolist())
statuses = sorted(df["order_status"].dropna().unique().tolist())
events = sorted(df["event_type"].dropna().unique().tolist())
day_names = ["Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"]

month_idx = {v: i for i, v in enumerate(months)}
state_idx = {v: i for i, v in enumerate(states)}
cat_idx = {v: i for i, v in enumerate(categories)}
pay_idx = {v: i for i, v in enumerate(payment_types)}
status_idx = {v: i for i, v in enumerate(statuses)}
event_idx = {v: i for i, v in enumerate(events)}

# ── Columnar order data ──
n = len(df)
print(f"Total orders: {n}")

def safe_idx(val, mapping, default=-1):
    if pd.isna(val):
        return default
    return mapping.get(val, default)

order_data = {
    "month":          [safe_idx(v, month_idx) for v in df["order_month"]],
    "state":          [safe_idx(v, state_idx) for v in df["customer_state"]],
    "category":       [safe_idx(v, cat_idx) for v in df["category_en"]],
    "payment":        [safe_idx(v, pay_idx) for v in df["payment_type"]],
    "status":         [safe_idx(v, status_idx) for v in df["order_status"]],
    "event":          [safe_idx(v, event_idx) for v in df["event_type"]],
    "day":            df["day_of_week"].fillna(-1).astype(int).tolist(),
    "total_payment":  [round(v, 2) if not pd.isna(v) else 0 for v in df["total_payment"]],
    "order_value":    [round(v, 2) if not pd.isna(v) else 0 for v in df["total_order_value"]],
    "freight_value":  [round(v, 2) if not pd.isna(v) else 0 for v in df["total_freight_value"]],
    "on_time":        [int(v) if not pd.isna(v) else -1 for v in df["is_delivered_on_time"]],
    "review_score":   [int(round(v)) if not pd.isna(v) else 0 for v in df["review_score"]],
    "has_comment":    [int(v) if not pd.isna(v) else 0 for v in df["has_comment"]],
    "is_new":         df["is_new"].tolist(),
    "customer_uid":   df["customer_unique_id"].tolist(),
}

# ── Review-level data for review time chart ──
review_months = sorted(reviews["review_month"].dropna().unique().tolist())
rev_month_idx = {v: i for i, v in enumerate(review_months)}
review_data = {
    "month": [safe_idx(v, rev_month_idx) for v in reviews["review_month"]],
    "score": reviews["review_score"].fillna(0).astype(int).tolist(),
    "has_comment": reviews["review_comment_message"].notna().astype(int).tolist(),
    "message": [str(v)[:120] if pd.notna(v) else None for v in reviews["review_comment_message"]],
    "date": [str(v)[:19] for v in reviews["review_creation_date"]],
    "order_id": reviews["order_id"].tolist(),
}

# Map review order_ids to order indices for filtering
order_id_list = df["order_id"].tolist()
order_id_to_idx = {oid: i for i, oid in enumerate(order_id_list)}
review_data["order_idx"] = [order_id_to_idx.get(oid, -1) for oid in review_data["order_id"]]
del review_data["order_id"]

# ── Geo data (pre-aggregated, top 500) ──
geo_avg = geo.groupby("geolocation_zip_code_prefix").agg(
    lat=("geolocation_lat", "mean"),
    lng=("geolocation_lng", "mean")
).reset_index()
geo_avg["geolocation_zip_code_prefix"] = geo_avg["geolocation_zip_code_prefix"].astype(str).str.zfill(5)

cust_zip = df.groupby("customer_zip_code_prefix").agg(
    spend=("total_payment", "sum"),
    state=("customer_state", "first")
).reset_index()
cust_zip["customer_zip_code_prefix"] = cust_zip["customer_zip_code_prefix"].astype(str).str.zfill(5)
geo_spend = cust_zip.merge(geo_avg, left_on="customer_zip_code_prefix",
                            right_on="geolocation_zip_code_prefix", how="inner")
geo_spend = geo_spend.sort_values("spend", ascending=False).head(500)

geo_out = {
    "lat": [round(v, 4) for v in geo_spend["lat"]],
    "lng": [round(v, 4) for v in geo_spend["lng"]],
    "spend": [round(v, 2) for v in geo_spend["spend"]],
    "state": geo_spend["state"].tolist()
}

# ── Market distribution (for bubble chart) ──
items_ext["category_en"] = items_ext["product_category_name"].map(cat_trans).fillna(items_ext["product_category_name"])
market = items_ext.groupby("category_en").agg(
    revenue=("price", "sum"),
    product_count=("product_id", "count"),
    seller_count=("seller_id", "nunique")
).reset_index()
market = market.dropna(subset=["category_en"])

# ── Top customers (static, for table) ──
top_cust = df.groupby("customer_unique_id").agg(
    total_spent=("total_payment", "sum"),
    order_count=("order_id", "nunique"),
).reset_index().sort_values("total_spent", ascending=False).head(100)
cust_reviews = reviews.merge(df[["order_id", "customer_unique_id"]], on="order_id")
cust_avg_rev = cust_reviews.groupby("customer_unique_id")["review_score"].mean().reset_index()
cust_avg_rev.columns = ["customer_unique_id", "avg_review"]
top_cust = top_cust.merge(cust_avg_rev, on="customer_unique_id", how="left")

# RFM for top customers
now = df["order_purchase_timestamp"].max()
rfm_all = df.groupby("customer_unique_id").agg(
    recency=("order_purchase_timestamp", lambda x: (now - x.max()).days),
    frequency=("order_id", "nunique"),
    monetary=("total_payment", "sum")
).reset_index()
rfm_all["r_score"] = pd.qcut(rfm_all["recency"], 5, labels=[5,4,3,2,1]).astype(int)
rfm_all["f_score"] = pd.cut(rfm_all["frequency"], bins=[0,1,2,3,5,100], labels=[1,2,3,4,5]).astype(int)
rfm_all["m_score"] = pd.qcut(rfm_all["monetary"], 5, labels=[1,2,3,4,5]).astype(int)
rfm_all["rfm_score"] = ((rfm_all["r_score"] + rfm_all["f_score"] + rfm_all["m_score"]) / 3).round(2)

def rfm_segment(row):
    r, f, m = row["r_score"], row["f_score"], row["m_score"]
    if r >= 4 and f >= 4 and m >= 4: return "Champions"
    if r >= 3 and f >= 3 and m >= 3: return "Loyal Customers"
    if r >= 4 and f <= 2: return "Recent Customers"
    if r >= 3 and f >= 1 and m >= 2: return "Promising"
    if r <= 2 and f >= 3 and m >= 3: return "Can't Lose Them"
    if r <= 2 and f >= 2: return "At Risk"
    if r <= 2 and f <= 1 and m <= 2: return "Lost"
    if r <= 3 and f <= 2 and m <= 2: return "Hibernating"
    return "Needs Attention"

rfm_all["segment"] = rfm_all.apply(rfm_segment, axis=1)

top_cust = top_cust.merge(rfm_all[["customer_unique_id", "rfm_score"]], on="customer_unique_id", how="left")

top_cust_list = []
for _, r in top_cust.iterrows():
    top_cust_list.append({
        "id": r["customer_unique_id"][:14] + "...",
        "spent": round(r["total_spent"], 2),
        "orders": int(r["order_count"]),
        "review": round(r["avg_review"], 1) if pd.notna(r["avg_review"]) else None,
        "rfm": float(r["rfm_score"]) if pd.notna(r["rfm_score"]) else None
    })

# RFM segment aggregation
seg_agg = rfm_all.merge(
    df.groupby("customer_unique_id")["total_payment"].sum().reset_index(),
    on="customer_unique_id"
)
seg_summary = seg_agg.groupby("segment").agg(
    revenue=("total_payment", "sum"),
    count=("customer_unique_id", "count")
).reset_index()
seg_list = [{"segment": r["segment"], "revenue": round(r["revenue"], 2), "count": int(r["count"])}
            for _, r in seg_summary.iterrows()]

# ── Assemble final output ──
output = {
    "dims": {
        "months": months,
        "states": states,
        "categories": categories,
        "payments": payment_types,
        "statuses": statuses,
        "events": events,
        "days": day_names,
        "review_months": review_months,
    },
    "orders": order_data,
    "reviews": review_data,
    "geo": geo_out,
    "market": {
        "name": market["category_en"].tolist(),
        "revenue": [round(v, 2) for v in market["revenue"]],
        "products": market["product_count"].astype(int).tolist(),
        "sellers": market["seller_count"].astype(int).tolist(),
    },
    "top_customers": top_cust_list,
    "segments": seg_list,
}

# Save
output_path = "dashboard_data.json"
with open(output_path, "w", encoding="utf-8") as f:
    json.dump(output, f, ensure_ascii=False)

size_kb = round(len(json.dumps(output, ensure_ascii=False)) / 1024, 1)
print(f"\nDone! Saved to {output_path} ({size_kb} KB)")
print(f"Orders: {n}, Reviews: {len(reviews)}, Geo points: {len(geo_spend)}")
