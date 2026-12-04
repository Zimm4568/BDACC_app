FROM python:3.12-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Keep the app entry point and its CSV datasets at the paths expected by the app.
COPY BDACC_proj_1.py .
COPY data/ ./data/

EXPOSE 8080

CMD ["sh", "-c", "streamlit run BDACC_proj_1.py --server.address=0.0.0.0 --server.port=${PORT:-8080} --server.headless=true"]
