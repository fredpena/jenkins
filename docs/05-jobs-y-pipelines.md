# 05 — Jobs y Pipelines

## Concepto

Un **job** es la definición de "qué construir y cómo". Jenkins ofrece varios
tipos:

- **Freestyle Job**: configuración 100% via UI (formularios de "build steps",
  "post-build actions"). No versionable como código de forma nativa — el
  "código" del job vive en la base de datos de Jenkins, no en tu repositorio.
  Es el tipo de job más antiguo de Jenkins.
- **Pipeline Job**: el job ejecuta un script (`Jenkinsfile`), ya sea pegado en
  la UI o (recomendado) leído desde el control de versiones ("Pipeline script
  from SCM"). Es el estándar moderno.
- **Multibranch Pipeline**: Jenkins escanea automáticamente un repositorio y
  crea/destruye un Pipeline Job por cada rama (y opcionalmente Pull Request)
  que contenga un `Jenkinsfile`. Ideal para equipos con muchas ramas activas.

## Ejemplo práctico

El seed job de este laboratorio (definido en `jenkins/casc/jenkins.yaml`) crea
un **Pipeline Job** llamado `jenkins-masterclass`, configurado como "Pipeline
script from SCM": apunta al repositorio Git configurado en `.env`
(`GIT_REPO_URL`, `GIT_BRANCH`) y lee el `Jenkinsfile` de la raíz del
repositorio (`JENKINSFILE_PATH`). Esto significa que **el pipeline mismo está
versionado junto al código** — cualquier cambio al `Jenkinsfile` se refleja en
la siguiente ejecución, sin tocar la configuración de Jenkins.

## Cuándo usarlo

- **Freestyle**: solo para tareas triviales y aisladas donde no importa la
  trazabilidad ni la reproducibilidad (hoy en día, rara vez se justifica para
  un pipeline de aplicación real).
- **Pipeline (single branch)**: cuando tienes una rama principal clara (ej.
  `main`) y quieres un pipeline sencillo — como este laboratorio.
- **Multibranch Pipeline**: cuando trabajas con Pull Requests o múltiples
  ramas activas y quieres que cada una tenga su propio pipeline
  automáticamente, sin crear jobs a mano.

## Errores comunes

- Configurar el Pipeline Job pegando el script Groovy directamente en la UI
  ("Pipeline script") en vez de "Pipeline script from SCM" — se pierde el
  versionado junto al código y nadie revisa esos cambios en un Pull Request.
- Crear un Freestyle Job para lo que debería ser un Pipeline versionado.
- En un Multibranch Pipeline, olvidar que Jenkins necesita permisos para
  *descubrir* ramas (webhook o escaneo periódico) — si nunca escanea, nunca
  aparecen jobs nuevos.

## Buenas prácticas

- Prefiere siempre Pipeline sobre Freestyle para cualquier flujo real de
  CI/CD.
- Usa "Pipeline script from SCM", nunca pegues el script en la UI.
- Usa Multibranch Pipeline cuando el flujo de trabajo del equipo se basa en
  Pull Requests hacia varias ramas activas.
- Nombra los jobs de forma descriptiva y consistente (ej.
  `equipo-servicio-ambiente`).

## Preguntas de comprobación

1. ¿Por qué un Freestyle Job es más difícil de auditar en un Pull Request que
   un Pipeline Job basado en `Jenkinsfile`?
2. ¿Qué ventaja concreta tiene "Pipeline script from SCM" sobre pegar el
   script directamente en la configuración del job?
3. ¿Cuándo elegirías Multibranch Pipeline en vez de un Pipeline Job simple?

## Ejercicio sugerido

En la UI de Jenkins, entra a la configuración del job `jenkins-masterclass`
(creado por el seed job) y verifica que está configurado como "Pipeline script
from SCM" apuntando a tu repositorio. Después, crea manualmente un segundo
Pipeline Job (**New Item → Pipeline**) que solo imprima `echo "hola mundo"` en
un `sh` step, sin usar SCM, para experimentar la diferencia.
