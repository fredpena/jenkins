# 13 — Docker en pipelines

## Concepto

Usar Docker dentro de un pipeline permite: empaquetar la aplicación de forma
consistente (la misma imagen que se prueba es la que se despliega), validar
su comportamiento real en un contenedor (no solo "compila en mi máquina"), y
desplegar de forma reproducible. Este laboratorio construye, etiqueta,
ejecuta, valida y limpia una imagen Docker como parte del `Jenkinsfile`.

### Etiquetado (tags)

```groovy
IMAGE_TAG_BUILD  = "${env.BUILD_NUMBER}"
IMAGE_TAG_COMMIT = "${env.GIT_COMMIT ? env.GIT_COMMIT.take(7) : 'nogit'}"
```

```bash
docker build -t tasks-api:${BUILD_NUMBER} -t tasks-api:${GIT_COMMIT} app/
```

Dos tags para la misma imagen: `BUILD_NUMBER` es legible y estrictamente
incremental (útil para referenciar "el build 42"); `GIT_COMMIT` (abreviado a
7 caracteres) ata la imagen a un commit exacto, útil para trazabilidad ("¿qué
código exacto corre esta imagen?").

### Ciclo completo en el pipeline

1. **Build**: `docker build` con ambos tags.
2. **Run**: se levanta un contenedor de la imagen recién construida
   (`Integration Test`, y opcionalmente `Performance Test`).
3. **Health check**: se espera a que el propio `HEALTHCHECK` definido en
   `app/Dockerfile` reporte `healthy` antes de validar nada más.
4. **Stop / cleanup**: el contenedor se detiene (`--rm` lo elimina
   automáticamente) en el bloque `post` de esa etapa, pase lo que pase.

## Ejemplo práctico

```groovy
stage('Integration Test') {
    steps {
        sh """
            docker run -d --rm --name ${IMAGE_NAME}-it-${BUILD_NUMBER} \\
                -e BUILD_NUMBER=${IMAGE_TAG_BUILD} \\
                ${IMAGE_NAME}:${IMAGE_TAG_BUILD}
            timeout 60 sh -c '...esperar healthy...'
            docker exec ${IMAGE_NAME}-it-${BUILD_NUMBER} curl -fs http://localhost:8080/api/info
        """
    }
    post {
        always {
            sh "docker stop ${IMAGE_NAME}-it-${BUILD_NUMBER} || true"
        }
    }
}
```

Nótese `docker exec ... curl` en vez de publicar un puerto al host: evita
colisiones de puerto entre builds concurrentes y no requiere abrir ningún
puerto adicional en la máquina de Jenkins.

## Cuándo usarlo

Siempre que la aplicación se despliegue como contenedor. Si tu destino final
no es un contenedor (ej. un artefacto `.jar` desplegado directo a una VM), la
etapa `Docker Build` no aplicaría — adapta las etapas a tu forma real de
empaquetar y desplegar.

## Errores comunes

- Usar el tag `latest` como única referencia: pierdes la capacidad de saber
  exactamente qué build corre en cada ambiente.
- No limpiar contenedores de prueba, acumulando contenedores/imágenes
  huérfanos en el host de Jenkins hasta agotar disco.
- Publicar la imagen a un registry externo automáticamente sin que nadie lo
  haya pedido explícitamente — un push accidental a un registry compartido es
  difícil de revertir.

## Buenas prácticas

- Etiqueta siempre con algo trazable a un commit, además de cualquier tag
  "amigable".
- Limpia contenedores y redes de prueba en bloques `post`, no solo al final
  feliz del flujo.
- Solo publica (`docker push`) a un registro externo cuando el pipeline lo
  haga explícitamente y de forma condicionada (rama, aprobación) — ver
  [docs/14-reportes-y-artefactos.md](./14-reportes-y-artefactos.md) para
  cómo integrar Docker Hub, GHCR, ACR o ECR más adelante.
- No reconstruyas la imagen en cada etapa: constrúyela una vez y reutilízala.

## Preguntas de comprobación

1. ¿Por qué la etapa `Integration Test` usa `docker exec ... curl` en vez de
   publicar un puerto al host?
2. ¿Qué información distinta aporta el tag `BUILD_NUMBER` frente al tag
   `GIT_COMMIT`?
3. ¿Qué pasaría si el `post { always { docker stop ... } }` no existiera y la
   etapa fallara antes de detener el contenedor?

## Ejercicio sugerido

Modifica la etapa `Docker Build` para agregar un tercer tag, `latest`, y
discute con otro estudiante en qué casos ese tag adicional es útil y en
cuáles puede ser peligroso (pista: piensa en quién más podría estar
consumiendo `tasks-api:latest` en paralelo a tus builds).
