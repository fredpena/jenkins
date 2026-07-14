#!/usr/bin/env bash
# Respaldo de JENKINS_HOME (jobs, builds, config, credenciales cifradas) a un
# .tgz en ./backups/. Usa un contenedor auxiliar efimero que monta el mismo
# volumen -- no requiere detener Jenkins, aunque para un backup 100%
# consistente lo ideal es correrlo con el controller detenido (ver
# docs/16-backup-y-recuperacion.md).
set -euo pipefail
cd "$(dirname "$0")/.."

volume_name="$(docker volume ls -q --filter label=com.docker.compose.volume=jenkins_home | head -n1)"
if [ -z "$volume_name" ]; then
  echo "No se encontro el volumen jenkins_home. Corre ./scripts/start.sh al menos una vez primero."
  exit 1
fi

mkdir -p backups
timestamp="$(date +%Y%m%d-%H%M%S)"
backup_file="backups/jenkins_home-${timestamp}.tgz"

echo ">> Respaldando jenkins_home (volumen: ${volume_name}) en ${backup_file}..."
docker run --rm \
  -v "${volume_name}:/var/jenkins_home:ro" \
  -v "$(pwd)/backups:/backups" \
  alpine \
  tar -czf "/backups/jenkins_home-${timestamp}.tgz" -C /var/jenkins_home .

echo ">> Listo: ${backup_file}"
echo ">> Para restaurar: ./scripts/restore.sh ${backup_file}"
