# 10 — Integración con Git

## Concepto

Un pipeline necesita saber **cuándo** correr y **qué código** usar. La etapa
`Checkout` de este laboratorio usa el step `checkout scm`, que le dice a
Jenkins: "usa exactamente la configuración de SCM (repositorio, rama,
credenciales) que el job ya tiene definida" — esa configuración vive en el
seed job creado por CasC (`jenkins/casc/jenkins.yaml`), apuntando a
`GIT_REPO_URL` / `GIT_BRANCH` de `.env`.

### Formas de disparar un build

- **Manual**: alguien hace clic en "Build Now" en la UI. Simple, pero no
  escala — nadie recuerda correr el pipeline en cada cambio.
- **Poll SCM**: Jenkins consulta el repositorio Git cada cierto intervalo
  (`H/5 * * * *`, por ejemplo) y dispara un build si detecta un commit nuevo.
  Funciona sin que el repositorio Git sepa que Jenkins existe, pero introduce
  latencia (hasta el próximo intervalo de polling) y consume recursos
  consultando aunque no haya cambios.
- **Webhook**: el proveedor Git (GitHub, GitLab, Bitbucket) **notifica** a
  Jenkins activamente en cuanto ocurre un push o se abre un Pull Request.
  Reacción casi instantánea, sin polling innecesario — pero requiere que
  Jenkins tenga una URL alcanzable desde el proveedor (ver
  [docs/11-webhooks.md](./11-webhooks.md)).
- **Multibranch Pipeline**: combina descubrimiento de ramas/PRs con webhooks
  (o escaneo periódico) para crear/eliminar jobs automáticamente por rama.

### Diferencia entre pipeline manual, disparado por webhook y multibranch

| | Cuándo corre | Requiere URL pública | Jobs por rama |
|---|---|:---:|:---:|
| Manual | Cuando alguien hace clic | No | No (un solo job) |
| Webhook | En cada push/PR, casi instantáneo | Sí | No (un solo job, una rama fija) |
| Multibranch | En cada push/PR de **cualquier** rama descubierta | Sí (o escaneo periódico) | Sí, automáticamente |

### Ejecución condicional por rama

```groovy
when {
    branch 'main'
}
```

Solo aplica dentro de un **Multibranch Pipeline** (o Pipeline con
`checkout scm` en ese contexto) — le dice a una etapa que solo corra si la
rama actual es `main`, útil por ejemplo para no desplegar desde ramas de
feature.

## Ejemplo práctico

En este laboratorio (Pipeline Job simple, no Multibranch), la rama a construir
ya está fija en `GIT_BRANCH` (`.env`), así que no se usa `when { branch }`. Si
migraras este repositorio a Multibranch Pipeline, podrías restringir la etapa
`Deploy` con `when { branch 'main' }` para que solo la rama principal pueda
desplegar.

## Cuándo usarlo

- Poll SCM: cuando no puedes exponer Jenkins a internet ni usar un túnel,
  pero necesitas *algo* de automatización.
- Webhook: siempre que sea posible — es más eficiente y rápido.
- Multibranch: cuando el equipo trabaja con Pull Requests hacia varias ramas
  y quiere validación automática de cada una.

## Errores comunes

- Configurar Poll SCM con un intervalo demasiado agresivo (cada minuto) en
  muchos jobs, generando carga innecesaria de consultas a Git.
- Asumir que un webhook "ya está configurado" sin verificarlo — ver
  [docs/17-troubleshooting.md](./17-troubleshooting.md) para diagnosticar
  webhooks que no llegan.
- Usar `checkout scm` fuera de un contexto donde el job ya tiene un SCM
  configurado (falla, porque no hay nada que "reusar").

## Buenas prácticas

- Prefiere webhooks sobre Poll SCM siempre que el controller sea alcanzable.
- En un laboratorio local sin URL pública, documenta explícitamente que usas
  Poll SCM o disparo manual, y por qué (no hay forma de recibir webhooks
  detrás de un NAT sin un túnel).
- En Multibranch, restringe qué ramas pueden llegar a la etapa `Deploy`.

## Preguntas de comprobación

1. ¿Qué ventaja tiene un webhook sobre Poll SCM, y qué requisito de
   infraestructura introduce a cambio?
2. ¿Por qué `when { branch 'main' }` no tiene efecto en un Pipeline Job simple
   como el de este laboratorio?
3. ¿Cuándo elegirías Multibranch Pipeline en vez de un Pipeline Job con Poll
   SCM?

## Ejercicio sugerido

Con el laboratorio corriendo localmente (sin URL pública), configura Poll SCM
en el job `jenkins-masterclass` con el schedule `H/5 * * * *`, haz un commit
vacío (`git commit --allow-empty -m "test poll scm"`) y observa cuánto tarda
Jenkins en detectarlo y disparar un build.
