# Python 3.12 with uv package manager
FROM python:3.12-slim

# Install system dependencies and uv
RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    chromium-browser \
    chromium-chromedriver \
    && rm -rf /var/lib/apt/lists/* \
    && curl -LsSf https://astral.sh/uv/install.sh | sh

# Create non-root user
RUN useradd -m -s /bin/bash appuser

# Set working directory
WORKDIR /workspace

# Copy project files for uv
COPY --chown=appuser:appuser pyproject.toml uv.lock ./

# Install dependencies with uv (as root first to cache, then fix permissions)
ENV PATH="/root/.local/bin:$PATH"
RUN uv sync --frozen

# Download NLTK data
RUN uv run python -c "import nltk; nltk.download('punkt'); nltk.download('stopwords'); nltk.download('vader_lexicon')" || true

# Change ownership of the workspace to appuser
RUN chown -R appuser:appuser /workspace

# Switch to non-root user
USER appuser

# Add uv to appuser's PATH
ENV PATH="/home/appuser/.local/bin:/workspace/.venv/bin:$PATH"

# Copy workspace files
COPY --chown=appuser:appuser . .

# Expose Jupyter port
EXPOSE 8888

# Start JupyterLab using uv
CMD ["uv", "run", "jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--NotebookApp.token=''", "--NotebookApp.password=''"]
