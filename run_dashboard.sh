#!/bin/bash
# Run the Olist dashboard
# Open http://localhost:8501 in your browser

cd /workspace
.venv/bin/python -m streamlit run dashboard.py --server.port 8501 --server.headless true
