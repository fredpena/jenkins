# Guía de clase magistral — Jenkins de cero a un pipeline real con Docker

Guía para el instructor. Diseñada para una clase de **2 a 3 horas**, práctica
desde el primer bloque. Usa este repositorio (`jenkins/`) como base completa
del laboratorio.

## Objetivos de aprendizaje

Al terminar la clase, el estudiante debe poder:

1. Explicar qué es CI/CD y diferenciar Continuous Integration, Delivery y
   Deployment.
2. Levantar Jenkins con Docker de forma reproducible.
3. Crear y entender un pipeline como código (`Jenkinsfile`).
4. Conectar Jenkins con un repositorio Git.
5. Ejecutar compilaciones y pruebas automatizadas, y publicar sus reportes.
6. Archivar artefactos.
7. Construir una imagen Docker desde el pipeline.
8. Manejar credenciales de forma segura (`withCredentials`).
9. Diagnosticar fallos comunes del pipeline y del propio Jenkins.

## Prerrequisitos del estudiante

- Docker y Docker Compose v2 instalados y funcionando (`docker compose
  version`).
- Repositorio clonado (`jenkins/`, esta carpeta).
- Conocimientos básicos de Git, HTTP y línea de comandos.
- No se necesita tener Maven ni Java instalados localmente — el pipeline
  compila la app de ejemplo (`app/`) dentro de contenedores.

## El caso práctico

El sistema construido y probado es **Tasks API**, una aplicación Spring Boot
deliberadamente pequeña (`app/`), con persistencia en memoria (sin base de
datos externa) para que **todo el pipeline** — build, test, empaquetado,
imagen Docker, health check, prueba de performance — corra sin depender de
ningún servicio adicional. Esto mantiene el foco de la clase en **Jenkins**,
no en administrar infraestructura de la aplicación.

## Agenda sugerida (2h 30min – 3h)

### Bloque 1 — Fundamentos de CI/CD (15 min)

- **Conceptos**: Integración continua, entrega continua, despliegue
  continuo. Ver [docs/01-introduccion-ci-cd.md](./01-introduccion-ci-cd.md).
- **Demostración**: dibujar en pizarra el flujo de un cambio de código sin
  CI/CD vs. con pipeline.
- **Preguntas**: ¿Qué diferencia hay entre Continuous Delivery y Continuous
  Deployment? ¿Por qué "tener un Jenkinsfile" no basta para decir que hay CI?
- **Ejercicio corto**: cada estudiante escribe en una oración qué problema de
  su propio proyecto (curso, tesis, trabajo) resolvería tener CI/CD.
- **Resultado esperado**: el grupo puede explicar la diferencia entre los
  tres términos sin confundirlos.

### Bloque 2 — Arquitectura de Jenkins (15 min)

- **Conceptos**: controller, agent, node, executor, workspace, queue, job,
  build, plugin, `JENKINS_HOME`. Ver [docs/03-arquitectura-jenkins.md](./03-arquitectura-jenkins.md).
- **Demostración**: diagrama controller/agente en pizarra, señalando dónde
  vive cada concepto en este laboratorio (`docker-compose.yml`, volumen
  `jenkins_home`).
- **Preguntas**: ¿Por qué separar controller y agentes en producción?
- **Ejercicio corto**: identificar, en `docker-compose.yml`, qué línea
  corresponde a `JENKINS_HOME`.
- **Resultado esperado**: el estudiante distingue controller de agente antes
  de tocar la UI.

### Bloque 3 — Jenkins con Docker (20 min)

- **Conceptos**: imagen propia del controller, Configuration as Code, Docker
  outside of Docker. Ver [docs/04-instalacion-con-docker.md](./04-instalacion-con-docker.md).
- **Demostración en vivo**:
  ```bash
  cp .env.example .env
  ./scripts/start.sh
  ```
  Mientras levanta, recorrer `jenkins/jenkins/Dockerfile`,
  `jenkins/jenkins/casc/jenkins.yaml` y explicar el riesgo del socket de
  Docker (ver [docs/15-seguridad.md](./15-seguridad.md)).
- **Preguntas**: ¿Por qué el controller corre como `root` en este
  laboratorio? ¿Qué alternativa usarías en producción para dar acceso a
  Docker sin ese riesgo?
- **Ejercicio corto**: iniciar sesión en `http://localhost:8080` con las
  credenciales de `.env`.
- **Resultado esperado**: Jenkins corriendo, accesible, configurado sin pasos
  manuales.

### Bloque 4 — Primer pipeline (25 min)

- **Conceptos**: Jenkinsfile, pipeline declarativo, `agent`, `stages`,
  `steps`, `post`. Ver [docs/06-jenkinsfile.md](./06-jenkinsfile.md) y
  [docs/07-pipeline-declarativo.md](./07-pipeline-declarativo.md).
- **Demostración en vivo**: abrir el `Jenkinsfile` del repo, recorrer etapa
  por etapa hasta `Package`, y disparar el primer build desde el job
  `jenkins-masterclass` (creado por el seed job de CasC).
- **Preguntas**: ¿Qué diferencia hay entre `steps` y `post`? ¿Dónde corre
  realmente el contenido del `Jenkinsfile`?
- **Ejercicio corto**: [Ejercicio 2 de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-2--pipeline-de-tres-etapas) (pipeline mínimo de tres etapas).
- **Resultado esperado**: un build exitoso hasta `Package`, con el `.jar`
  generado en `app/target/`.

### Bloque 5 — Pruebas y reportes (20 min)

- **Conceptos**: pruebas unitarias vs. integración, reportes JUnit, por qué
  van en `post { always {} }`. Ver [docs/12-pruebas-y-calidad.md](./12-pruebas-y-calidad.md).
- **Demostración en vivo**: rompe una prueba en `TaskServiceTest`, corre el
  pipeline, muestra el build en rojo y el reporte JUnit señalando
  exactamente qué falló. Revierte el cambio.
- **Preguntas**: ¿Por qué el reporte se sigue publicando aunque la prueba
  falle?
- **Ejercicio corto**: [Ejercicio 3 de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-3--publicar-reportes-junit).
- **Resultado esperado**: el estudiante interpreta correctamente un reporte
  JUnit con fallos.

### Bloque 6 — Docker dentro del pipeline (20 min)

- **Conceptos**: `Docker Build`, tags (`BUILD_NUMBER`/`GIT_COMMIT`),
  `Integration Test` vía `docker exec`. Ver [docs/13-docker-en-pipelines.md](./13-docker-en-pipelines.md).
- **Demostración en vivo**: correr el pipeline completo hasta `Deploy`,
  mostrando `docker images` y `docker ps` en una terminal mientras corre.
- **Preguntas**: ¿Por qué `Integration Test` no publica un puerto al host?
- **Ejercicio corto**: [Ejercicio 6 de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-6--construir-una-imagen-docker).
- **Resultado esperado**: una imagen `tasks-api` construida, validada y
  corriendo en el ambiente elegido (`dev`/`qa`/`production`).

### Bloque 7 — Credenciales y seguridad (15 min)

- **Conceptos**: `withCredentials`, tipos de credenciales, riesgos de
  seguridad de este laboratorio (socket de Docker, autorización permisiva).
  Ver [docs/09-credenciales-y-secretos.md](./09-credenciales-y-secretos.md) y
  [docs/15-seguridad.md](./15-seguridad.md).
- **Demostración en vivo**: mostrar la etapa "Example: registry login" del
  `Jenkinsfile`, señalando que el password nunca aparece en el log.
- **Preguntas**: ¿Qué pasaría si alguien pusiera el password directamente en
  un `sh` interpolado en vez de usar `withCredentials`?
- **Ejercicio corto**: [Ejercicio 8 de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-8--agregar-credenciales-de-manera-segura).
- **Resultado esperado**: el estudiante puede explicar por qué este
  laboratorio es seguro *para un laboratorio*, pero no para producción.

### Bloque 8 — Integración con JMeter (20 min)

- **Conceptos**: por qué performance testing no corre en cada commit,
  criterios de aceptación automatizados. Ver [docs/12-pruebas-y-calidad.md](./12-pruebas-y-calidad.md)
  y la etapa `Performance Test` del `Jenkinsfile`.
- **Demostración en vivo**: disparar el pipeline con `RUN_PERFORMANCE=true`,
  abrir `reports/performance/html/index.html` al terminar, señalar el
  `errorPct` que el propio pipeline valida programáticamente.
- **Preguntas**: ¿Por qué `RUN_PERFORMANCE` es un parámetro opt-in y no
  corre siempre? ¿Qué estrategia usarían para un smoke test en cada Pull
  Request vs. un load test nocturno?
- **Ejercicio corto**: [Ejercicio 9 de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-9--integrar-una-prueba-jmeter).
- **Resultado esperado**: el estudiante identifica el error rate del reporte
  y explica si el build hubiera fallado con un umbral distinto.

### Bloque 9 — Ejercicio final (30 min)

- Ver [Ejercicio final de docs/18-ejercicios.md](./18-ejercicios.md#ejercicio-final--pipeline-completo-de-extremo-a-extremo):
  un pipeline completo, con `ENVIRONMENT=production` (aprobación manual) y
  `RUN_PERFORMANCE=true`.
- **Resultado esperado**: cada estudiante (o pareja) entrega un build exitoso
  con evidencia de las diez etapas del ejercicio final, y un párrafo con su
  reflexión.

## Retos adicionales (para estudiantes avanzados o tarea)

- Migrar el job `jenkins-masterclass` a un **Multibranch Pipeline** y probar
  `when { branch 'main' }` en la etapa `Deploy`.
- Reemplazar `loggedInUsersCanDoAnything` por autorización basada en matriz
  con al menos dos roles (ver el ejercicio de
  [docs/15-seguridad.md](./15-seguridad.md)).
- Integrar un registro de contenedores real (Docker Hub o GHCR) siguiendo
  [docs/14-reportes-y-artefactos.md](./14-reportes-y-artefactos.md), sin
  exponer credenciales reales en el repositorio.
- Descomentar y conectar el agente SSH opcional de `docker-compose.yml` (ver
  [docs/08-agentes-y-ejecutores.md](./08-agentes-y-ejecutores.md)) y mover la
  ejecución del pipeline fuera del built-in node.

## Cierre de la clase

- Repasar el ciclo completo: Checkout → Build → Test → Package → Docker
  Build → Integration Test → Performance Test → Approval → Deploy, pidiendo a
  un estudiante que lo explique con sus propias palabras.
- Enfatizar que un pipeline de CI/CD es la **fuente de verdad** de si un
  cambio está listo para producción — no el juicio individual de una
  persona.
- Recordar la regla de oro de seguridad: el socket de Docker montado en este
  laboratorio es aceptable **solo** porque es un entorno local sin código no
  confiable — nunca replicar esa configuración en un controller compartido o
  expuesto sin las alternativas descritas en
  [docs/15-seguridad.md](./15-seguridad.md).

## Qué debe entregar el estudiante al final

1. Captura o log del build exitoso del **Ejercicio final** (las diez etapas).
2. El reporte HTML de JMeter generado por ese build
   (`reports/performance/html/index.html`).
3. Un párrafo corto (5-10 líneas) explicando qué etapa del pipeline le
   pareció más relevante para un proyecto real propio, y por qué.
