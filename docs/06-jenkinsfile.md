# 06 — El Jenkinsfile

## Concepto

El `Jenkinsfile` es un archivo de texto, escrito en Groovy (con una sintaxis
declarativa o "scripted"), que describe **todo** el pipeline: qué agente lo
ejecuta, qué etapas tiene, qué hace cada una, y qué pasa al final. Vive **en
la raíz del repositorio** (o en la ruta indicada al configurar el job — ver
`JENKINSFILE_PATH` en `.env`), junto al código que construye. Esto es "pipeline
como código": el pipeline se versiona, se revisa en Pull Requests y cambia
junto con la aplicación.

## Ejemplo práctico

El `Jenkinsfile` de este laboratorio (raíz del repo) es un ejemplo completo:
declara `agent any`, un bloque `options` (timeouts, retención de builds),
`parameters` (elección de ambiente, flag de performance test),
`environment` (nombre de imagen, tags), y una lista de `stages` que va desde
`Checkout` hasta `Deploy`, cerrando con un bloque `post` que archiva
artefactos y limpia el workspace sin importar el resultado.

## Cuándo usarlo

Siempre. Cualquier trabajo de CI/CD que vaya a repetirse debería describirse
en un `Jenkinsfile`, nunca configurarse solo en la UI de un job (eso no se
audita ni se revisa en un Pull Request, y se pierde si se recrea el job).

## Errores comunes

- Escribir lógica de negocio compleja directamente en el `Jenkinsfile` en vez
  de moverla a scripts (`scripts/*.sh`) o Shared Libraries — el Jenkinsfile se
  vuelve ilegible.
- Olvidar que el `Jenkinsfile` corre en el **agente** (workspace del build),
  no en el controller — rutas relativas y herramientas disponibles dependen
  de ese agente, no de la máquina donde corre el navegador.
- No versionar cambios al `Jenkinsfile` en Pull Requests separados, mezclando
  cambios de infraestructura de CI con cambios de features de la aplicación.

## Buenas prácticas

- Mantén el `Jenkinsfile` en la raíz del repositorio que construye (o en una
  ruta clara y documentada, como `JENKINSFILE_PATH` en este laboratorio).
- Usa nombres de etapa (`stage`) claros y en el mismo idioma en todo el
  pipeline (ver [docs/07-pipeline-declarativo.md](./07-pipeline-declarativo.md)).
- Mueve lógica compleja (más de unas pocas líneas de shell) a scripts
  versionados aparte.
- Revisa cambios al `Jenkinsfile` con el mismo rigor que cambios de código de
  producción — un error aquí puede desplegar algo incorrecto o exponer un
  secreto.

## Preguntas de comprobación

1. ¿Por qué "pipeline como código" es preferible a configurar los pasos
   directamente en la UI de un job?
2. ¿En qué máquina/contenedor corre realmente el contenido de un `Jenkinsfile`
   cuando el pipeline se ejecuta?
3. ¿Qué señal indica que ya es momento de mover lógica del `Jenkinsfile` a un
   script separado?

## Ejercicio sugerido

Abre el `Jenkinsfile` de este repositorio y, sin ejecutarlo, identifica: (a)
cuántas `stage` tiene, (b) cuáles corren siempre y cuáles son condicionales
(`when`), y (c) qué pasa exactamente en el bloque `post`. Compara tu lectura
con el comportamiento real corriendo el pipeline una vez.
