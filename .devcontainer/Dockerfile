# Dev Container Dockerfile - uses uv for package management
FROM python:3.12-slim

# Install system dependencies and uv
RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    git \
    chromium \
    chromium-driver \
    && rm -rf /var/lib/apt/lists/* \
    && curl -LsSf https://astral.sh/uv/install.sh | sh

# Create non-root user
RUN useradd -m -s /bin/bash appuser

# Set working directory
WORKDIR /workspace

# Copy project files for uv
COPY pyproject.toml uv.lock ./

# Install dependencies with uv
ENV PATH="/root/.local/bin:$PATH"
RUN uv sync --frozen

# Download NLTK data
RUN uv run python -c "import nltk; nltk.download('punkt'); nltk.download('stopwords'); nltk.download('vader_lexicon')" || true

# Change ownership of the workspace to appuser
RUN chown -R appuser:appuser /workspace

# Switch to non-root user
USER appuser

# Add uv and venv to PATH
ENV PATH="/home/appuser/.local/bin:/workspace/.venv/bin:$PATH"

# Expose Jupyter port (if students want to use JupyterLab manually)
EXPOSE 8888

# Keep container running - VS Code/Cursor will connect to this
CMD ["sleep", "infinity"]

