#!/usr/bin/env bash
# Limpia COMPLETAMENTE el laboratorio: borra el volumen jenkins_home (jobs,
# historial de builds, credenciales, configuracion). Uso tipico: volver a un
# estado limpio para repetir la clase desde cero, o cuando CasC cambio y
# quieres forzar que se re-aplique sobre un Jenkins nuevo.
#
# Esto NO es lo mismo que stop.sh: aqui se pierde todo el estado.
set -euo pipefail
cd "$(dirname "$0")/.."

read -r -p ">> Esto borrara TODO el estado de Jenkins (jobs, builds, credenciales). Continuar? [y/N] " confirm
case "$confirm" in
  y|Y|yes|YES) ;;
  *) echo "Cancelado."; exit 0 ;;
esac

echo ">> Deteniendo y borrando contenedores + volumen jenkins_home..."
docker compose down -v

echo ">> Listo. Corre ./scripts/start.sh para levantar un laboratorio limpio."
