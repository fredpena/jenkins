#!/usr/bin/env bash
# Levanta el laboratorio completo: construye la imagen del controller (si hace
# falta) y espera a que Jenkins este healthy antes de devolver el control.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo ">> No existe .env, copiando .env.example (valores ficticios)..."
  cp .env.example .env
fi

echo ">> Levantando Jenkins..."
docker compose up -d --build

echo ">> Esperando a que Jenkins este healthy (puede tardar 1-2 min la primera vez)..."
until [ "$(docker inspect -f '{{.State.Health.Status}}' jenkins-masterclass 2>/dev/null)" = "healthy" ]; do
  printf '.'
  sleep 3
done

echo
echo ">> Jenkins listo."
source .env 2>/dev/null || true
echo ">> URL: ${JENKINS_URL:-http://localhost:8080/}"
echo ">> Usuario: ${JENKINS_ADMIN_ID:-admin}  (contrasena definida en .env)"
