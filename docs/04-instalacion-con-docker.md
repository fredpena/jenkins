# 04 — Instalación de Jenkins con Docker

## Concepto

En vez de instalar Jenkins directamente sobre un sistema operativo, lo
empaquetamos en una imagen Docker propia (`jenkins/jenkins/Dockerfile`) que
parte de la imagen oficial `jenkins/jenkins:lts-jdk21` y le agrega: el Docker
CLI, los plugins fijados en `plugins.txt`, y la configuración de arranque
(`casc/jenkins.yaml`). El resultado es un entorno **reproducible**: cualquier
persona que clone este repositorio obtiene el mismo Jenkins, configurado
igual, sin pasos manuales.

### Docker outside of Docker (DooD)

El pipeline necesita construir y correr imágenes Docker (`Docker Build`,
`Integration Test`, `Performance Test`). Para lograrlo sin instalar un daemon
Docker completo *dentro* del contenedor de Jenkins (Docker-in-Docker, más
pesado y con sus propios problemas de aislamiento), este laboratorio monta el
socket del daemon del **host**:

```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
```

El contenedor de Jenkins solo tiene el **cliente** (`docker` CLI) instalado;
cuando el pipeline ejecuta `docker build ...`, esa orden viaja por el socket y
la ejecuta el daemon del host. Los contenedores que el pipeline crea (la app,
JMeter) son "hermanos" del contenedor de Jenkins, no "hijos" anidados dentro
de él.

**Por qué se usa**: es la forma más simple y liviana de dar a Jenkins acceso a
Docker sin duplicar un daemon completo.

**Qué riesgo representa**: cualquier proceso con acceso a `/var/run/docker.sock`
tiene, en la práctica, privilegios equivalentes a **root en el host** — puede
crear un contenedor que monte `/` del host y leer/escribir cualquier archivo
del sistema. Si el pipeline de Jenkins ejecutara código no confiable (por
ejemplo, un Pull Request de un desconocido con permiso de modificar el
Jenkinsfile), ese código tendría control total del host.

**Por qué es aceptable en este laboratorio**: es un entorno local, de un solo
usuario, sin exposición a internet ni a código no confiable de terceros.

**Alternativas para producción**: agentes Docker dedicados y efímeros (que no
comparten el socket del host que aloja el controller), Kaniko (construye
imágenes OCI sin necesitar un daemon Docker ni privilegios elevados), Docker
rootless o `sysbox` (aíslan mejor el acceso), o runners gestionados por un
proveedor cloud con políticas de seguridad más estrictas. Ver
[docs/15-seguridad.md](./15-seguridad.md) para el detalle completo.

## Ejemplo práctico

```bash
cp .env.example .env      # variables ficticias, ajustables
docker compose up -d --build
docker compose logs -f jenkins
```

O, más simple, con el script wrapper:

```bash
./scripts/start.sh
```

Ambos comandos construyen `jenkins/jenkins/Dockerfile`, levantan el
contenedor, esperan el healthcheck (`curl http://localhost:8080/login`) y
dejan Jenkins accesible en `http://localhost:8080`.

## Cuándo usarlo

Este enfoque (Jenkins + Docker Compose + CasC) es ideal para: laboratorios de
aprendizaje, entornos de prueba desechables, y demos reproducibles. Para un
controller de producción con alta disponibilidad, se necesitan
consideraciones adicionales (almacenamiento persistente robusto, backups
automatizados fuera del host, posiblemente Kubernetes en vez de Docker
Compose plano).

## Errores comunes

- Olvidar copiar `.env.example` a `.env` y que `docker compose` falle por
  variables no definidas.
- Confundir "Docker-in-Docker" con "Docker outside of Docker": son
  arquitecturas distintas con implicaciones de seguridad distintas.
- No esperar al healthcheck y asumir que Jenkins está listo apenas el
  contenedor arranca (CasC y la carga de plugins toman tiempo la primera vez).
- Permisos denegados al acceder a `/var/run/docker.sock` en Linux (ver
  [docs/17-troubleshooting.md](./17-troubleshooting.md)).

## Buenas prácticas

- Fija la versión de la imagen base cuando la clase deba ser 100%
  reproducible byte a byte (ver el comentario en `jenkins/Dockerfile`).
- No expongas el puerto 8080 de este laboratorio a una red compartida sin
  cambiar antes la contraseña de administrador en `.env`.
- Usa `docker compose logs -f jenkins` para diagnosticar antes de asumir que
  algo "no funciona".
- Usa los scripts (`start.sh`, `stop.sh`, `reset.sh`) en vez de recordar los
  comandos de `docker compose` de memoria.

## Preguntas de comprobación

1. ¿Qué diferencia hay entre montar `/var/run/docker.sock` y correr un daemon
   Docker completo dentro del contenedor de Jenkins?
2. ¿Por qué acceso a ese socket equivale, en la práctica, a acceso root sobre
   el host?
3. ¿Qué alternativa usarías si tuvieras que operar Jenkins con Docker en un
   entorno multiusuario expuesto a internet?

## Ejercicio sugerido

Levanta el laboratorio con `./scripts/start.sh`, y mientras Jenkins arranca,
corre `docker compose logs -f jenkins` en otra terminal. Identifica en el log
el momento exacto en que: (a) se aplica la configuración de CasC, y (b)
Jenkins queda listo para recibir requests HTTP.
