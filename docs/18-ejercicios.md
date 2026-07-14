# 18 — Ejercicios

Ejercicios progresivos. Cada uno construye sobre el anterior; se recomienda
hacerlos en orden. Todos usan este mismo repositorio como base.

## Ejercicio 1 — Levantar Jenkins con Docker

Levanta el laboratorio completo y confirma acceso a la UI.

```bash
cp .env.example .env
./scripts/start.sh
```

**Resultado esperado**: puedes iniciar sesión en `http://localhost:8080` con
el usuario y contraseña de `.env`.

## Ejercicio 2 — Pipeline de tres etapas

Crea un **nuevo** Pipeline Job (sin usar el seed job) con un `Jenkinsfile` de
prueba de solo tres etapas: `Checkout`, `Build`, `Test`, usando `echo` en vez
de comandos reales de Maven.

**Resultado esperado**: el pipeline corre y muestra las tres etapas en la
vista de stage view.

## Ejercicio 3 — Publicar reportes JUnit

Sobre el `Jenkinsfile` real de este repositorio, confirma que la etapa `Unit
Test` publica el reporte JUnit correctamente. Rompe una prueba a propósito
(ver el ejercicio de [docs/12-pruebas-y-calidad.md](./12-pruebas-y-calidad.md))
y observa cómo cambia la vista de "Test Result Trend".

**Resultado esperado**: puedes explicar por qué el reporte se publica en
`post { always {} }` y no en `steps {}`.

## Ejercicio 4 — Archivar el artefacto generado

Confirma que el `.jar` de `app/target/tasks-api.jar` queda archivado al final
del build y descárgalo desde la UI.

**Resultado esperado**: el artefacto aparece en el panel "Artifacts" del
build y se puede descargar.

## Ejercicio 5 — Agregar parámetros al pipeline

Agrega un nuevo parámetro `string` llamado `RELEASE_NOTES` (descripción libre
del build) y haz que la etapa `Validate` lo imprima con `echo`.

**Resultado esperado**: al disparar el build manualmente, la UI pide ese
parámetro y su valor aparece en el log de `Validate`.

## Ejercicio 6 — Construir una imagen Docker

Sin mirar el `Jenkinsfile` existente, escribe desde cero una etapa
`Docker Build` que construya `app/` y la etiquete con `${BUILD_NUMBER}`.
Compara tu resultado con la etapa real del repositorio.

**Resultado esperado**: `docker images` muestra la imagen `tasks-api` recién
construida con el tag correspondiente.

## Ejercicio 7 — Aprobación manual antes de despliegue

Sin usar el parámetro `ENVIRONMENT` existente, agrega una segunda condición
de aprobación: que la etapa `Approval` también pida confirmación si
`RUN_PERFORMANCE` fue `true` (independientemente del ambiente).

**Resultado esperado**: el pipeline se detiene esperando aprobación humana en
ambos casos (producción, o performance test activado), y continúa solo tras
aprobar.

## Ejercicio 8 — Agregar credenciales de manera segura

Crea una nueva credencial "Secret Text" y una etapa de prueba que la
consuma con `withCredentials`, confirmando en el log que el valor real nunca
se imprime (aunque intentes hacerlo con `echo` directo — Jenkins debe
enmascararlo).

**Resultado esperado**: el log muestra `****` en vez del valor real de la
credencial.

## Ejercicio 9 — Integrar una prueba JMeter

Modifica los parámetros por defecto de la etapa `Performance Test`
(`PERF_THREADS`, `PERF_RAMPUP`, `PERF_LOOPS`) para simular una carga más
agresiva, dispara el pipeline con `RUN_PERFORMANCE=true`, y analiza el
reporte HTML generado en `reports/performance/html/index.html`.

**Resultado esperado**: puedes explicar el error rate y el tiempo de
respuesta promedio observado, y decir si el criterio de aceptación (5% de
error) se cumplió.

## Ejercicio final — Pipeline completo de extremo a extremo

Sin modificar el `Jenkinsfile` existente (o partiendo de una copia), verifica
que un solo pipeline cumple, en orden, con:

1. Descargar el código (`Checkout`).
2. Compilar (`Build`).
3. Ejecutar pruebas (`Unit Test`).
4. Publicar reportes (`post { junit }`).
5. Construir una imagen (`Docker Build`).
6. Levantar la aplicación (`Integration Test` / `Performance Test`).
7. Validar el endpoint de salud (`/actuator/health` vía `docker exec curl`).
8. Ejecutar una prueba JMeter (`Performance Test`, con `RUN_PERFORMANCE=true`).
9. Archivar artefactos y reportes (`post { archiveArtifacts }` +
   `archiveArtifacts` de `reports/performance/**`).
10. Solicitar aprobación para desplegar (`Approval`, con `ENVIRONMENT=production`).

Dispara el build con `ENVIRONMENT=production` y `RUN_PERFORMANCE=true`, y
documenta en un párrafo qué etapa te pareció más relevante para un pipeline
real de tu propio proyecto, y por qué.

**Resultado esperado**: un build completo, exitoso, con evidencia (reportes,
artefactos, aprobación registrada) de cada uno de los diez puntos.
