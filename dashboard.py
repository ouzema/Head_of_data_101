import streamlit as st
import pandas as pd
import numpy as np
import plotly.express as px
import plotly.graph_objects as go
from plotly.subplots import make_subplots
from wordcloud import WordCloud
import matplotlib.pyplot as plt
import re
import nltk
from nltk.corpus import stopwords
from nltk.stem import PorterStemmer
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.naive_bayes import MultinomialNB
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score, f1_score
import warnings
warnings.filterwarnings("ignore")

# ── Page config ────────────────────────────────────────────────────────────────
st.set_page_config(
    page_title="Olist E-Commerce Dashboard",
    page_icon="🛒",
    layout="wide",
    initial_sidebar_state="expanded",
)

# ── Styling ────────────────────────────────────────────────────────────────────
st.markdown("""
<style>
    .block-container { padding-top: 1.5rem; }
    .metric-card {
        background: #f8f9fa;
        border-radius: 10px;
        padding: 1rem 1.5rem;
        border-left: 4px solid #3498DB;
    }
    h1 { color: #2C3E50; }
    h2 { color: #2C3E50; border-bottom: 2px solid #3498DB; padding-bottom: 4px; }
    h3 { color: #34495E; }
</style>
""", unsafe_allow_html=True)

RAW_PATH = "/workspace/data/olist_datasets/"

# ── Data loading ───────────────────────────────────────────────────────────────
@st.cache_data
def load_data():
    df_customer     = pd.read_csv(RAW_PATH + "olist_customers_dataset.csv")
    df_orders       = pd.read_csv(RAW_PATH + "olist_orders_dataset.csv")
    df_order_items  = pd.read_csv(RAW_PATH + "olist_order_items_dataset.csv")
    df_order_payments = pd.read_csv(RAW_PATH + "olist_order_payments_dataset.csv")
    df_order_reviews  = pd.read_csv(RAW_PATH + "olist_order_reviews_dataset.csv")
    df_products     = pd.read_csv(RAW_PATH + "olist_products_dataset.csv")
    df_sellers      = pd.read_csv(RAW_PATH + "olist_sellers_dataset.csv")

    # Master merge
    df = df_orders.merge(df_customer, on="customer_id", how="left")
    df = df.merge(df_order_items, on="order_id", how="left")
    df = df.merge(df_products, on="product_id", how="left")
    df = df.merge(df_sellers, on="seller_id", how="left")
    df = df.merge(df_order_reviews, on="order_id", how="left")
    df = df.merge(df_order_payments, on="order_id", how="left")

    # Datetime
    df["order_purchase_timestamp"]      = pd.to_datetime(df["order_purchase_timestamp"])
    df["order_delivered_customer_date"] = pd.to_datetime(df["order_delivered_customer_date"])

    # Derived columns
    df["delivery_time"] = (df["order_delivered_customer_date"] - df["order_purchase_timestamp"]).dt.days
    df["year"]           = df["order_purchase_timestamp"].dt.year
    df["month"]          = df["order_purchase_timestamp"].dt.month
    df["hour"]           = df["order_purchase_timestamp"].dt.hour
    df["day_of_week"]    = df["order_purchase_timestamp"].dt.dayofweek + 1
    df["year_month"]     = df["order_purchase_timestamp"].dt.to_period("M").astype(str)
    df["is_delivered"]   = (df["order_status"] == "delivered").astype(int)

    return df, df_order_reviews

@st.cache_data
def preprocess_reviews(df_order_reviews):
    nltk.download("stopwords", quiet=True)
    nltk.download("punkt", quiet=True)
    nltk.download("punkt_tab", quiet=True)

    df_reviews = df_order_reviews.dropna(subset=["review_comment_message"]).copy()
    df_reviews["sentiment"] = df_reviews["review_score"].apply(
        lambda s: "positive" if s >= 4 else ("negative" if s < 3 else "neutral")
    )

    stop_words = set(stopwords.words("portuguese"))
    stemmer = PorterStemmer()

    def preprocess(text):
        if not isinstance(text, str):
            return ""
        text = text.lower()
        text = re.sub(r"[^a-zA-Z\s]", "", text)
        tokens = text.split()
        tokens = [stemmer.stem(w) for w in tokens if w not in stop_words]
        return " ".join(tokens)

    df_reviews["cleaned_comment"] = df_reviews["review_comment_message"].apply(preprocess)
    return df_reviews

@st.cache_resource
def train_models(df_reviews):
    X = df_reviews["cleaned_comment"]
    y = df_reviews["sentiment"]

    tfidf = TfidfVectorizer(max_features=5000)
    X_tfidf = tfidf.fit_transform(X)
    X_train, X_test, y_train, y_test = train_test_split(X_tfidf, y, test_size=0.2, random_state=42)

    nb  = MultinomialNB()
    lr  = LogisticRegression(max_iter=1000, random_state=42)
    rf  = RandomForestClassifier(n_estimators=100, random_state=42, n_jobs=-1)

    nb.fit(X_train, y_train)
    lr.fit(X_train, y_train)
    rf.fit(X_train, y_train)

    results = {
        "Naive Bayes":         {"acc": accuracy_score(y_test, nb.predict(X_test)),
                                "f1":  f1_score(y_test, nb.predict(X_test), average="weighted")},
        "Logistic Regression": {"acc": accuracy_score(y_test, lr.predict(X_test)),
                                "f1":  f1_score(y_test, lr.predict(X_test), average="weighted")},
        "Random Forest":       {"acc": accuracy_score(y_test, rf.predict(X_test)),
                                "f1":  f1_score(y_test, rf.predict(X_test), average="weighted")},
    }
    return results, tfidf, lr

# ── Load ───────────────────────────────────────────────────────────────────────
with st.spinner("Loading data..."):
    df, df_order_reviews = load_data()

# ── Sidebar ────────────────────────────────────────────────────────────────────
st.sidebar.image("https://upload.wikimedia.org/wikipedia/commons/thumb/0/0e/Olist_logo.svg/320px-Olist_logo.svg.png", width=160)
st.sidebar.title("Navigation")

PAGES = [
    "🏠 Overview",
    "📦 Orders & Revenue",
    "⭐ Reviews & Sentiment",
    "🚚 Delivery Analysis",
    "🗺️ Geographic View",
    "🤖 ML Models",
]
page = st.sidebar.radio("", PAGES, label_visibility="collapsed")

st.sidebar.markdown("---")
st.sidebar.markdown("**Filters**")
years = sorted(df["year"].dropna().unique().tolist())
selected_years = st.sidebar.multiselect("Year", years, default=years)

# Apply year filter
dff = df[df["year"].isin(selected_years)] if selected_years else df

COLORS = px.colors.qualitative.Set2

# ══════════════════════════════════════════════════════════════════════════════
# PAGE 1 — OVERVIEW
# ══════════════════════════════════════════════════════════════════════════════
if page == "🏠 Overview":
    st.title("🛒 Olist E-Commerce — Dashboard Report")
    st.markdown("Brazilian e-commerce platform analysis · 2016–2018")
    st.markdown("---")

    # KPI cards
    total_orders   = dff["order_id"].nunique()
    total_revenue  = dff["payment_value"].sum()
    avg_rating     = dff["review_score"].mean()
    avg_delivery   = dff["delivery_time"].mean()
    total_sellers  = dff["seller_id"].nunique()
    total_customers = dff["customer_unique_id"].nunique()

    c1, c2, c3, c4, c5, c6 = st.columns(6)
    c1.metric("Total Orders",    f"{total_orders:,}")
    c2.metric("Total Revenue",   f"R$ {total_revenue:,.0f}")
    c3.metric("Avg Rating",      f"{avg_rating:.2f} ⭐")
    c4.metric("Avg Delivery",    f"{avg_delivery:.1f} days")
    c5.metric("Unique Sellers",  f"{total_sellers:,}")
    c6.metric("Unique Customers",f"{total_customers:,}")

    st.markdown("---")

    col1, col2 = st.columns(2)

    # Orders over time
    with col1:
        st.subheader("📈 Orders Over Time")
        orders_time = dff.groupby("year_month")["order_id"].nunique().reset_index()
        orders_time.columns = ["Month", "Orders"]
        fig = px.line(orders_time, x="Month", y="Orders", markers=True,
                      color_discrete_sequence=[COLORS[0]])
        fig.update_layout(xaxis_tickangle=-45, height=320)
        st.plotly_chart(fig, use_container_width=True)

    # Orders by state
    with col2:
        st.subheader("🗺️ Orders by State (Top 10)")
        state_orders = dff.groupby("customer_state")["order_id"].nunique().reset_index()
        state_orders.columns = ["State", "Orders"]
        state_orders = state_orders.nlargest(10, "Orders")
        fig = px.bar(state_orders, x="Orders", y="State", orientation="h",
                     color="Orders", color_continuous_scale="Blues")
        fig.update_layout(height=320, yaxis={"categoryorder": "total ascending"})
        st.plotly_chart(fig, use_container_width=True)

    col3, col4 = st.columns(2)

    # Review score distribution
    with col3:
        st.subheader("⭐ Review Score Distribution")
        rev_dist = dff.groupby("review_score")["order_id"].count().reset_index()
        rev_dist.columns = ["Score", "Count"]
        fig = px.bar(rev_dist, x="Score", y="Count",
                     color="Score", color_continuous_scale="RdYlGn")
        fig.update_layout(height=300)
        st.plotly_chart(fig, use_container_width=True)

    # Payment types
    with col4:
        st.subheader("💳 Payment Types")
        pay_counts = dff.groupby("payment_type")["order_id"].count().reset_index()
        pay_counts.columns = ["Payment Type", "Count"]
        fig = px.pie(pay_counts, names="Payment Type", values="Count",
                     hole=0.45, color_discrete_sequence=COLORS)
        fig.update_layout(height=300)
        st.plotly_chart(fig, use_container_width=True)


# ══════════════════════════════════════════════════════════════════════════════
# PAGE 2 — ORDERS & REVENUE
# ══════════════════════════════════════════════════════════════════════════════
elif page == "📦 Orders & Revenue":
    st.title("📦 Orders & Revenue Analysis")
    st.markdown("---")

    # Orders by status
    col1, col2 = st.columns(2)
    with col1:
        st.subheader("Order Status Breakdown")
        status_counts = dff["order_status"].value_counts().reset_index()
        status_counts.columns = ["Status", "Count"]
        fig = px.bar(status_counts, x="Status", y="Count",
                     color="Status", color_discrete_sequence=COLORS)
        fig.update_layout(showlegend=False, height=350)
        st.plotly_chart(fig, use_container_width=True)

    with col2:
        st.subheader("2017 vs 2018 Monthly Orders")
        df_years = dff[dff["year"].isin([2017, 2018])]
        monthly = df_years.groupby(["month", "year"])["order_id"].nunique().reset_index()
        monthly.columns = ["Month", "Year", "Orders"]
        monthly["Year"] = monthly["Year"].astype(str)
        fig = px.bar(monthly, x="Month", y="Orders", barmode="group",
                     color="Year", color_discrete_sequence=[COLORS[0], COLORS[1]])
        fig.update_layout(height=350)
        st.plotly_chart(fig, use_container_width=True)

    # Revenue over time
    st.subheader("💰 Monthly Revenue Evolution")
    rev_time = dff.groupby("year_month")["payment_value"].sum().reset_index()
    rev_time.columns = ["Month", "Revenue (R$)"]
    fig = px.area(rev_time, x="Month", y="Revenue (R$)",
                  color_discrete_sequence=[COLORS[2]])
    fig.update_layout(xaxis_tickangle=-45, height=320)
    st.plotly_chart(fig, use_container_width=True)

    col3, col4 = st.columns(2)

    # Top product categories
    with col3:
        st.subheader("🏷️ Top 10 Product Categories")
        cat_counts = dff["product_category_name"].value_counts().head(10).reset_index()
        cat_counts.columns = ["Category", "Orders"]
        fig = px.bar(cat_counts, x="Orders", y="Category", orientation="h",
                     color="Orders", color_continuous_scale="Teal")
        fig.update_layout(height=380, yaxis={"categoryorder": "total ascending"})
        st.plotly_chart(fig, use_container_width=True)

    # Payment type evolution
    with col4:
        st.subheader("💳 Payment Types Over Time")
        pay_evo = dff.groupby(["year_month", "payment_type"])["order_id"].count().reset_index()
        pay_evo.columns = ["Month", "Payment Type", "Count"]
        fig = px.line(pay_evo, x="Month", y="Count", color="Payment Type",
                      markers=False, color_discrete_sequence=COLORS)
        fig.update_layout(xaxis_tickangle=-45, height=380)
        st.plotly_chart(fig, use_container_width=True)

    # Gross profit by category
    st.subheader("📊 Monthly Gross Profit — Top 4 Categories")
    dff2 = dff.copy()
    dff2["gross_profit"] = dff2["payment_value"] - dff2["price"] - dff2["freight_value"]
    top4 = dff2["product_category_name"].value_counts().nlargest(4).index
    profit_df = dff2[dff2["product_category_name"].isin(top4)]
    profit_monthly = profit_df.groupby(["year_month", "product_category_name"])["gross_profit"].sum().reset_index()
    fig = px.line(profit_monthly, x="year_month", y="gross_profit",
                  color="product_category_name", markers=True,
                  color_discrete_sequence=COLORS,
                  labels={"year_month": "Month", "gross_profit": "Gross Profit (R$)",
                          "product_category_name": "Category"})
    fig.update_layout(xaxis_tickangle=-45, height=380)
    st.plotly_chart(fig, use_container_width=True)


# ══════════════════════════════════════════════════════════════════════════════
# PAGE 3 — REVIEWS & SENTIMENT
# ══════════════════════════════════════════════════════════════════════════════
elif page == "⭐ Reviews & Sentiment":
    st.title("⭐ Reviews & Sentiment Analysis")
    st.markdown("---")

    col1, col2 = st.columns(2)

    with col1:
        st.subheader("Review Score Distribution")
        rev_dist = dff["review_score"].dropna().value_counts().sort_index().reset_index()
        rev_dist.columns = ["Score", "Count"]
        fig = px.bar(rev_dist, x="Score", y="Count",
                     color="Score", color_continuous_scale="RdYlGn",
                     labels={"Score": "Review Score (1–5)"})
        fig.update_layout(height=340, showlegend=False)
        st.plotly_chart(fig, use_container_width=True)

    with col2:
        st.subheader("Sentiment Categories")
        def categorize(s):
            if s >= 4:   return "Positive"
            if s < 3:    return "Negative"
            return "Neutral"
        sent_counts = dff["review_score"].dropna().apply(categorize).value_counts().reset_index()
        sent_counts.columns = ["Sentiment", "Count"]
        fig = px.pie(sent_counts, names="Sentiment", values="Count", hole=0.4,
                     color="Sentiment",
                     color_map={"Positive": "#2ECC71", "Neutral": "#F1C40F", "Negative": "#E74C3C"})
        fig.update_layout(height=340)
        st.plotly_chart(fig, use_container_width=True)

    # Word clouds
    st.subheader("☁️ Word Clouds")
    col3, col4 = st.columns(2)

    neg_text = " ".join(
        df_order_reviews[df_order_reviews["review_score"] <= 2]["review_comment_message"].dropna().tolist()
    )
    pos_text = " ".join(
        df_order_reviews[df_order_reviews["review_score"] >= 4]["review_comment_message"].dropna().tolist()
    )

    with col3:
        st.markdown("**Negative Reviews (1–2 ⭐)**")
        wc = WordCloud(width=700, height=350, background_color="white",
                       colormap="Reds", random_state=42).generate(neg_text)
        fig_wc, ax = plt.subplots(figsize=(7, 3.5))
        ax.imshow(wc, interpolation="bilinear")
        ax.axis("off")
        st.pyplot(fig_wc)

    with col4:
        st.markdown("**Positive Reviews (4–5 ⭐)**")
        wc = WordCloud(width=700, height=350, background_color="white",
                       colormap="Greens", random_state=42).generate(pos_text)
        fig_wc, ax = plt.subplots(figsize=(7, 3.5))
        ax.imshow(wc, interpolation="bilinear")
        ax.axis("off")
        st.pyplot(fig_wc)

    # Avg review by product category
    st.subheader("📦 Average Review Score by Product Category (Top 10)")
    cat_rating = (dff.groupby("product_category_name")["review_score"]
                  .agg(["mean", "count"]).reset_index())
    cat_rating.columns = ["Category", "Avg Score", "Count"]
    cat_rating = cat_rating[cat_rating["Count"] >= 500].nlargest(10, "Avg Score")
    fig = px.bar(cat_rating, x="Avg Score", y="Category", orientation="h",
                 color="Avg Score", color_continuous_scale="RdYlGn",
                 range_color=[3.5, 5])
    fig.update_layout(height=380, yaxis={"categoryorder": "total ascending"})
    st.plotly_chart(fig, use_container_width=True)


# ══════════════════════════════════════════════════════════════════════════════
# PAGE 4 — DELIVERY ANALYSIS
# ══════════════════════════════════════════════════════════════════════════════
elif page == "🚚 Delivery Analysis":
    st.title("🚚 Delivery Analysis")
    st.markdown("---")

    col1, col2, col3 = st.columns(3)
    delivered = dff[dff["order_status"] == "delivered"]
    col1.metric("Avg Delivery Time", f"{delivered['delivery_time'].mean():.1f} days")
    col2.metric("Median Delivery Time", f"{delivered['delivery_time'].median():.1f} days")
    on_time_pct = (delivered["delivery_time"] <=
                   (pd.to_datetime(delivered["order_estimated_delivery_date"]) -
                    delivered["order_purchase_timestamp"]).dt.days).mean() * 100
    col3.metric("On-Time Delivery", f"{on_time_pct:.1f}%")

    st.markdown("---")

    col1, col2 = st.columns(2)

    with col1:
        st.subheader("Delivery Time by Product Category")
        # Filter categories with enough data
        threshold = 2000
        cat_counts = dff["product_category_name"].value_counts()
        valid_cats = cat_counts[cat_counts >= threshold].index
        dff_cat = dff[dff["product_category_name"].isin(valid_cats)]
        cat_delivery = (dff_cat.groupby("product_category_name")["delivery_time"]
                        .median().sort_values(ascending=False).head(12).reset_index())
        cat_delivery.columns = ["Category", "Median Delivery (days)"]
        fig = px.bar(cat_delivery, x="Median Delivery (days)", y="Category",
                     orientation="h", color="Median Delivery (days)",
                     color_continuous_scale="RdYlGn_r")
        fig.update_layout(height=400, yaxis={"categoryorder": "total ascending"})
        st.plotly_chart(fig, use_container_width=True)

    with col2:
        st.subheader("Delivery Time by Day of Purchase")
        days_label = {1: "Mon", 2: "Tue", 3: "Wed", 4: "Thu", 5: "Fri", 6: "Sat", 7: "Sun"}
        day_delivery = (dff.groupby("day_of_week")["delivery_time"]
                        .median().reset_index())
        day_delivery.columns = ["Day", "Median Delivery (days)"]
        day_delivery["Day Name"] = day_delivery["Day"].map(days_label)
        fig = px.bar(day_delivery, x="Day Name", y="Median Delivery (days)",
                     color="Median Delivery (days)", color_continuous_scale="Blues",
                     category_orders={"Day Name": ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]})
        fig.update_layout(height=400)
        st.plotly_chart(fig, use_container_width=True)

    col3, col4 = st.columns(2)

    with col3:
        st.subheader("Avg Delivery Time by Month")
        monthly_delivery = (dff.groupby("month")["delivery_time"]
                            .mean().reset_index())
        monthly_delivery.columns = ["Month", "Avg Delivery (days)"]
        fig = px.bar(monthly_delivery, x="Month", y="Avg Delivery (days)",
                     color="Avg Delivery (days)", color_continuous_scale="Oranges")
        fig.update_layout(height=350)
        st.plotly_chart(fig, use_container_width=True)

    with col4:
        st.subheader("Delivery Time vs Review Score")
        scatter_df = dff[["delivery_time", "review_score"]].dropna()
        scatter_df = scatter_df[scatter_df["delivery_time"].between(0, 60)]
        avg_per_score = scatter_df.groupby("review_score")["delivery_time"].mean().reset_index()
        avg_per_score.columns = ["Review Score", "Avg Delivery (days)"]
        fig = px.bar(avg_per_score, x="Review Score", y="Avg Delivery (days)",
                     color="Review Score", color_continuous_scale="RdYlGn",
                     text_auto=".1f")
        fig.update_layout(height=350)
        st.plotly_chart(fig, use_container_width=True)

    # Delivery time distribution
    st.subheader("📊 Delivery Time Distribution")
    delivery_data = dff["delivery_time"].dropna()
    delivery_data = delivery_data[delivery_data.between(0, 60)]
    fig = px.histogram(delivery_data, nbins=60, color_discrete_sequence=[COLORS[0]],
                       labels={"value": "Delivery Time (days)", "count": "Orders"})
    fig.update_layout(height=320)
    st.plotly_chart(fig, use_container_width=True)


# ══════════════════════════════════════════════════════════════════════════════
# PAGE 5 — GEOGRAPHIC VIEW
# ══════════════════════════════════════════════════════════════════════════════
elif page == "🗺️ Geographic View":
    st.title("🗺️ Geographic View — Brazil")
    st.markdown("---")

    STATE_COORDS = {
        "AC": [-8.77, -70.55], "AL": [-9.71, -36.56], "AP": [1.41, -51.77],
        "AM": [-3.47, -65.10], "BA": [-12.96, -38.51], "CE": [-3.71, -38.54],
        "DF": [-15.83, -47.86], "ES": [-19.19, -40.34], "GO": [-16.64, -49.31],
        "MA": [-2.55, -44.30], "MT": [-12.64, -55.42], "MS": [-20.51, -54.54],
        "MG": [-18.10, -44.38], "PA": [-1.45, -48.50], "PB": [-7.06, -35.55],
        "PR": [-24.89, -51.55], "PE": [-8.28, -35.07], "PI": [-5.09, -42.80],
        "RJ": [-22.90, -43.20], "RN": [-5.22, -36.52], "RS": [-30.03, -51.22],
        "RO": [-10.83, -63.34], "RR": [2.82, -60.67],  "SC": [-27.33, -49.44],
        "SP": [-23.55, -46.63], "SE": [-10.90, -37.07], "TO": [-10.25, -48.25],
    }

    state_orders = dff.groupby("customer_state").agg(
        Orders=("order_id", "nunique"),
        Revenue=("payment_value", "sum"),
        Avg_Rating=("review_score", "mean"),
        Avg_Delivery=("delivery_time", "mean"),
    ).reset_index()
    state_orders.columns = ["State", "Orders", "Revenue (R$)", "Avg Rating", "Avg Delivery (days)"]
    state_orders["Lat"] = state_orders["State"].map(lambda s: STATE_COORDS.get(s, [None, None])[0])
    state_orders["Lon"] = state_orders["State"].map(lambda s: STATE_COORDS.get(s, [None, None])[1])
    state_orders = state_orders.dropna(subset=["Lat", "Lon"])

    metric = st.selectbox("Color map by:", ["Orders", "Revenue (R$)", "Avg Rating", "Avg Delivery (days)"])

    fig = px.scatter_geo(
        state_orders, lat="Lat", lon="Lon", size="Orders",
        color=metric, color_continuous_scale="Blues",
        hover_name="State",
        hover_data={"Orders": True, "Revenue (R$)": ":,.0f",
                    "Avg Rating": ":.2f", "Avg Delivery (days)": ":.1f",
                    "Lat": False, "Lon": False},
        projection="natural earth",
        scope="south america",
        title=f"Brazil — {metric} by State",
    )
    fig.update_layout(height=520, geo=dict(showland=True, landcolor="#e8f5e9",
                                           showocean=True, oceancolor="#e3f2fd"))
    st.plotly_chart(fig, use_container_width=True)

    st.subheader("State-Level Summary Table")
    display_df = state_orders.drop(columns=["Lat", "Lon"]).sort_values("Orders", ascending=False)
    display_df["Revenue (R$)"] = display_df["Revenue (R$)"].map("{:,.0f}".format)
    display_df["Avg Rating"]   = display_df["Avg Rating"].map("{:.2f}".format)
    display_df["Avg Delivery (days)"] = display_df["Avg Delivery (days)"].map("{:.1f}".format)
    st.dataframe(display_df, use_container_width=True, hide_index=True)


# ══════════════════════════════════════════════════════════════════════════════
# PAGE 6 — ML MODELS
# ══════════════════════════════════════════════════════════════════════════════
elif page == "🤖 ML Models":
    st.title("🤖 ML Models — Sentiment Analysis")
    st.markdown("Three classifiers trained on Portuguese customer review text.")
    st.markdown("---")

    with st.spinner("Training models (first run only, then cached)..."):
        df_reviews = preprocess_reviews(df_order_reviews)
        model_results, tfidf_vec, lr_model = train_models(df_reviews)

    col1, col2, col3 = st.columns(3)
    for (name, scores), col in zip(model_results.items(), [col1, col2, col3]):
        col.metric(f"{name}", f"Acc: {scores['acc']:.2%}", f"F1: {scores['f1']:.2%}")

    st.markdown("---")

    # Accuracy comparison
    col_a, col_b = st.columns(2)
    with col_a:
        st.subheader("Accuracy Comparison")
        acc_df = pd.DataFrame([
            {"Model": k, "Accuracy": v["acc"]} for k, v in model_results.items()
        ])
        fig = px.bar(acc_df, x="Model", y="Accuracy", text_auto=".2%",
                     color="Accuracy", color_continuous_scale="Blues",
                     range_y=[0.75, 0.90])
        fig.update_layout(height=350, showlegend=False)
        st.plotly_chart(fig, use_container_width=True)

    with col_b:
        st.subheader("F1 Score Comparison")
        f1_df = pd.DataFrame([
            {"Model": k, "F1 Score": v["f1"]} for k, v in model_results.items()
        ])
        fig = px.bar(f1_df, x="Model", y="F1 Score", text_auto=".2%",
                     color="F1 Score", color_continuous_scale="Greens",
                     range_y=[0.75, 0.90])
        fig.update_layout(height=350, showlegend=False)
        st.plotly_chart(fig, use_container_width=True)

    # Sentiment distribution
    st.subheader("Sentiment Distribution in Dataset")
    sent_dist = df_reviews["sentiment"].value_counts().reset_index()
    sent_dist.columns = ["Sentiment", "Count"]
    fig = px.bar(sent_dist, x="Sentiment", y="Count",
                 color="Sentiment",
                 color_map={"positive": "#2ECC71", "neutral": "#F1C40F", "negative": "#E74C3C"},
                 text_auto=True)
    fig.update_layout(height=320)
    st.plotly_chart(fig, use_container_width=True)

    # Live predictor
    st.markdown("---")
    st.subheader("🔮 Try the Model — Live Prediction")
    user_review = st.text_area("Enter a review in Portuguese:", placeholder="Ex: O produto chegou antes do prazo, muito bom!")
    if user_review:
        from nltk.corpus import stopwords
        from nltk.stem import PorterStemmer
        stop_words = set(stopwords.words("portuguese"))
        stemmer = PorterStemmer()
        text = re.sub(r"[^a-zA-Z\s]", "", user_review.lower())
        tokens = [stemmer.stem(w) for w in text.split() if w not in stop_words]
        cleaned = " ".join(tokens)
        vec = tfidf_vec.transform([cleaned])
        pred = lr_model.predict(vec)[0]
        proba = lr_model.predict_proba(vec)[0]
        classes = lr_model.classes_

        emoji = {"positive": "😊 Positive", "neutral": "😐 Neutral", "negative": "😞 Negative"}
        st.success(f"**Predicted sentiment: {emoji.get(pred, pred)}**  |  Confidence: {max(proba):.0%}")

        prob_df = pd.DataFrame({"Sentiment": classes, "Probability": proba})
        fig = px.bar(prob_df, x="Sentiment", y="Probability", text_auto=".0%",
                     color="Sentiment",
                     color_map={"positive": "#2ECC71", "neutral": "#F1C40F", "negative": "#E74C3C"},
                     range_y=[0, 1])
        fig.update_layout(height=280, showlegend=False)
        st.plotly_chart(fig, use_container_width=True)
