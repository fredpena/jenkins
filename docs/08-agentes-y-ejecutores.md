# 08 — Agentes y ejecutores

## Concepto

Un **agente (agent)** es un proceso Jenkins que ejecuta el trabajo real de un
build: checkout, compilación, pruebas, empaquetado. Se conecta al controller
por SSH, por el protocolo JNLP/inbound, o se crea/destruye dinámicamente (por
ejemplo, un contenedor Docker efímero por build). Cada agente expone uno o
más **executors**: slots de ejecución concurrente.

El **built-in node** es el node especial que vive dentro del propio proceso
del controller. Técnicamente puede ejecutar builds (como hace `agent any` en
este laboratorio), pero hacerlo en producción mezcla dos responsabilidades muy
distintas: **coordinar** el sistema completo (controller) y **ejecutar**
cargas de trabajo potencialmente pesadas o inestables (agente).

### Por qué separar controller y agentes en producción

- **Estabilidad**: un build que agota memoria o CPU no debe poder tumbar el
  controller y afectar a todos los demás pipelines.
- **Seguridad**: si un agente ejecuta código no confiable (dependencias de
  terceros, Pull Requests externos), un compromiso ahí no debe dar acceso
  directo al controller ni a sus credenciales.
- **Escalabilidad**: agentes se pueden sumar horizontalmente (más máquinas,
  más contenedores) sin tocar el controller.
- **Heterogeneidad**: distintos proyectos pueden necesitar distintos sistemas
  operativos, versiones de Java, herramientas — los agentes lo permiten sin
  saturar al controller con todas las dependencias posibles.

## Ejemplo práctico

Este laboratorio usa `agent any` deliberadamente para simplificar la clase: un
solo contenedor hace de controller **y** de agente. El
`docker-compose.yml` incluye, comentado, un servicio `jenkins-agent`
(`jenkins/ssh-agent`) que muestra cómo se vería sumar un agente real
conectado por SSH, sin activarlo por defecto para no complicar el arranque
de la clase.

## Cuándo usarlo

- `agent any` (built-in node): aceptable para laboratorios, pruebas de
  concepto, o equipos muy pequeños con cargas de trabajo livianas.
- Agentes dedicados: **siempre** en cualquier controller compartido por más
  de una persona o expuesto fuera de tu máquina local.
- Agentes efímeros (Docker Cloud, Kubernetes plugin): cuando quieres builds
  totalmente aislados entre sí y limpieza automática sin mantenimiento
  manual de máquinas.

## Errores comunes

- Dejar `agent any` en un Jenkins de producción "porque funcionó en el
  laboratorio" y luego sorprenderse cuando un build pesado ralentiza toda la
  UI para todos los usuarios.
- No fijar `numExecutors` con cuidado: demasiados executors en una máquina
  pequeña generan builds lentos por saturación de recursos, no builds más
  rápidos.
- Compartir un mismo agente entre proyectos con dependencias incompatibles
  (dos versiones de Java, por ejemplo) sin aislarlos (contenedores, agentes
  dedicados).

## Buenas prácticas

- En producción: controller sin `numExecutors` mayor a lo estrictamente
  necesario para tareas administrativas; todo el trabajo real va a agentes.
- Usa etiquetas (`agent { label 'linux && docker' }`) para dirigir builds a
  agentes con las capacidades correctas.
- Prefiere agentes efímeros (que se destruyen tras cada build) para builds
  reproducibles sin arrastre de estado entre ejecuciones.

## Preguntas de comprobación

1. ¿Qué riesgo concreto se evita separando controller y agentes en
   producción?
2. ¿Por qué este laboratorio usa `agent any` a pesar de que la buena práctica
   diga lo contrario?
3. ¿Qué diferencia hay entre un agente persistente (SSH) y uno efímero
   (creado por build)?

## Ejercicio sugerido

Descomenta el servicio `jenkins-agent` de `docker-compose.yml`, genera un par
de llaves SSH, y conecta un agente real siguiendo **Manage Jenkins → Nodes →
New Node**. Modifica el `Jenkinsfile` para usar `agent { label 'agent-lab' }`
en una etapa específica y observa en la UI en qué node corrió esa etapa.
