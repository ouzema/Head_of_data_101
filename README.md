# Head of Data 101

> **Albert School** — Hands-on Data project covering the full data stack: SQL, Python, Web Scraping, Exploratory Data Analysis, Data Science, and Interactive Dashboarding.

## Project Overview

This repository contains a comprehensive data analysis project built around the **Olist Brazilian E-Commerce** public dataset (~100k orders, 2016–2018). It demonstrates end-to-end data skills from raw data ingestion to interactive visualization.

### What's Inside

| Module | Description | Path |
|--------|-------------|------|
| **SQL** | Basics, aggregates, advanced queries, and data modeling on PostgreSQL | `sql/` |
| **Web Scraping** | Selenium & BeautifulSoup scrapers for real-world websites | `notebooks/hod-webscrapping.ipynb` |
| **Exploratory Data Analysis** | Deep-dive into the Olist dataset with pandas, matplotlib, plotly | `notebooks/hod-olist-analysis.ipynb` |
| **Data Science** | Statistical analysis, RFM segmentation, and predictive modeling | `notebooks/albert-datascience.ipynb` |
| **Interactive Dashboard** | Full BI dashboard (HTML/JS) with cross-filtering on 99k orders | `dashboard_olist.html` |

## Quick Start

### Prerequisites

- Python 3.9+
- pip

### Installation

```bash
# Clone the repository
git clone https://github.com/ouzema/Head_of_data_101.git
cd Head_of_data_101

# Install dependencies
pip install -r requirements.txt
```

### Run the Interactive Dashboard

```bash
# 1. Generate the dashboard data from CSVs
python preprocess_data.py

# 2. Start a local server
python -m http.server 8000

# 3. Open in your browser
#    → http://localhost:8000/dashboard_olist.html
```

See [DASHBOARD_DOCUMENTATION.md](DASHBOARD_DOCUMENTATION.md) for the full dashboard documentation.

### Run the Notebooks

```bash
jupyter lab
```

Or use the Docker setup (see [DOCKER_SETUP.md](DOCKER_SETUP.md)).

## Dashboard Preview

The interactive dashboard features **4 pages** with real-time cross-filtering:

- **Executive Summary** — Revenue trends, top categories, delivery & satisfaction KPIs
- **Customer Summary** — RFM segmentation, geographic heatmap, payment analysis
- **Sales Summary** — Profit margins, day-of-week patterns, seasonal events
- **Reviews Summary** — Score evolution, delivery impact on satisfaction

**Filters available:** Period range, State, Product category, Payment type, Order status — all applied across every chart simultaneously.

## Data

The project uses the [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) containing 9 CSV files (100k+ orders, 32k products, 3k sellers).

```
data/olist_datasets/
├── olist_orders_dataset.csv          # 99,441 orders
├── olist_order_items_dataset.csv     # 112,650 order items
├── olist_order_payments_dataset.csv  # 103,886 payments
├── olist_order_reviews_dataset.csv   # 99,224 reviews
├── olist_customers_dataset.csv       # 99,441 customers
├── olist_products_dataset.csv        # 32,951 products
├── olist_sellers_dataset.csv         # 3,095 sellers
├── olist_geolocation_dataset.csv     # 1,000,163 geo points
└── product_category_name_translation.csv
```

Entity Relationship Diagram: [`data/ERD/olist_erd.png`](data/ERD/olist_erd.png)

## SQL Exercises

Progressive SQL exercises using the Olist dataset on PostgreSQL:

| Level | Topics | File |
|-------|--------|------|
| **Basics** | SELECT, WHERE, ORDER BY, LIMIT, LIKE | `sql/1-basics/` |
| **Aggregates** | GROUP BY, HAVING, COUNT, SUM, AVG, JOINs | `sql/2-aggregates/` |
| **Advanced** | Subqueries, Window functions, CTEs, CASE | `sql/3-advanced/` |
| **Bonus Models** | Customer/Order/Product summary views | `sql/bonus-models/` |

See [sql/POSTGRESQL_SETUP_GUIDE.md](sql/POSTGRESQL_SETUP_GUIDE.md) for database setup instructions.

## Tech Stack

| Technology | Usage |
|-----------|-------|
| **Python** | Data processing, notebooks, scraping |
| **Pandas / NumPy** | Data manipulation & analysis |
| **Matplotlib / Seaborn / Plotly** | Visualizations in notebooks |
| **Scikit-learn / Statsmodels** | Machine learning & statistics |
| **Selenium / BeautifulSoup** | Web scraping |
| **PostgreSQL** | SQL exercises & data modeling |
| **HTML / CSS / JavaScript** | Interactive dashboard |
| **Chart.js** | Dashboard charts |
| **Leaflet** | Geographic heatmap |
| **Docker** | Containerized development environment |

## Project Structure

```
.
├── README.md
├── DASHBOARD_DOCUMENTATION.md
├── DOCKER_SETUP.md
├── requirements.txt
├── Dockerfile
├── docker-compose.yml
├── preprocess_data.py              # CSV → JSON for dashboard
├── dashboard_olist.html            # Interactive BI dashboard
├── data/
│   ├── olist_datasets/             # Olist CSV files
│   └── ERD/                        # Entity Relationship Diagram
├── notebooks/
│   ├── hod-olist-analysis.ipynb    # EDA notebook
│   ├── hod-webscrapping.ipynb      # Web scraping notebook
│   └── albert-datascience.ipynb    # Data science notebook
└── sql/
    ├── 1-basics/
    ├── 2-aggregates/
    ├── 3-advanced/
    └── bonus-models/
```

## Author

Albert School — Head of Data Program
