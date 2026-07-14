# 09 — Credenciales y secretos

## Concepto

Jenkins tiene un almacén de credenciales **cifrado en disco** (dentro de
`JENKINS_HOME`), gestionado por el plugin `credentials`. Nunca deberías poner
un secreto real (contraseña, token, llave privada) directamente en un
`Jenkinsfile` ni en variables de entorno planas del `docker-compose.yml` — el
patrón correcto es: crear la credencial en Jenkins (UI, CasC, o CLI) y
**referenciarla por su ID** desde el pipeline.

### Tipos de credenciales más comunes

- **Username and Password**: usuario + contraseña como par.
- **Secret Text**: un único valor secreto (un token de API, por ejemplo).
- **SSH Username with Private Key**: para autenticación Git/SSH sin
  contraseña.
- **API Token**: similar a Secret Text, usado típicamente para APIs REST de
  terceros (Docker Hub, servicios de notificación, etc.).
- **Secret File**: un archivo completo tratado como secreto (ej. un
  `kubeconfig`, un `.p12`).

### Cómo se usan desde el Jenkinsfile

```groovy
withCredentials([
    usernamePassword(
        credentialsId: 'registry-credentials',
        usernameVariable: 'REGISTRY_USER',
        passwordVariable: 'REGISTRY_PASSWORD'
    )
]) {
    sh 'echo "$REGISTRY_PASSWORD" | docker login -u "$REGISTRY_USER" --password-stdin'
}
```

Fuera del bloque `withCredentials`, las variables `REGISTRY_USER` y
`REGISTRY_PASSWORD` no existen. Jenkins además **enmascara automáticamente**
en los logs cualquier valor que coincida exactamente con el secreto, así se
imprima por accidente.

## Ejemplo práctico

La etapa `Example: registry login` del `Jenkinsfile` de este repo demuestra
exactamente este patrón con la credencial `registry-credentials`, definida en
`jenkins/casc/jenkins.yaml` a partir de las variables `REGISTRY_USER` /
`REGISTRY_PASSWORD` de `.env` (valores ficticios por defecto — no apuntan a
ningún registry real). El `sh` de esa etapa **nunca** imprime el password en
texto plano.

## Cuándo usarlo

Cualquier vez que un paso del pipeline necesite autenticarse contra algo
externo: un registry de contenedores, un repositorio Git privado, una API de
despliegue, un servicio de notificaciones. Si el pipeline necesita un secreto,
la respuesta siempre es "créalo como credencial de Jenkins", nunca "ponlo en
una variable de entorno del `Jenkinsfile`".

## Errores comunes

- Escribir `sh "docker login -u user -p ${PASSWORD}"` interpolando el secreto
  directamente en el comando — queda visible en el log del build igual, y
  además en `ps aux` en el agente mientras corre.
- Imprimir un secreto "solo para debuggear" y olvidar quitar esa línea antes
  de mergear.
- Guardar `.env` con secretos reales dentro del repositorio (por eso `.env`
  está en `.gitignore` en este laboratorio).
- Usar `--password-stdin` mal, pasando la contraseña por un argumento en vez
  de por stdin, exponiéndola en la lista de procesos del sistema.

## Buenas prácticas

- Un secreto, una credencial, un ID descriptivo (`registry-credentials`, no
  `cred1`).
- Aplica el principio de menor privilegio: la credencial de CI/CD para un
  registry debería poder hacer *push*, no necesariamente *borrar* imágenes.
- Rota credenciales periódicamente, especialmente tras la salida de alguien
  del equipo.
- Nunca uses `echo` para ver un secreto en pantalla, ni siquiera "para probar
  rápido".

## Preguntas de comprobación

1. ¿Por qué `withCredentials` es más seguro que simplemente definir el
   secreto como variable en el bloque `environment` del `Jenkinsfile`?
2. ¿Qué hace Jenkins automáticamente si un valor secreto aparece en el log de
   un build?
3. ¿Por qué `.env` nunca debe subirse al repositorio, aunque contenga
   "solo" credenciales de laboratorio?

## Ejercicio sugerido

Crea una nueva credencial tipo "Secret Text" en la UI de Jenkins (**Manage
Jenkins → Credentials**) llamada `demo-token` con cualquier valor. Agrega una
etapa de prueba al `Jenkinsfile` que la use con `withCredentials` e imprima
(de forma segura) un mensaje que confirme que la credencial se leyó, sin
mostrar su valor.
