# 03 — Arquitectura de Jenkins

## Concepto

Jenkins sigue una arquitectura **controller/agent** (antes llamada
master/slave):

- **Controller**: el cerebro. Sirve la UI web, guarda la configuración,
  programa builds, y coordina el trabajo. En este laboratorio, el servicio
  `jenkins` de `docker-compose.yml` **es** el controller.
- **Agents (agentes)**: procesos que realmente ejecutan los builds. Se
  conectan al controller (vía SSH, JNLP/inbound, o efímeros en un Docker
  Cloud) y reciben trabajo de una cola.
- **Nodes**: el término genérico para cualquier máquina donde Jenkins puede
  ejecutar trabajo — el controller mismo es un "node" con su **built-in
  node** (antes "master node"), y cada agente es también un node.
- **Executors**: "slots" de ejecución concurrente dentro de un node. Un node
  con 2 executors puede correr 2 builds en paralelo.
- **Workspace**: el directorio en disco (dentro de un node) donde se hace
  checkout del código y se ejecutan los steps de un build especifico. Cada job
  típicamente tiene su propio workspace, reutilizado entre builds (a menos que
  se limpie explícitamente, ver `cleanWs()`).
- **Queue**: la cola de builds esperando un executor libre en algún node
  compatible.
- **Jobs**: la definición de "qué construir" (un Pipeline, un Freestyle, un
  Multibranch Pipeline).
- **Builds**: cada ejecución concreta de un job, numerada (`#1`, `#2`, ...),
  con su propio log, resultado, artefactos y duración.
- **Plugins**: extensiones que agregan funcionalidad al controller (pasos de
  pipeline, integraciones, reportes). Instalados vía `plugins.txt` en este
  laboratorio.
- **`JENKINS_HOME`**: el directorio raíz donde Jenkins guarda **todo** su
  estado persistente — configuración, jobs, historial de builds, credenciales
  cifradas, plugins instalados. En este laboratorio es el volumen Docker
  `jenkins_home` (ver `docker-compose.yml`).

## Ejemplo práctico

Cuando ejecutas el pipeline de este laboratorio:
1. El **controller** recibe la orden de build (manual o disparada por Git) y
   la coloca en la **queue**.
2. Como usamos `agent any`, un **executor** libre del **built-in node** (el
   controller mismo) toma el trabajo.
3. Se crea/reutiliza un **workspace** en `JENKINS_HOME/workspace/jenkins-masterclass`.
4. Cada **stage** del `Jenkinsfile` corre ahí, generando el **build** actual
   con su log, sus artefactos y reportes.

## Cuándo usarlo

Entender esta arquitectura importa cuando necesitas **escalar** (¿por qué mi
build espera en la queue? ¿me faltan executors o agentes?), **diagnosticar**
(¿en qué workspace realmente corrió esto?) o **decidir dónde correr qué**
(¿este build pesado debería correr en el controller o en un agente dedicado?).

## Errores comunes

- Asumir que "más executors en el controller" es la solución a builds lentos
  — en realidad, sobrecargar el controller compromete la estabilidad de todo
  Jenkins (ver [docs/08-agentes-y-ejecutores.md](./08-agentes-y-ejecutores.md)).
- No entender que el workspace persiste entre builds por defecto, y encontrar
  archivos "fantasma" de una ejecución anterior (ver
  [docs/17-troubleshooting.md](./17-troubleshooting.md)).
- Perder `JENKINS_HOME` sin backup y perder años de historial y configuración
  de golpe.

## Buenas prácticas

- En producción, separa controller y agentes: el controller no debería
  ejecutar builds de aplicación directamente.
- Haz backup de `JENKINS_HOME` regularmente (ver
  [docs/16-backup-y-recuperacion.md](./16-backup-y-recuperacion.md) y
  `scripts/backup.sh`).
- Limpia el workspace al final de builds sensibles (`cleanWs()` en `post`).
- Limita `numExecutors` del controller a lo mínimo necesario para
  administración (ver `jenkins/casc/jenkins.yaml`).

## Preguntas de comprobación

1. ¿Cuál es la diferencia entre un "node" y un "executor"?
2. ¿Dónde vive físicamente el historial de builds y la configuración de
   Jenkins, y qué pasa si se borra ese directorio?
3. ¿Por qué correr builds de aplicación en el built-in node del controller es
   una mala práctica en producción, aunque funcione perfectamente en este
   laboratorio?

## Ejercicio sugerido

Con el laboratorio corriendo, entra a la UI de Jenkins y navega a **Manage
Jenkins → Nodes** para ver el built-in node y su número de executors. Después
corre el pipeline y, mientras corre, abre **Build → Workspace** para explorar
qué archivos existen ahí en tiempo real.
