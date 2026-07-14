# 12 — Pruebas y calidad

## Concepto

Un pipeline de CI/CD sin pruebas automatizadas solo compila código — no
valida que funcione. Este laboratorio ejecuta y publica varios tipos de
verificación:

- **Pruebas unitarias**: `TaskServiceTest` — validan lógica aislada (la
  clase `TaskService`) sin levantar el contexto completo de Spring.
- **Pruebas de integración**: `TaskControllerIntegrationTest` — usan
  `@SpringBootTest` + `MockMvc` para validar el comportamiento HTTP real de
  los endpoints (incluye serialización JSON, validación de `@NotBlank`,
  manejo de errores).
- **Reportes JUnit**: Maven Surefire genera XML en
  `app/target/surefire-reports/*.xml`; el step `junit` de Jenkins los
  convierte en una vista gráfica (pruebas pasadas/fallidas, tendencia entre
  builds).
- **Cobertura de código**: JaCoCo instrumenta la ejecución de pruebas y el
  step `jacoco` de Jenkins publica el reporte de cobertura.
- **Fallo del pipeline cuando las pruebas fallan**: `./mvnw test` retorna un
  código de salida distinto de cero si alguna prueba falla, y eso
  automáticamente marca la etapa (y el build) como `FAILED` — no se necesita
  lógica adicional.

## Ejemplo práctico

```groovy
stage('Unit Test') {
    steps {
        sh '${APP_DIR}/mvnw -B -f ${APP_DIR}/pom.xml test'
    }
    post {
        always {
            junit testResults: "${APP_DIR}/target/surefire-reports/*.xml", allowEmptyResults: true
        }
    }
}
```

## Por qué los reportes van en `post { always { ... } }`

Si `mvn test` falla (alguna prueba falló), Jenkins marca la etapa como
fallida y, en un pipeline mal escrito, el pipeline podría detenerse **antes**
de publicar qué pruebas fallaron — dejando al desarrollador sin la evidencia
que más necesita en ese momento. El bloque `post { always { ... } }` se
ejecuta **sin importar** si los `steps` de esa etapa tuvieron éxito o
fallaron, garantizando que el reporte (y la razón del fallo) siempre queden
visibles en la UI. `allowEmptyResults: true` evita además que el propio step
`junit` falle el build si, por alguna razón, no se generó ningún XML.

## Cuándo usarlo

Publica reportes de pruebas en **cualquier** pipeline que ejecute pruebas
automatizadas — sin excepción. La cobertura es más discrecional: útil como
indicador de tendencia, pero no debería ser el único criterio de calidad (una
cobertura del 100% no garantiza ausencia de bugs).

## Errores comunes

- Poner el step `junit` dentro de `steps {}` en vez de `post { always {} }` —
  si la prueba falla antes de llegar a esa línea, el reporte nunca se
  publica.
- Usar `-DskipTests` en la etapa que debería estar corriendo las pruebas
  "para que el pipeline pase más rápido" — elimina el propósito de la etapa.
- Interpretar cobertura alta como sinónimo de "bien probado": cobertura mide
  qué líneas se ejecutaron, no si las aserciones son significativas.

## Buenas prácticas

- Ejecuta pruebas unitarias e integración en etapas separadas si su duración
  difiere mucho (las unitarias deberían fallar rápido, antes de invertir
  tiempo en integración).
- Publica reportes JUnit y de cobertura en `post`, siempre.
- Define un umbral mínimo de cobertura si tu organización lo requiere, pero
  documenta que es un indicador, no una garantía de calidad.
- Falla el pipeline ante pruebas rotas — nunca "temporalmente" las
  deshabilites para forzar un merge.

## Preguntas de comprobación

1. ¿Por qué el step `junit` debe vivir en `post { always {} }` y no en
   `steps {}`?
2. ¿Qué diferencia de propósito hay entre `TaskServiceTest` y
   `TaskControllerIntegrationTest` en `app/src/test`?
3. ¿Por qué una cobertura de código alta no es suficiente evidencia de
   calidad?

## Ejercicio sugerido

Rompe deliberadamente una prueba (por ejemplo, cambia una aserción en
`TaskServiceTest` para que falle) y corre el pipeline. Confirma que: (a) el
build queda `FAILED`, (b) el reporte JUnit sigue publicándose y muestra
exactamente qué prueba falló, y (c) el resto de etapas posteriores a `Unit
Test` no se ejecutan. Revierte el cambio al terminar.
