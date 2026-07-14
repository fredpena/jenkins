#!/usr/bin/env bash
# Restaura un backup generado por backup.sh sobre el volumen jenkins_home.
# Sobreescribe el estado actual -- Jenkins debe estar detenido antes de correr
# esto (ver docs/16-backup-y-recuperacion.md).
set -euo pipefail
cd "$(dirname "$0")/.."

backup_file="${1:-}"
if [ -z "$backup_file" ]; then
  echo "Uso: $0 <ruta-al-backup.tgz>"
  echo "Backups disponibles:"
  ls -1 backups/*.tgz 2>/dev/null || echo "  (ninguno en ./backups)"
  exit 1
fi

if [ ! -f "$backup_file" ]; then
  echo "No existe el archivo: $backup_file"
  exit 1
fi

echo ">> Deteniendo Jenkins antes de restaurar..."
docker compose down

volume_name="$(docker volume ls -q --filter label=com.docker.compose.volume=jenkins_home | head -n1)"
if [ -z "$volume_name" ]; then
  echo "No se encontro el volumen jenkins_home. Corre ./scripts/start.sh al menos una vez primero."
  exit 1
fi

echo ">> Restaurando $backup_file en el volumen ${volume_name} (se sobreescribe el contenido actual)..."
docker run --rm \
  -v "${volume_name}:/var/jenkins_home" \
  -v "$(cd "$(dirname "$backup_file")" && pwd)/$(basename "$backup_file"):/backup.tgz:ro" \
  alpine \
  sh -c "rm -rf /var/jenkins_home/* && tar -xzf /backup.tgz -C /var/jenkins_home"

echo ">> Restauracion completa. Levanta de nuevo con ./scripts/start.sh"
