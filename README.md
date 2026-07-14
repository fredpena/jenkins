# Jenkins Masterclass — De los fundamentos a un pipeline real con Docker

Proyecto educativo completo para aprender **Jenkins** desde los conceptos
fundamentales de CI/CD hasta la construcción y ejecución de un pipeline real,
100% en Docker. Pensado para clase (2-3 horas) y para que un estudiante
pueda clonar el repositorio y aprender por su cuenta siguiendo solo este
README.

## Qué es este proyecto

Un laboratorio de Jenkins **listo para usar**, con:

- Un Jenkins controller propio, corriendo en Docker, configurado 100% como
  código (Jenkins Configuration as Code) — sin asistente de instalación, sin
  clics manuales.
- Un `Jenkinsfile` declarativo completo y comentado, con doce etapas
  (`Checkout` → `Deploy`), parámetros, aprobación manual, manejo seguro de
  credenciales y una etapa de performance testing opcional.
- Una aplicación de ejemplo real: **Tasks API**, un microservicio Spring Boot
  deliberadamente pequeño (sin base de datos externa) para que el pipeline
  completo corra sin depender de servicios adicionales.
- Un módulo de **JMeter** propio, integrado al pipeline, para pruebas de
  performance.
- Documentación teórica completa en [`/docs`](./docs), tema por tema (19
  documentos).
- Una [guía de clase magistral](./docs/00-guia-clase-magistral.md) lista para
  impartir.
- Scripts para levantar, detener, resetear, respaldar y restaurar el
  laboratorio completo.

## Objetivos de aprendizaje

Al terminar este material, el estudiante podrá:

- Explicar qué es CI/CD y diferenciar Continuous Integration, Delivery y
  Deployment.
- Levantar un Jenkins reproducible con Docker y Docker Compose.
- Escribir y entender un pipeline declarativo (`Jenkinsfile`) como código.
- Conectar Jenkins con un repositorio Git (checkout, Poll SCM, webhooks,
  Multibranch Pipeline).
- Ejecutar pruebas automatizadas, publicar sus reportes y hacer fallar el
  pipeline cuando corresponda.
- Construir, etiquetar y validar una imagen Docker desde el pipeline.
- Manejar credenciales de forma segura (`withCredentials`), sin exponer
  secretos.
- Integrar una prueba de performance con JMeter como etapa opcional.
- Diagnosticar los problemas más comunes de un laboratorio Jenkins+Docker.

## Qué aprenderá el estudiante

Ver la sección anterior y, en detalle, cada documento de [`/docs`](./docs) —
cada uno cierra con preguntas de comprobación y un ejercicio propio.

## Requisitos previos

- [Docker](https://docs.docker.com/get-docker/) y Docker Compose v2
  (`docker compose version` debe funcionar).
- Conocimientos básicos de Git, HTTP y línea de comandos (bash/zsh).
- **No** se necesita tener Jenkins, Java ni Maven instalados localmente: todo
  corre en contenedores, incluyendo la compilación de la app de ejemplo
  (aunque también puedes correr `./app/mvnw test` en tu máquina si tienes
  JDK 21 — ver [Troubleshooting](#cómo-solucionar-errores-comunes)).

## Arquitectura del laboratorio

```text
┌─────────────────────────────────────────────────────────────┐
│  Docker host (tu máquina)                                    │
│                                                                │
│   ┌─────────────────────────────┐    /var/run/docker.sock    │
│   │ Jenkins controller           │◄──────────────┐            │
│   │ (docker-compose: jenkins)    │                │            │
│   │  - CasC: jenkins.yaml        │                │            │
│   │  - Plugins: plugins.txt      │                │            │
│   │  - Docker CLI (DooD)         │────────────────┘            │
│   │  - jenkins_home (volumen)    │  construye/corre imágenes  │
│   └───────────────┬───────────────┘  "hermanas" del propio     │
│                    │ ejecuta Jenkinsfile   contenedor Jenkins   │
│                    ▼                                            │
│   ┌───────────────────────────┐   ┌──────────────────────┐    │
│   │ tasks-api (contenedor)     │   │ jmeter-runner          │    │
│   │ app/ - Spring Boot         │◄──┤ (Performance Test)     │    │
│   │ sin BD externa             │   └──────────────────────┘    │
│   └───────────────────────────┘                                │
└─────────────────────────────────────────────────────────────┘
```

El controller usa **Docker outside of Docker** (socket montado, no un daemon
anidado) para construir y correr contenedores desde el pipeline — ver
[docs/04-instalacion-con-docker.md](./docs/04-instalacion-con-docker.md) y
[docs/15-seguridad.md](./docs/15-seguridad.md) para el riesgo que esto implica
y por qué es aceptable solo en este laboratorio.

## Estructura del repositorio

```text
jenkins/
├── README.md                  # este archivo
├── Jenkinsfile                 # pipeline declarativo (raíz del repo)
├── docker-compose.yml          # servicio jenkins + agente opcional comentado
├── .env.example                # variables ficticias (copiar a .env)
├── app/                         # Tasks API (Spring Boot) = app de ejemplo
│   ├── pom.xml
│   ├── mvnw / .mvn/             # Maven wrapper (no requiere Maven local)
│   ├── Dockerfile                # build multi-stage (JDK -> JRE)
│   └── src/                      # controller, service, dominio, tests JUnit
├── jenkins/                     # imagen y configuración del controller
│   ├── Dockerfile                 # jenkins/jenkins:lts-jdk21 + Docker CLI
│   ├── plugins.txt                 # plugins requeridos por el laboratorio
│   ├── casc/jenkins.yaml            # Configuration as Code
│   └── init/                        # (reservado para init hooks Groovy)
├── jmeter/                       # módulo de performance propio
│   ├── Dockerfile                  # JMeter con versión fijada
│   └── tests/load-test.jmx          # plan parametrizable (-Jhost/-Jthreads...)
├── scripts/                     # wrappers de docker compose
│   ├── start.sh  stop.sh  reset.sh  backup.sh  restore.sh
├── docs/                        # documentación teórica, tema por tema
│   ├── 00-guia-clase-magistral.md
│   ├── 01-introduccion-ci-cd.md
│   ├── ...
│   └── 18-ejercicios.md
└── reports/                     # reportes generados por el pipeline (regenerable)
```

## Cómo levantar Jenkins

```bash
cd jenkins   # esta carpeta
cp .env.example .env      # valores ficticios; ajusta si lo necesitas
./scripts/start.sh
```

`start.sh` construye la imagen del controller (plugins + CasC), levanta el
contenedor y espera a que el healthcheck reporte `healthy` antes de terminar.
La primera vez tarda 1-2 minutos (descarga de plugins); las siguientes son
mucho más rápidas gracias al caché de Docker.

Alternativa directa con Docker Compose:

```bash
docker compose up -d --build
docker compose logs -f jenkins
docker compose down       # detener (conserva el volumen)
```

## Cómo obtener o configurar el acceso inicial

No hay asistente de instalación ni contraseña autogenerada: el usuario
administrador se define en `.env` (`JENKINS_ADMIN_ID` /
`JENKINS_ADMIN_PASSWORD`, valores ficticios por defecto) y Jenkins Configuration
as Code (`jenkins/casc/jenkins.yaml`) lo crea automáticamente al arrancar.
Inicia sesión en `http://localhost:8080` con esas credenciales.

**Cambia la contraseña en `.env` antes de exponer este Jenkins a cualquier
red que no sea tu propia máquina** — el valor por defecto es deliberadamente
débil y conocido (ver [docs/15-seguridad.md](./docs/15-seguridad.md)).

## Cómo crear o importar el pipeline

El seed job `jenkins-masterclass` ya existe desde el primer arranque (creado
por CasC), configurado como "Pipeline script from SCM" apuntando a
`GIT_REPO_URL` / `GIT_BRANCH` / `JENKINSFILE_PATH` de `.env`.

**Antes del primer build real**, edita `.env` con la URL de tu propio
fork/repositorio:

```bash
GIT_REPO_URL=https://github.com/tu-usuario/tu-repositorio.git
GIT_BRANCH=*/main
JENKINSFILE_PATH=Jenkinsfile
```

Si dejas el valor placeholder, el primer build fallará al clonar — es el
comportamiento esperado (ver
[docs/17-troubleshooting.md](./docs/17-troubleshooting.md)). Tras editar
`.env`, reinicia con `./scripts/start.sh` o edita el job directamente en la
UI (**jenkins-masterclass → Configure → Pipeline**) sin necesidad de
reconstruir nada.

Alternativa: crea el pipeline manualmente desde la UI —
**New Item → Pipeline**, nombre `jenkins-masterclass-manual`, en
**Pipeline → Definition** elige **Pipeline script from SCM**, **SCM: Git**,
pega la URL de tu repositorio y en **Script Path** escribe `Jenkinsfile`.

## Cómo conectar el repositorio Git

Ver [docs/10-integracion-con-git.md](./docs/10-integracion-con-git.md) para
el detalle de Poll SCM, webhooks y Multibranch Pipeline. Resumen rápido para
este laboratorio local (sin URL pública):

- **Disparo manual**: **Build Now** en la UI — siempre funciona.
- **Poll SCM**: en la configuración del job, sección **Build Triggers →
  Poll SCM**, con un schedule como `H/5 * * * *`.
- **Webhook real**: requiere que Jenkins tenga una URL pública alcanzable
  desde tu proveedor Git (ver [docs/11-webhooks.md](./docs/11-webhooks.md)) —
  no aplica a un Jenkins corriendo solo en tu laptop sin un túnel.

## Cómo ejecutar el primer build

En la UI, entra al job `jenkins-masterclass` y haz clic en **Build with
Parameters**. Para el primer build recomendado:

- `ENVIRONMENT`: `dev`
- `RUN_PERFORMANCE`: sin marcar (déjalo para cuando quieras probar la etapa
  de JMeter explícitamente)

## Cómo interpretar cada etapa

| Etapa | Qué hace | Documentación |
|---|---|---|
| `Checkout` | Descarga el código del repositorio configurado | [docs/10](./docs/10-integracion-con-git.md) |
| `Validate` | Imprime versiones de herramientas disponibles en el agente | [docs/07](./docs/07-pipeline-declarativo.md) |
| `Build` | Compila la app (`./mvnw compile`) | [docs/06](./docs/06-jenkinsfile.md) |
| `Unit Test` | Corre pruebas unitarias e integración, publica JUnit | [docs/12](./docs/12-pruebas-y-calidad.md) |
| `Static Analysis` | Publica cobertura de código (JaCoCo) | [docs/12](./docs/12-pruebas-y-calidad.md) |
| `Package` | Genera el `.jar` final | [docs/14](./docs/14-reportes-y-artefactos.md) |
| `Docker Build` | Construye y etiqueta la imagen (`BUILD_NUMBER`, `GIT_COMMIT`) | [docs/13](./docs/13-docker-en-pipelines.md) |
| `Integration Test` | Levanta el contenedor y valida su health check + endpoint funcional | [docs/13](./docs/13-docker-en-pipelines.md) |
| `Performance Test` | (opcional, `RUN_PERFORMANCE=true`) corre JMeter contra la app | [docs/12](./docs/12-pruebas-y-calidad.md) |
| `Approval` | (solo `ENVIRONMENT=production`) pausa esperando aprobación humana | [docs/07](./docs/07-pipeline-declarativo.md) |
| `Deploy` | Corre el contenedor final en el puerto del ambiente elegido | [Jenkinsfile](./Jenkinsfile) |
| `Example: registry login` | Demuestra `withCredentials` sin publicar nada | [docs/09](./docs/09-credenciales-y-secretos.md) |

## Cómo revisar logs

- **Logs del propio Jenkins** (arranque, plugins, CasC):
  `docker compose logs -f jenkins`.
- **Logs de un build específico**: en la UI, entra al build → **Console
  Output** — o desde la API: `http://localhost:8080/job/jenkins-masterclass/<n>/consoleText`.

## Cómo ver reportes

- **JUnit**: en cada build, panel **Test Result** (tendencia entre builds en
  la vista del job).
- **Cobertura (JaCoCo)**: panel **Coverage Report** del build.
- **Performance (JMeter)**: `reports/performance/html/index.html`, archivado
  como artefacto y navegable desde **Artifacts** en el build.

## Cómo descargar artefactos

Desde la UI: build específico → **Artifacts** → descarga individual o
`.zip` completo. Incluye el `.jar` (`app/target/*.jar`) y, si corriste
`Performance Test`, el reporte completo de JMeter.

## Cómo reiniciar el laboratorio

```bash
./scripts/stop.sh     # detiene, conserva todo el estado (jobs, builds, config)
./scripts/reset.sh     # borra TODO el estado (pide confirmación)
```

## Cómo hacer backup

```bash
./scripts/backup.sh                                   # genera backups/jenkins_home-<fecha>.tgz
./scripts/restore.sh backups/jenkins_home-<fecha>.tgz  # restaura (detiene Jenkins primero)
```

Detalle completo en
[docs/16-backup-y-recuperacion.md](./docs/16-backup-y-recuperacion.md).

## Cómo solucionar errores comunes

| Problema | Causa probable | Solución |
|---|---|---|
| Jenkins no inicia / reinicia en bucle | Error de sintaxis en `casc/jenkins.yaml` o plugin inválido | `docker compose logs jenkins`, corrige y reconstruye |
| Pide contraseña de instalación inicial | Imagen no reconstruida o CasC no cargó | `docker compose up -d --build`, confirma `.env` |
| `Checkout` falla al clonar | `GIT_REPO_URL` sigue siendo el placeholder | Edita `.env` con tu repositorio real |
| `permission denied` en el socket Docker | Problema de privilegios sobre `/var/run/docker.sock` | El controller corre como `root` en este lab; revisa si lo cambiaste |
| Puerto 8080 ocupado | Otro proceso local lo usa | Cambia `JENKINS_HTTP_PORT` en `.env` |
| `Could not find credentials entry` | El `credentialsId` del Jenkinsfile no coincide con uno definido | Revisa **Manage Jenkins → Credentials** |

Lista completa (16 problemas con síntoma/causa/diagnóstico/solución) en
[docs/17-troubleshooting.md](./docs/17-troubleshooting.md).

## Buenas prácticas (resumen)

- Mantén el pipeline versionado en el repositorio (`Jenkinsfile`), nunca solo
  en la UI de un job.
- Separa controller y agentes en cualquier Jenkins real (este laboratorio usa
  `agent any` solo para simplificar la clase).
- Nunca pongas secretos en texto plano — usa el almacén de credenciales de
  Jenkins y `withCredentials`.
- Define timeouts (`options { timeout(...) }`) y retención de builds
  (`buildDiscarder`) en todo pipeline real.
- Publica reportes de pruebas siempre en `post { always {} }`.
- Limpia contenedores y workspaces al final de cada etapa/pipeline.
- Haz backup de `JENKINS_HOME` antes de cambios sensibles.
- No corras pruebas de performance en cada commit — resérvalas para releases
  o ejecuciones programadas (ver [docs/12](./docs/12-pruebas-y-calidad.md)).

Detalle completo (18 puntos) en la sección de buenas prácticas de
[docs/00-guia-clase-magistral.md](./docs/00-guia-clase-magistral.md) y a lo
largo de cada documento de `/docs`.

## Próximos pasos

- Migrar el job a un **Multibranch Pipeline** y experimentar con
  `when { branch 'main' }`.
- Reemplazar `loggedInUsersCanDoAnything` por autorización basada en matriz
  con roles reales (ver [docs/15-seguridad.md](./docs/15-seguridad.md)).
- Publicar la imagen Docker a un registro real (Docker Hub, GHCR, ACR, ECR,
  Artifact Registry) siguiendo [docs/14](./docs/14-reportes-y-artefactos.md).
- Conectar un webhook real si Jenkins corre en un servidor con URL pública.
- Sumar un agente dedicado (SSH o Docker Cloud) y dejar de ejecutar builds en
  el built-in node del controller.

## Elementos que requieren configuración manual

- **Webhook real** de GitHub/GitLab: requiere una URL pública alcanzable
  (túnel tipo `ngrok` solo para demostración, nunca en producción).
- **Credenciales reales de un registro de contenedores** (Docker Hub, GHCR,
  ECR, ACR, Artifact Registry): este repositorio solo incluye una credencial
  de ejemplo con valores ficticios.
- **Aprobación manual** del stage `Deploy` cuando `ENVIRONMENT=production`:
  requiere interacción humana en la UI en cada build a ese ambiente, por
  diseño.

## Licencia / uso

Material educativo para el curso ICC-443 (PUCMM). Libre de usar y adaptar
para fines educativos.
