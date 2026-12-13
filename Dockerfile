FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Patch di sicurezza del sistema, anche se la base image non le ha ancora incluse
RUN apt-get update \
 && apt-get upgrade -y \
 && rm -rf /var/lib/apt/lists/*

RUN adduser --disabled-password --gecos "" appuser

WORKDIR /app

COPY requirements.txt .
# pip/setuptools/wheel vengono spesso segnalati da Trivy: aggiornali prima delle dipendenze
RUN pip install --no-cache-dir --upgrade pip setuptools wheel \
 && pip install --no-cache-dir -r requirements.txt

COPY app/ ./app/
COPY data/ ./data/
COPY static/ ./static/

# Validazione dataset + verifica che l'app si importi con le librerie appena installate
RUN python -c "from app.store import CommandStore; print(len(CommandStore().commands), 'comandi OK')" \
 && python -c "import app.main"

USER appuser
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD python -c "import urllib.request as u; u.urlopen('http://localhost:8000/api/tools')" || exit 1

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
