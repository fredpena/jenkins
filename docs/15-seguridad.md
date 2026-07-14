# 15 — Seguridad

## Concepto

Jenkins, por su naturaleza (ejecuta código arbitrario definido en
`Jenkinsfile`s, con acceso a credenciales y a menudo a infraestructura de
despliegue), es un objetivo de alto valor si se compromete. Este documento
cubre los controles de seguridad relevantes y, explícitamente, las
**concesiones inseguras** que este laboratorio hace a propósito para
simplificar la clase — y qué se haría distinto en producción.

### Usuarios y roles

`jenkins/casc/jenkins.yaml` define un único usuario administrador
(`securityRealm.local`) con `authorizationStrategy:
loggedInUsersCanDoAnything`. Esto significa: **cualquier** usuario autenticado
puede hacer **cualquier cosa** (crear jobs, ver/editar credenciales de otros,
administrar el sistema). Aceptable con un solo usuario en un laboratorio
local. En producción, se reemplaza por autorización basada en **matriz o
roles** (plugin `matrix-auth`, ya incluido en `plugins.txt`), aplicando el
**principio de menor privilegio**: cada usuario o equipo solo puede operar
sobre los jobs que le corresponden.

### Credenciales

Ver [docs/09-credenciales-y-secretos.md](./09-credenciales-y-secretos.md) para
el detalle de tipos y uso. Resumen de seguridad: nunca en texto plano en el
repositorio, siempre vía el almacén cifrado de Jenkins, referenciadas por ID,
nunca impresas en logs.

### Riesgos de plugins

Cada plugin instalado es código de terceros ejecutándose con los mismos
privilegios que el propio Jenkins. Más plugins = más superficie de ataque y
más trabajo de mantenimiento (parches de seguridad). `plugins.txt` en este
laboratorio instala solo lo que el pipeline realmente usa.

### Actualizaciones

Jenkins publica avisos de seguridad regularmente (tanto del core como de
plugins). Un Jenkins desactualizado con acceso a credenciales de producción
es una de las formas más comunes de comprometer una organización a través de
CI/CD. Actualiza deliberadamente (revisa el changelog, prueba en un entorno
no productivo primero), pero actualiza.

### Principio de menor privilegio

Aplica en capas: el usuario que opera Jenkins, las credenciales que el
pipeline usa (un token que solo puede hacer *push* de imágenes, no borrar el
registro completo), y los permisos del propio proceso de Jenkins en el
sistema operativo/contenedor donde corre.

### Separación entre controller y agents

Ver [docs/08-agentes-y-ejecutores.md](./08-agentes-y-ejecutores.md). En
producción, el controller no debería ejecutar builds de aplicación — solo
coordinar. Esto limita el impacto de un build comprometido (dependencia
maliciosa, Pull Request de un tercero) al agente donde corrió, no al
controller completo con todas sus credenciales.

## El riesgo del socket de Docker (`/var/run/docker.sock`)

Este laboratorio monta `/var/run/docker.sock` dentro del contenedor de
Jenkins para que el pipeline pueda construir y correr imágenes (ver
[docs/04-instalacion-con-docker.md](./04-instalacion-con-docker.md) y
[docs/13-docker-en-pipelines.md](./13-docker-en-pipelines.md)).

- **Por qué se usa**: es la forma más simple de dar a un pipeline la
  capacidad de `docker build`/`docker run` sin instalar un daemon Docker
  completo dentro del propio contenedor de Jenkins.
- **Qué riesgo representa**: acceso a ese socket equivale, en la práctica, a
  privilegios de **root sobre el host** — cualquier proceso con ese acceso
  puede lanzar un contenedor que monte `/` del host (`docker run -v
  /:/host ...`) y leer o modificar cualquier archivo del sistema operativo
  anfitrión, incluyendo credenciales de otros servicios.
- **Por qué es aceptable solo en este laboratorio**: es un entorno local, de
  un único usuario, que no ejecuta código de terceros no confiable ni está
  expuesto a una red compartida.
- **Alternativas para producción**:
  - **Agentes Docker dedicados** que no comparten el daemon del host que aloja
    el controller (aislamiento real entre "quien coordina" y "quien tiene el
    poder de root").
  - **Kaniko**: construye imágenes OCI sin necesitar un daemon Docker ni
    privilegios de root.
  - **Docker rootless** o **sysbox**: ejecutan contenedores sin que el
    proceso host corra como root, reduciendo drásticamente el impacto de un
    escape de contenedor.
  - **Runners gestionados** de un proveedor cloud, con aislamiento y
    políticas de seguridad ya auditadas por ese proveedor.

## Configuraciones inseguras de este laboratorio (explícitas)

| Configuración | Dónde | Por qué es insegura | Por qué es aceptable aquí |
|---|---|---|---|
| Controller corre como `root` | `jenkins/Dockerfile` | Un proceso comprometido tiene privilegios totales dentro del contenedor | Evita depender del GID del grupo `docker` del host, que varía entre SO |
| `loggedInUsersCanDoAnything` | `casc/jenkins.yaml` | Cualquier usuario autenticado tiene control total | Solo existe un usuario (admin) en el laboratorio |
| `runSetupWizard=false` + admin fijo | `jenkins/Dockerfile` | Contraseña conocida de antemano si no se cambia `.env` | El laboratorio no está expuesto fuera de tu máquina |
| Socket de Docker montado | `docker-compose.yml` | Acceso equivalente a root del host | Sin código no confiable ni exposición de red |

## Preguntas de comprobación

1. ¿Por qué el acceso a `/var/run/docker.sock` es equivalente, en la
   práctica, a tener privilegios de root sobre el host?
2. ¿Qué cambiarías en `jenkins/casc/jenkins.yaml` para operar este laboratorio
   con un equipo de varias personas con distintos niveles de acceso?
3. ¿Por qué "más plugins instalados" no es gratis desde el punto de vista de
   seguridad, aunque cada plugin individualmente parezca inofensivo?

## Ejercicio sugerido

Reescribe `jenkins/casc/jenkins.yaml` para reemplazar
`loggedInUsersCanDoAnything` por una `authorizationStrategy` basada en
`globalMatrix`, definiendo dos roles: uno de solo lectura y otro de
administrador completo. Prueba iniciando sesión con un segundo usuario de
solo lectura y confirma que no puede disparar builds.
