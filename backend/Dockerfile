# The Doxora document assistant service, as a container (Python 3.13).
# Build:  docker build -t doxora-assistant backend
# Run:    docker run -p 8000:8000 --env-file backend/.env doxora-assistant
# The Gemini key is never in the image: it comes from the environment of the host.
FROM python:3.13-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app ./app

# Not root.
RUN useradd --system --no-create-home doxora
USER doxora

# Hosts set PORT (Render, Cloud Run, Fly); locally it is 8000.
EXPOSE 8000
CMD ["sh", "-c", "python -m uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --proxy-headers --forwarded-allow-ips='*'"]
