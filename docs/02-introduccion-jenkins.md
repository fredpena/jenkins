# 02 — Introducción a Jenkins

## Concepto

Jenkins es un servidor de automatización **open source**, escrito en Java, que
orquesta la ejecución de pipelines de CI/CD: escucha cambios (Git, un
temporizador, un webhook), ejecuta pasos (compilar, probar, empaquetar,
desplegar) y reporta el resultado. No es "la nube" ni un servicio gestionado
por defecto — es software que tú instalas, configuras y operas (o corres
gestionado, como en este laboratorio, dentro de un contenedor Docker).

### Qué problema resuelve

Antes de herramientas como Jenkins, "integrar" significaba que alguien
manualmente descargaba el código de varios desarrolladores, lo compilaba en su
máquina, corría las pruebas a mano y cruzaba los dedos. Jenkins **automatiza y
estandariza** ese proceso: la misma secuencia de pasos corre igual sin importar
quién la dispare, sin depender de la máquina de un desarrollador en particular.

### Ventajas

- Extremadamente extensible: miles de plugins (Git, Docker, Slack, JIRA,
  reportes de todo tipo de herramientas).
- Pipeline como código (`Jenkinsfile`) versionado junto al proyecto.
- Independiente de la nube: corre on-premise, en tu laptop, o en cualquier
  proveedor.
- Comunidad y adopción masiva desde hace más de una década — mucha
  documentación y soluciones a problemas comunes.

### Limitaciones

- Requiere que **tú** operes el servidor (parches de seguridad, backups,
  actualizaciones de plugins) — a diferencia de un CI 100% gestionado.
- La UI clásica de administración se siente anticuada comparada con
  competidores modernos.
- Los plugins, al ser de terceros en su mayoría, varían en calidad y
  mantenimiento — cada plugin instalado es superficie de ataque adicional
  (ver [docs/15-seguridad.md](./15-seguridad.md)).

## Jenkins frente a otras herramientas

| | Jenkins | GitHub Actions | GitLab CI | Azure Pipelines |
|---|---|---|---|---|
| Modelo | Autoalojado (o gestionado por terceros) | Gestionado por GitHub | Integrado en GitLab | Gestionado por Microsoft |
| Configuración | `Jenkinsfile` (Groovy) | `.github/workflows/*.yml` | `.gitlab-ci.yml` | `azure-pipelines.yml` |
| Extensibilidad | Plugins (miles) | Marketplace de Actions | Integraciones nativas + Docker | Tasks del marketplace |
| Control de infraestructura | Total (tú decides todo) | Limitado (runners hosted o self-hosted) | Alto si usas runners propios | Alto si usas agentes propios |
| Curva de aprendizaje | Media-alta (Groovy, plugins, administración) | Baja (YAML simple) | Baja-media | Media |
| Mejor encaje | Equipos con necesidades muy particulares, on-premise, o que ya invirtieron en el ecosistema Jenkins | Proyectos ya alojados en GitHub, equipos pequeños/medianos | Proyectos ya alojados en GitLab | Equipos en el ecosistema Microsoft/Azure |

Ninguna es objetivamente "mejor" — la elección depende de dónde vive tu
código, cuánto control de infraestructura necesitas y cuánto tiempo puedes
invertir en operar la herramienta misma.

## Ejemplo práctico

En este laboratorio, Jenkins corre como un contenedor Docker (ver
[docs/04-instalacion-con-docker.md](./04-instalacion-con-docker.md)), configurado
100% por código (`jenkins/casc/jenkins.yaml`) y ejecuta el pipeline de
`Jenkinsfile` sobre la app de ejemplo `app/`.

## Cuándo usarlo

Jenkins tiene sentido cuando: necesitas alojar el CI/CD tú mismo (regulación,
aislamiento de red, costos a gran escala), tu organización ya tiene
conocimiento interno de Jenkins, o necesitas una integración muy particular
que un plugin ya resuelve. Si tu código vive en GitHub y tu equipo es pequeño,
evalúa también GitHub Actions antes de asumir el costo operativo de Jenkins.

## Errores comunes

- Instalar Jenkins "a mano" en un servidor y nunca versionar esa
  configuración — todo el conocimiento vive en la cabeza de una persona.
- Instalar decenas de plugins "por si acaso", aumentando la superficie de
  ataque y el tiempo de arranque sin necesidad real.
- Tratar el controller de Jenkins como un servidor de aplicaciones más: correr
  builds pesados directamente en él (ver [docs/08-agentes-y-ejecutores.md](./08-agentes-y-ejecutores.md)).

## Buenas prácticas

- Define el pipeline como código (`Jenkinsfile`) desde el día uno.
- Usa Configuration as Code para la configuración del propio Jenkins.
- Instala solo los plugins que realmente usas.
- Mantén Jenkins y sus plugins actualizados de forma deliberada (ver
  [docs/17-troubleshooting.md](./17-troubleshooting.md)).

## Preguntas de comprobación

1. ¿Qué problema concreto resuelve Jenkins que no resuelve simplemente "tener
   un script de build"?
2. Menciona dos ventajas y dos limitaciones de Jenkins frente a un CI
   gestionado como GitHub Actions.
3. ¿Por qué la extensibilidad de Jenkins (plugins) es a la vez su mayor
   fortaleza y un riesgo de seguridad?

## Ejercicio sugerido

Investiga qué plugins están instalados en `jenkins/plugins.txt` de este
repositorio y, para cada uno, escribe en una oración qué problema resuelve
dentro del pipeline (`Jenkinsfile`) de este laboratorio.
