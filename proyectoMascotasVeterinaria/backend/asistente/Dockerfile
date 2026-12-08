FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
# El índice se vuelve a construir con los documentos que se copiaron.
RUN python indexar.py
EXPOSE 8003
CMD ["gunicorn", "app:app", "--bind", "0.0.0.0:8003", "--workers", "2", "--timeout", "30"]
