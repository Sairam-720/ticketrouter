
FROM python:3.11-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV PORT=8000

EXPOSE 8000

# Install application dependencies
COPY requirements-serve.txt .

RUN pip install --no-cache-dir -r requirements-serve.txt

# Install CPU-only PyTorch
RUN pip install --no-cache-dir \
    torch --index-url https://download.pytorch.org/whl/cpu

# Copy backend and model source code
COPY app/ ./app/
COPY src/ ./src/

# Production model files are supplied by GitHub Actions
COPY models/ ./models/

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
