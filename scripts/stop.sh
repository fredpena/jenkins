#!/usr/bin/env bash
# Detiene el laboratorio SIN borrar datos: el volumen jenkins_home persiste.
set -euo pipefail
cd "$(dirname "$0")/.."

echo ">> Deteniendo Jenkins (los datos en el volumen jenkins_home se conservan)..."
docker compose down

echo ">> Listo. Usa ./scripts/start.sh para volver a levantarlo con el mismo estado."
