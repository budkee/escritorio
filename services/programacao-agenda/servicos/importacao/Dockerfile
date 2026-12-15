FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
RUN useradd --uid 10001 --no-create-home usuario
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
USER usuario
EXPOSE 8000
CMD ["uvicorn", "app.main:aplicacao", "--host", "0.0.0.0", "--port", "8000"]
