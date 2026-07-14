# 07 — Pipeline declarativo vs. scripted

## Concepto

Jenkins soporta dos "dialectos" de Groovy para pipelines:

- **Scripted Pipeline**: Groovy puro, con control de flujo explícito
  (`node { stage('x') { ... } }`). Máxima flexibilidad, pero también máxima
  complejidad — fácil de escribir código difícil de leer o mantener.
- **Declarative Pipeline**: una estructura fija y opinionada
  (`pipeline { agent {} options {} stages {} post {} }`) que cubre el 95% de
  los casos con una sintaxis más simple, validable, y con mejores mensajes de
  error. Permite "escapar" a Groovy puro dentro de un bloque `script {}`
  cuando se necesita lógica que la sintaxis declarativa no expresa
  directamente.

Este laboratorio usa **exclusivamente declarativo** — es el estándar
recomendado hoy para cualquier pipeline nuevo.

### Bloques principales de un pipeline declarativo

| Bloque | Para qué sirve | Ejemplo en este repo |
|---|---|---|
| `agent` | Dónde ejecutar | `agent any` (built-in node) |
| `environment` | Variables disponibles en todo el pipeline | `IMAGE_NAME`, tags de Docker |
| `parameters` | Entradas configurables al disparar el build | `ENVIRONMENT`, `RUN_PERFORMANCE` |
| `options` | Comportamiento del pipeline en sí | `timeout`, `buildDiscarder`, `timestamps` |
| `stages` / `stage` | Las etapas visibles del pipeline | `Checkout`, `Build`, `Deploy`, ... |
| `steps` | Los comandos dentro de una etapa | `sh`, `junit`, `archiveArtifacts` |
| `post` | Acciones al final (de una etapa o del pipeline completo) | publicar reportes, limpiar workspace |
| `when` | Condición para ejecutar una etapa | `Performance Test` solo si `RUN_PERFORMANCE` |
| `input` | Pausa a esperar aprobación humana | `Approval` antes de `production` |

## Ejemplo práctico

```groovy
stage('Performance Test') {
    when {
        expression { return params.RUN_PERFORMANCE }
    }
    steps {
        sh 'docker run --rm ... jmeter-runner:${BUILD_NUMBER} -n -t ...'
    }
    post {
        always {
            archiveArtifacts artifacts: 'reports/performance/**', allowEmptyArchive: true
        }
    }
}
```

Este fragmento (adaptado del `Jenkinsfile` real) muestra `when` (ejecución
condicional), `steps`, y un `post` **local a la etapa** — se ejecuta al
terminar esa etapa específica, además del `post` global del pipeline.

## Cuándo usarlo

Usa declarativo por defecto, siempre. Considera `script {}` dentro de una
etapa declarativa solo cuando necesites lógica que la sintaxis declarativa no
cubre directamente (loops complejos, estructuras de datos, condicionales
anidados) — como el bloque `script` de la etapa `Deploy` de este repo, que
calcula el puerto según el ambiente con un mapa Groovy.

Reserva scripted puro para migraciones de pipelines muy antiguos o casos
extremadamente dinámicos que declarativo no puede expresar ni con `script {}`.

## Errores comunes

- Envolver *todo* el pipeline en un solo bloque `script {}` gigante dentro de
  declarativo — pierdes las validaciones y la claridad visual de `stages`.
- Olvidar que variables de `environment` son strings (útil recordarlo al
  comparar o hacer aritmética).
- Usar `when { branch 'main' }` sin entender que solo aplica a Multibranch
  Pipeline (para un Pipeline Job simple, la rama ya está fija en la
  configuración del job).

## Buenas prácticas

- Empieza siempre en declarativo; solo baja a `script {}` cuando lo
  necesites, y mantenlo lo más pequeño posible.
- Un `stage` = una responsabilidad clara y nombrada en el mismo idioma que el
  resto del pipeline.
- Usa `post { always {} }` para todo lo que deba ejecutarse pase lo que pase
  (reportes, limpieza) — ver [docs/12-pruebas-y-calidad.md](./12-pruebas-y-calidad.md).

## Preguntas de comprobación

1. ¿Qué gana un equipo al usar pipeline declarativo en vez de scripted, en
   términos de mantenibilidad?
2. ¿Cuándo es razonable usar un bloque `script {}` dentro de un pipeline
   declarativo?
3. En el `Jenkinsfile` de este repo, ¿qué etapa usa `when` y bajo qué
   condición se salta?

## Ejercicio sugerido

Agrega una nueva etapa `Lint` (puedes simularla con `sh 'echo "Lint OK"'`)
justo después de `Validate`, que solo se ejecute `when` el parámetro
`ENVIRONMENT` sea distinto de `production`. Ejecuta el pipeline dos veces con
parámetros distintos y confirma que la etapa aparece u omite según
corresponda.
