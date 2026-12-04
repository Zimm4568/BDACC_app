
# Use Python 3.12 to match the application requirements
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Prevent Python from generating unnecessary cache files
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# Copy dependencies first for Docker layer caching
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY BDACC_proj_1.py .

# Copy the historical F1 datasets
COPY data/ ./data/

# Cloud Run uses the PORT environment variable
ENV PORT=8080

# Expose the application port
EXPOSE 8080

# Start Streamlit
CMD ["sh", "-c", "streamlit run BDACC_proj_1.py --server.address=0.0.0.0 --server.port=${PORT} --server.headless=true"]
