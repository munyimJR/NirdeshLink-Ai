FROM python:3.13-slim
WORKDIR /app
COPY services/ai/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && useradd -m nirdesh
COPY services/ai/nirdesh nirdesh
USER nirdesh
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 NODE_ENV=production
EXPOSE 8000
CMD ["uvicorn","nirdesh.app:app","--host","0.0.0.0","--port","8000","--no-access-log"]
