# 14 — Reportes y artefactos

## Concepto

Un **artefacto** es cualquier archivo producido por un build que quieres
conservar más allá de la vida del workspace (que puede limpiarse o
reutilizarse en el siguiente build): un `.jar`, un reporte HTML, resultados
crudos de una prueba de performance. Jenkins los archiva con
`archiveArtifacts` y los deja descargables desde la UI de cada build.

Un **reporte** (JUnit, JaCoCo, HTML de JMeter) es una interpretación
estructurada de esos datos que Jenkins sabe **renderizar** dentro de la UI
(gráficas de tendencia, tablas), no solo un archivo para descargar.

## Ejemplo práctico

```groovy
post {
    always {
        archiveArtifacts artifacts: "${APP_DIR}/target/*.jar", fingerprint: true, allowEmptyArchive: true
        cleanWs()
    }
}
```

- `fingerprint: true`: Jenkins calcula un hash del artefacto y puede rastrear
  en qué otros builds/jobs se usó exactamente ese mismo archivo — útil para
  responder "¿este .jar en producción viene de qué build?".
- `allowEmptyArchive: true`: si el patrón no encuentra archivos (por ejemplo,
  el build falló antes de empaquetar), el step no rompe el pipeline por eso.

La etapa `Performance Test` archiva además el reporte HTML completo de
JMeter:

```groovy
archiveArtifacts artifacts: 'reports/performance/**', allowEmptyArchive: true
```

## Cómo descargar artefactos

Desde la UI: entra al build específico → **Artifacts** (panel lateral) →
descarga el archivo individual, o todos como `.zip`. Desde la API REST:
`GET /job/jenkins-masterclass/<build>/artifact/<ruta>`.

## Cuándo usarlo

Archiva siempre el artefacto final de despliegue (el `.jar`, la imagen
etiquetada) y cualquier reporte que no tenga una vista nativa integrada en
Jenkins (como el HTML de JMeter). No archives archivos temporales o
intermedios sin valor fuera del build mismo — inflan `JENKINS_HOME` sin
necesidad.

## Errores comunes

- Archivar directorios completos con dependencias (`node_modules/`,
  `.m2/repository`) por error de un patrón demasiado amplio — satura el
  disco del controller rápidamente.
- No usar `allowEmptyArchive`, causando que builds que fallan antes de
  generar el artefacto fallen *también* en el step de archivado, ocultando la
  causa real.
- No configurar `buildDiscarder` (ver `options` del `Jenkinsfile`): sin
  retención, los artefactos de builds antiguos se acumulan indefinidamente.

## Buenas prácticas

- Combina `archiveArtifacts` con `buildDiscarder(logRotator(...))` para
  limitar cuántos builds (y sus artefactos) se conservan.
- Usa `fingerprint: true` en artefactos que quieras rastrear entre jobs/builds.
- Publica reportes con su plugin nativo cuando exista (`junit`, `jacoco`,
  `htmlpublisher`) en vez de solo archivar el archivo crudo — la UI se vuelve
  mucho más útil.

## Integración con un registro de imágenes (siguiente paso natural)

Este laboratorio construye la imagen Docker pero **no** la publica a ningún
registro externo (ver [docs/13-docker-en-pipelines.md](./13-docker-en-pipelines.md)).
Para dar ese siguiente paso en un proyecto real:

- **Docker Hub**: `docker login` con credenciales de Jenkins + `docker push
  usuario/imagen:tag`.
- **GitHub Container Registry (GHCR)**: mismo patrón, usando un Personal
  Access Token con permiso `write:packages` como credencial.
- **Azure Container Registry (ACR)**: `az acr login` o credenciales de
  service principal + `docker push`.
- **Amazon ECR**: `aws ecr get-login-password | docker login ...` + push,
  típicamente con credenciales de un rol IAM asumido por el agente.
- **Google Artifact Registry**: `gcloud auth configure-docker` + push, con
  una cuenta de servicio como credencial.

En todos los casos, el patrón es el mismo mostrado en
[docs/09-credenciales-y-secretos.md](./09-credenciales-y-secretos.md):
`withCredentials` + login + push, nunca credenciales en texto plano.

## Preguntas de comprobación

1. ¿Qué diferencia hay entre "archivar un artefacto" y "publicar un reporte"?
2. ¿Para qué sirve `fingerprint: true` y en qué escenario real ayuda?
3. Si quisieras publicar la imagen de este laboratorio a GHCR, ¿qué tendrías
   que agregar al `Jenkinsfile` y a `jenkins/casc/jenkins.yaml`?

## Ejercicio sugerido

Corre el pipeline y, desde la UI, descarga el `.jar` archivado del build más
reciente. Verifica con `unzip -l` o `jar tf` que contiene las clases
compiladas esperadas (`edu/pucmm/app/...`).
