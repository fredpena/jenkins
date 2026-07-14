# 17 — Troubleshooting

Formato por problema: **síntoma → causa probable → diagnóstico → solución**.

## Jenkins no inicia

- **Síntoma**: `docker compose up` termina pero el contenedor `jenkins-masterclass`
  se reinicia en bucle o queda `unhealthy`.
- **Causa probable**: error de sintaxis en `jenkins/casc/jenkins.yaml`, o un
  plugin en `plugins.txt` que no existe/no resuelve.
- **Diagnóstico**: `docker compose logs jenkins` — busca `SEVERE` o
  `Configuration as Code` con un stacktrace.
- **Solución**: corrige el YAML (indentación, claves válidas) o el nombre del
  plugin, y reconstruye con `docker compose up -d --build`.

## Permisos del volumen

- **Síntoma**: errores de tipo `Permission denied` al escribir en
  `/var/jenkins_home` en los logs.
- **Causa probable**: el volumen fue creado con permisos de un usuario
  distinto al que corre el proceso Jenkins dentro del contenedor.
- **Diagnóstico**: `docker exec jenkins-masterclass id` y
  `docker exec jenkins-masterclass ls -la /var/jenkins_home`.
- **Solución**: en este laboratorio el controller corre como `root` (ver
  [docs/15-seguridad.md](./15-seguridad.md)) precisamente para evitar este
  problema. Si lo cambiaste a un usuario no-root, ajusta el propietario del
  volumen o vuelve a `root` para el lab.

## Contraseña inicial

- **Síntoma**: la UI pide una contraseña de "instalación inicial" que no
  tienes.
- **Causa probable**: `JAVA_OPTS=-Djenkins.install.runSetupWizard=false` no se
  aplicó (imagen no reconstruida) o CasC no cargó el usuario admin.
- **Diagnóstico**: `docker compose logs jenkins | grep -i "setup"` y verifica
  que `CASC_JENKINS_CONFIG` apunta al archivo correcto.
- **Solución**: reconstruye la imagen (`docker compose up -d --build`) y
  confirma que `.env` tiene `JENKINS_ADMIN_ID`/`JENKINS_ADMIN_PASSWORD`
  definidos antes del primer arranque.

## Plugin no instalado

- **Síntoma**: un step del `Jenkinsfile` falla con `No such DSL method` o
  similar.
- **Causa probable**: el plugin que provee ese step no está en
  `jenkins/plugins.txt`, o falló su instalación.
- **Diagnóstico**: **Manage Jenkins → Plugins → Installed** y busca el
  plugin; revisa `docker compose logs jenkins` durante el arranque para
  errores de `jenkins-plugin-cli`.
- **Solución**: agrega el plugin faltante a `plugins.txt` y reconstruye la
  imagen.

## Error de conexión con Git

- **Síntoma**: la etapa `Checkout` falla con `Could not read from remote
  repository` o similar.
- **Causa probable**: `GIT_REPO_URL` en `.env` sigue siendo el placeholder, o
  el repositorio es privado y falta `GIT_CREDENTIALS_ID`.
- **Diagnóstico**: revisa el log completo de la etapa `Checkout`; prueba el
  mismo `git clone` manualmente desde una terminal.
- **Solución**: edita `.env` con la URL real y, si el repo es privado, crea
  una credencial y referencia su ID en `GIT_CREDENTIALS_ID` (ver
  [docs/10-integracion-con-git.md](./10-integracion-con-git.md)).

## Webhook no llega

- **Síntoma**: los pushes a Git no disparan builds automáticamente.
- **Causa probable**: Jenkins no tiene URL pública alcanzable (típico en este
  laboratorio local), o el trigger no está marcado en el job.
- **Diagnóstico**: revisa en el proveedor Git el historial de entregas del
  webhook (¿llegó la petición? ¿qué código de respuesta recibió?).
- **Solución**: usa Poll SCM o disparo manual en un laboratorio local (ver
  [docs/11-webhooks.md](./11-webhooks.md)), o expón Jenkins con una URL
  pública/túnel solo con fines de demostración.

## Docker no está disponible

- **Síntoma**: `docker: command not found` o `Cannot connect to the Docker
  daemon` dentro de una etapa del pipeline.
- **Causa probable**: la imagen de Jenkins no tiene el Docker CLI instalado, o
  el socket no está montado.
- **Diagnóstico**: `docker exec jenkins-masterclass docker version`.
- **Solución**: confirma que `jenkins/Dockerfile` instala `docker.io` y que
  `docker-compose.yml` monta `/var/run/docker.sock`.

## Permiso denegado al socket Docker

- **Síntoma**: `permission denied while trying to connect to the Docker
  daemon socket`.
- **Causa probable**: el proceso Jenkins no tiene privilegios suficientes
  sobre el socket montado (típico si el contenedor no corre como `root` y no
  pertenece al grupo con el GID correcto del host).
- **Diagnóstico**: `docker exec jenkins-masterclass ls -la /var/run/docker.sock`.
- **Solución**: este laboratorio corre el controller como `root`
  precisamente para evitar este problema (ver
  [docs/15-seguridad.md](./15-seguridad.md)); si lo cambiaste, revierte o
  ajusta los grupos.

## Pipeline no encuentra un comando

- **Síntoma**: `sh: <comando>: not found` en el log de una etapa.
- **Causa probable**: la herramienta no está instalada en el agente (el
  contenedor de Jenkins, en este laboratorio) — por ejemplo, intentaste usar
  `jq` sin haberlo instalado en `jenkins/Dockerfile`.
- **Diagnóstico**: `docker exec jenkins-masterclass which <comando>`.
- **Solución**: agrega la instalación de esa herramienta a
  `jenkins/Dockerfile` (bloque `apt-get install`) y reconstruye.

## Workspace con archivos antiguos

- **Síntoma**: un build usa un archivo que ya no debería existir (de un
  commit o build anterior).
- **Causa probable**: el workspace se reutiliza entre builds por defecto y no
  se limpió.
- **Diagnóstico**: revisa si el `Jenkinsfile` tiene `cleanWs()` en su `post`.
- **Solución**: agrega `cleanWs()` al `post { always {} }` del pipeline (ya
  presente en el `Jenkinsfile` de este laboratorio).

## Reportes JUnit no encontrados

- **Síntoma**: el step `junit` reporta "no test report files were found".
- **Causa probable**: el patrón de ruta no coincide con dónde Maven realmente
  escribió el XML, o las pruebas nunca llegaron a ejecutarse.
- **Diagnóstico**: `docker exec jenkins-masterclass find /var/jenkins_home/workspace -name "*.xml"`
  durante o después del build.
- **Solución**: corrige el patrón (`${APP_DIR}/target/surefire-reports/*.xml`)
  o investiga por qué Maven no llegó a correr las pruebas.

## Credencial no encontrada

- **Síntoma**: `withCredentials` falla con `Could not find credentials entry
  with ID '...'`.
- **Causa probable**: el `credentialsId` en el `Jenkinsfile` no coincide con
  el `id` definido en `jenkins/casc/jenkins.yaml` (o la credencial nunca se
  creó).
- **Diagnóstico**: **Manage Jenkins → Credentials** y busca el ID exacto.
- **Solución**: corrige el ID en el `Jenkinsfile` o crea la credencial
  faltante.

## Puerto ocupado

- **Síntoma**: `docker compose up` falla con `port is already allocated` en
  el puerto 8080 (u otro).
- **Causa probable**: otro proceso local ya usa ese puerto.
- **Diagnóstico**: `lsof -i :8080` (macOS/Linux).
- **Solución**: cambia `JENKINS_HTTP_PORT` en `.env` a otro puerto libre.

## Error de memoria

- **Síntoma**: el build falla con `OutOfMemoryError` o el contenedor de
  Jenkins se reinicia bajo carga.
- **Causa probable**: Docker Desktop (o el host) tiene poca memoria asignada,
  o demasiados builds/executors corriendo en paralelo.
- **Diagnóstico**: revisa el uso de memoria con `docker stats`.
- **Solución**: aumenta la memoria asignada a Docker, reduce `numExecutors` en
  `casc/jenkins.yaml`, o evita correr `Performance Test` en paralelo con otros
  builds pesados.

## Agente desconectado

- **Síntoma**: un build queda "pendiente" indefinidamente esperando un
  agente, o el log muestra `agent went offline`.
- **Causa probable**: si activaste el servicio `jenkins-agent` (comentado por
  defecto), perdió la conexión SSH/JNLP con el controller.
- **Diagnóstico**: **Manage Jenkins → Nodes** — revisa el estado del agente y
  su log.
- **Solución**: reinicia el contenedor del agente, verifica credenciales
  SSH/JNLP, y confirma conectividad de red entre controller y agente.

## Jenkinsfile con error de sintaxis

- **Síntoma**: el build falla inmediatamente con
  `WorkflowScript: <línea>: expecting ..., found ...` (error de parseo
  Groovy), antes de ejecutar cualquier etapa.
- **Causa probable**: llave `{}` sin cerrar, coma faltante, o una directiva
  declarativa mal ubicada.
- **Diagnóstico**: el mensaje de error indica la línea aproximada — revísala
  con cuidado, y compara la estructura con la sección de bloques de
  [docs/07-pipeline-declarativo.md](./07-pipeline-declarativo.md).
- **Solución**: corrige la sintaxis. El validador de Pipeline Linter
  (**/pipeline-syntax/** en la UI, o `curl` contra el endpoint de validación)
  puede confirmar la sintaxis antes de correr el build completo.

## Preguntas de comprobación

1. ¿Qué comando usarías para confirmar que el Docker CLI está disponible
   dentro del contenedor de Jenkins?
2. ¿Por qué "workspace con archivos antiguos" es un síntoma directamente
   relacionado con la ausencia de `cleanWs()`?
3. ¿Qué diferencia hay entre un error de credencial no encontrada y un error
   de conexión con Git, aunque ambos ocurran en la etapa `Checkout`?

## Ejercicio sugerido

Provoca deliberadamente tres de estos problemas (por ejemplo: borra
temporalmente una credencial referenciada, cambia el patrón de `junit` a una
ruta inexistente, e introduce un error de sintaxis en el `Jenkinsfile`), y
para cada uno practica el ciclo completo: reproducir el síntoma, diagnosticar
la causa con las herramientas mencionadas, y aplicar la solución. Revierte
los cambios al terminar.
