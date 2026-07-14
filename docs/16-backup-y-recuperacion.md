# 16 — Backup y recuperación

## Concepto

Todo el estado de Jenkins (jobs, historial de builds, configuración,
credenciales cifradas, plugins instalados) vive en `JENKINS_HOME` — en este
laboratorio, el volumen Docker `jenkins_home` (ver
[docs/03-arquitectura-jenkins.md](./03-arquitectura-jenkins.md)). Perder ese
volumen sin respaldo significa perder todo ese estado.

### Persistencia

El volumen `jenkins_home` sobrevive a `docker compose down` (detener
contenedores) pero **no** a `docker compose down -v` (que borra volúmenes) ni
a `docker volume rm`. `scripts/reset.sh` usa deliberadamente `-v` — por eso
pide confirmación antes de ejecutar.

### Logs

Los logs de la aplicación Jenkins (arranque, plugins, errores internos) se
ven con `docker compose logs -f jenkins`. Los logs de **cada build** son
independientes y viven dentro de `JENKINS_HOME/jobs/<job>/builds/<n>/log`,
visibles desde la UI en cada build.

### Retención de builds

`buildDiscarder(logRotator(numToKeepStr: '10', artifactNumToKeepStr: '10'))`
en el `Jenkinsfile` (ver `options`) limita cuántos builds y artefactos se
conservan por job. Sin esto, `JENKINS_HOME` crece indefinidamente.

### Limpieza de workspaces

`cleanWs()` en el `post` del pipeline borra el workspace del build al
terminar, evitando que archivos de una ejecución "contaminen" la siguiente
(ver [docs/17-troubleshooting.md](./17-troubleshooting.md) para el síntoma
contrario: workspace con archivos antiguos cuando falta esta limpieza).

## Ejemplo práctico

```bash
./scripts/backup.sh
# >> Respaldando jenkins_home (volumen: jenkins_jenkins_home) en backups/jenkins_home-20260714-153000.tgz...
# >> Listo: backups/jenkins_home-20260714-153000.tgz
```

`scripts/backup.sh` monta el volumen `jenkins_home` (localizándolo
dinámicamente por su label de Docker Compose, sin asumir un nombre fijo) en
un contenedor `alpine` efímero y genera un `.tgz` con todo su contenido en
`./backups/`, sin necesidad de detener Jenkins (aunque para un backup
perfectamente consistente, lo ideal es detenerlo primero).

Para restaurar:

```bash
./scripts/restore.sh backups/jenkins_home-20260714-153000.tgz
```

`restore.sh` detiene Jenkins, **sobreescribe completamente** el contenido
actual del volumen con el del backup, y deja el laboratorio listo para
levantarse de nuevo con `./scripts/start.sh`.

## Cuándo usarlo

Haz backup antes de: actualizar la versión de Jenkins o de un plugin
crítico, cambiar configuración sensible en `casc/jenkins.yaml`, o
simplemente de forma periódica si este laboratorio contiene historial que te
importa conservar. Restaura cuando necesites volver a un estado conocido tras
un cambio que salió mal, o para migrar el laboratorio a otra máquina.

## Errores comunes

- Ejecutar `./scripts/reset.sh` pensando que es equivalente a `stop.sh` —
  `reset.sh` **borra** el volumen; `stop.sh` no.
- No probar nunca un backup restaurándolo — un backup nunca verificado no es
  un backup confiable.
- Guardar los backups en el mismo disco/volumen que se está respaldando (sin
  copia externa), perdiendo ambos ante una falla de disco.

## Buenas prácticas

- Verifica periódicamente que un backup restaura correctamente (no solo que
  el archivo `.tgz` se generó).
- Copia los backups fuera de la máquina donde corre Jenkins (otro disco, un
  bucket de almacenamiento) para un desastre real.
- Combina backups con `buildDiscarder` para mantener el tamaño de
  `JENKINS_HOME` manejable antes de respaldarlo.
- Documenta el procedimiento de restauración — en una emergencia real no es
  el momento de improvisar los comandos.

## Preguntas de comprobación

1. ¿Qué diferencia hay entre `docker compose down` y `docker compose down
   -v` en términos de qué se pierde?
2. ¿Por qué `scripts/backup.sh` busca el volumen por *label* de Docker
   Compose en vez de asumir un nombre fijo?
3. ¿Qué deberías hacer, además de generar el `.tgz`, para confiar realmente en
   tu estrategia de backup?

## Ejercicio sugerido

Genera un backup con `./scripts/backup.sh`. Luego corre `./scripts/reset.sh`
(confirmando el borrado) y verifica que el laboratorio arranca "limpio" (sin
historial de builds previos). Finalmente, restaura el backup con
`./scripts/restore.sh` y confirma que el historial de builds anterior
reapareció.
