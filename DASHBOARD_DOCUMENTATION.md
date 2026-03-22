# Olist E-Commerce Interactive Dashboard

## Documentation

### Overview

This project is an **interactive business intelligence dashboard** built from the [Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). It transforms raw CSV data into an interactive web-based dashboard that replicates and enhances the original Olist analysis report.

The dashboard provides **4 analytical views**:

| Page | Description |
|------|-------------|
| **Executive Summary** | High-level KPIs, revenue trends, top categories, delivery & satisfaction gauges |
| **Customer Summary** | Spending patterns, RFM segmentation, geographic distribution, payment preferences |
| **Sales Summary** | Profitability analysis, day-of-week patterns, seasonal events, market distribution |
| **Reviews Summary** | Review trends, score evolution, delivery impact on satisfaction |

### Key Features

- **Real-time cross-filtering**: 5 interactive filters (period range, state, category, payment type, order status) that instantly recompute all KPIs and charts across all pages
- **Active filter pills**: Visual indicators of applied filters with one-click removal
- **Status bar**: Always shows how many orders match the current filter selection
- **Interactive charts**: Hover tooltips, legends, and responsive layouts (Chart.js)
- **Geographic heatmap**: Leaflet-based map showing revenue concentration across Brazil
- **RFM segmentation**: Recency-Frequency-Monetary customer analysis

---

## Project Structure

```
albert-hod-shared/
├── data/
│   └── olist_datasets/                  # Raw CSV data files
│       ├── olist_customers_dataset.csv
│       ├── olist_orders_dataset.csv
│       ├── olist_order_items_dataset.csv
│       ├── olist_order_payments_dataset.csv
│       ├── olist_order_reviews_dataset.csv
│       ├── olist_products_dataset.csv
│       ├── olist_sellers_dataset.csv
│       ├── olist_geolocation_dataset.csv
│       └── product_category_name_translation.csv
├── preprocess_data.py                   # Python script: CSV → JSON aggregation
├── dashboard_data.json                  # Generated JSON (consumed by dashboard)
├── dashboard_olist.html                 # Interactive dashboard (HTML/CSS/JS)
├── requirements.txt                     # Python dependencies
└── DASHBOARD_DOCUMENTATION.md           # This file
```

---

## Prerequisites

- **Python 3.9+** (with `pip`)
- **pandas** library (for data preprocessing)
- A **web browser** (Chrome, Firefox, Safari, Edge)

---

## Installation & Setup

### Step 1: Install Python Dependencies

If you already have the project's virtual environment set up:

```bash
pip install pandas
```

Or install all project dependencies:

```bash
pip install -r requirements.txt
```

### Step 2: Run the Data Preprocessing Script

This script reads the 9 CSV files from `data/olist_datasets/`, merges and aggregates them, and outputs a single `dashboard_data.json` file.

```bash
python preprocess_data.py
```

**Expected output:**
```
Loading datasets...
Merging datasets...
Building columnar format...
Total orders: 99441

Done! Saved to dashboard_data.json (11940.9 KB)
Orders: 99441, Reviews: 99224, Geo points: 500
```

> **Note:** This step takes approximately 15–30 seconds depending on your machine. It only needs to be run once (or again if the source CSV data changes).

### Step 3: Start a Local HTTP Server

The dashboard loads the JSON data via `fetch()`, which requires an HTTP server (opening the HTML file directly via `file://` will not work due to browser security policies).

```bash
python -m http.server 8000
```

**Expected output:**
```
Serving HTTP on 0.0.0.0 port 8000 (http://0.0.0.0:8000/) ...
```

> **Tip:** Keep this terminal open while using the dashboard. Press `Ctrl+C` to stop the server.

### Step 4: Open the Dashboard

Open your browser and navigate to:

```
http://localhost:8000/dashboard_olist.html
```

The dashboard will load the JSON data and render the Executive Summary page.

---

## How to Use the Dashboard

### Navigation

Use the **sidebar** on the left to switch between the 4 pages:
- Grid icon → Executive Summary
- People icon → Customer Summary
- Dollar icon → Sales Summary
- Star icon → Reviews Summary

### Filters

The **filter bar** at the top is persistent across all pages:

| Filter | Type | Description |
|--------|------|-------------|
| **Period** | Date range (from → to) | Select start and end months to narrow the time window |
| **State** | Multi-select with search | Filter by Brazilian customer state (SP, RJ, MG, etc.) |
| **Category** | Multi-select with search | Filter by product category (bed_bath_table, sports_leisure, etc.) |
| **Payment** | Multi-select | Filter by payment method (credit_card, boleto, voucher, debit_card) |
| **Status** | Multi-select | Filter by order status (delivered, shipped, canceled, etc.) |

**Filter interactions:**
- Click a filter button to open its dropdown panel
- Use the **search box** inside dropdowns to find specific values
- Use **Select All** / **Clear** buttons for bulk operations
- **Filter pills** appear below the filter bar showing active filters — click the `×` to remove
- Click **Reset All** (red button) to clear all filters at once
- The **status bar** updates in real time: *"Showing X of Y orders (Z%)"*

### Charts

All charts are interactive:
- **Hover** over data points to see tooltips with exact values
- **Click** legend items to show/hide specific datasets
- Charts **automatically recalculate** when filters change

---

## Technical Architecture

### Data Pipeline

```
CSV Files (1.5M+ rows)
        │
        ▼
  preprocess_data.py (Python/Pandas)
        │  • Merges 9 datasets
        │  • Computes RFM segmentation
        │  • Classifies events (Black Friday, Christmas, etc.)
        │  • Aggregates geolocation data
        │  • Outputs columnar format for performance
        ▼
  dashboard_data.json (~12 MB)
        │
        ▼
  dashboard_olist.html (Browser)
        • Loads JSON via fetch()
        • Filters 99k orders in-memory (JavaScript loops)
        • Renders charts with Chart.js
        • Renders map with Leaflet + heatmap plugin
```

### Technologies Used

| Technology | Purpose |
|-----------|---------|
| **Python / Pandas** | Data preprocessing, merging, RFM computation |
| **HTML5 / CSS3** | Dashboard layout and responsive design |
| **JavaScript (vanilla)** | Filtering engine, data aggregation, DOM manipulation |
| **Chart.js 4.4** | All charts (line, bar, doughnut, bubble, combo) |
| **Leaflet 1.9 + leaflet.heat** | Geographic heatmap of Brazil |
| **Inter (Google Fonts)** | Typography |

### Performance

- The filtering engine iterates over 99,441 orders in a tight loop — filters apply in **< 50ms** on modern hardware
- Data is stored in **columnar format** (arrays of integers/floats) for cache-friendly access
- Dimension values (states, categories, etc.) are stored as **integer indices** referencing lookup tables to minimize JSON size
- Charts are destroyed and recreated on each filter change to prevent memory leaks

---

## Data Sources

The dashboard uses the **Olist Brazilian E-Commerce Public Dataset** containing:

| Dataset | Records | Description |
|---------|---------|-------------|
| `olist_orders_dataset.csv` | 99,441 | Order metadata and timestamps |
| `olist_order_items_dataset.csv` | 112,650 | Items within each order |
| `olist_order_payments_dataset.csv` | 103,886 | Payment details per order |
| `olist_order_reviews_dataset.csv` | 99,224 | Customer reviews and scores |
| `olist_customers_dataset.csv` | 99,441 | Customer location and IDs |
| `olist_products_dataset.csv` | 32,951 | Product metadata |
| `olist_sellers_dataset.csv` | 3,095 | Seller location data |
| `olist_geolocation_dataset.csv` | 1,000,163 | ZIP code coordinates |
| `product_category_name_translation.csv` | 71 | Portuguese → English category names |

**Time range:** September 2016 – October 2018

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| **Dashboard shows "Failed to load data"** | Make sure you're running `python -m http.server 8000` and accessing via `http://localhost:8000/`, not opening the file directly |
| **`dashboard_data.json` not found** | Run `python preprocess_data.py` first |
| **`ModuleNotFoundError: No module named 'pandas'`** | Run `pip install pandas` |
| **Port 8000 already in use** | Use a different port: `python -m http.server 8080` and update the URL accordingly |
| **Charts look compressed on small screens** | The dashboard is optimized for screens ≥ 1200px wide. Use a larger window or zoom out |
| **Map not rendering** | Check your internet connection — Leaflet tiles are loaded from OpenStreetMap CDN |

---

## Quick Start (TL;DR)

```bash
# 1. Install dependency
pip install pandas

# 2. Generate the dashboard data
python preprocess_data.py

# 3. Start local server
python -m http.server 8000

# 4. Open in browser
# → http://localhost:8000/dashboard_olist.html
```
