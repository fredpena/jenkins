# 11 — Webhooks

## Concepto

Un **webhook** es una notificación HTTP que un proveedor Git (GitHub, GitLab,
Bitbucket) envía automáticamente a una URL configurada cuando ocurre un
evento — típicamente un `push` o la apertura/actualización de un Pull
Request. Jenkins expone un endpoint (ej. `/github-webhook/` con el plugin
`github`) que recibe esa notificación y dispara el job correspondiente casi
instantáneamente, sin esperar a un ciclo de polling.

### Requisito clave: URL pública alcanzable

El proveedor Git necesita poder llegar a tu Jenkins por HTTP(S) desde
internet. Esto es sencillo si Jenkins corre en un servidor con IP pública o
detrás de un dominio con DNS — pero **no** funciona directamente si Jenkins
corre en tu laptop detrás de un NAT/firewall doméstico, como en este
laboratorio.

### Alternativa para laboratorio: túnel o Poll SCM

Para exponer temporalmente un Jenkins local a internet con fines de
aprendizaje (nunca en producción), herramientas como `ngrok` crean un túnel
público hacia tu `localhost:8080`. Es una solución de **demostración**, no
una arquitectura de producción — el túnel expone tu máquina a internet con
las implicaciones de seguridad que eso conlleva. La alternativa sin exponer
nada es **Poll SCM** (ver [docs/10-integracion-con-git.md](./10-integracion-con-git.md)):
Jenkins pregunta periódicamente en vez de esperar la notificación.

## Ejemplo práctico

Configuración típica de un webhook de GitHub apuntando a un Jenkins expuesto:

1. En GitHub: **Settings → Webhooks → Add webhook**, URL
   `https://tu-jenkins.dominio.com/github-webhook/`, content type
   `application/json`, evento `Just the push event` (o `Pull requests` para
   Multibranch).
2. En Jenkins: el job debe tener marcado "GitHub hook trigger for GITScm
   polling" (con el plugin `github` ya instalado — ver `plugins.txt`).

En este laboratorio, sin URL pública, el `README.md` documenta Poll SCM y el
disparo manual como las formas realistas de probar el flujo sin necesitar
infraestructura adicional.

## Cuándo usarlo

Webhooks en cualquier entorno con Jenkins alcanzable desde el proveedor Git
— es la opción más eficiente y de menor latencia. Poll SCM o disparo manual
cuando esa condición no se cumple (redes corporativas cerradas, laboratorios
locales).

## Errores comunes

- Configurar el webhook en GitHub pero olvidar marcar el trigger
  correspondiente en el job de Jenkins (o viceversa) — ninguno de los dos
  lados por sí solo dispara nada.
- Asumir que un webhook "no llegó" cuando en realidad el problema es un
  firewall bloqueando el puerto en el servidor de Jenkins.
- No validar el secreto del webhook (si el proveedor lo soporta), permitiendo
  que cualquiera dispare builds enviando un payload falso a la URL pública.

## Buenas prácticas

- Usa siempre el secreto/firma del webhook si el proveedor lo soporta, para
  verificar que el payload realmente viene de tu proveedor Git.
- Limita qué eventos disparan el webhook (no necesitas *todos* los eventos de
  GitHub, solo push/PR).
- Si expones Jenkins a internet, hazlo detrás de HTTPS y considera una IP
  allowlist con los rangos publicados por tu proveedor Git.

## Preguntas de comprobación

1. ¿Por qué un webhook no funciona "de fábrica" para un Jenkins corriendo en
   una laptop detrás de NAT doméstico?
2. ¿Qué alternativa de bajo riesgo existe para simular disparo automático sin
   exponer el laboratorio a internet?
3. ¿Qué dos configuraciones (una en el proveedor Git, otra en Jenkins) deben
   coincidir para que un webhook funcione?

## Ejercicio sugerido

Sin exponer tu laboratorio a internet, documenta en un párrafo los pasos
exactos que seguirías para conectar este repositorio a GitHub con un webhook
real, asumiendo que Jenkins corriera en un servidor con IP pública. Incluye
qué plugin necesitarías, qué URL configurarías, y qué evento seleccionarías.
