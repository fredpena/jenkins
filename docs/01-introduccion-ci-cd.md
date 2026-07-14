# 01 — Introducción a CI/CD

## Concepto

**Integración continua (Continuous Integration, CI)**: práctica de integrar
cambios de código a una rama compartida con frecuencia (varias veces al día),
donde cada integración dispara automáticamente una compilación y un conjunto
de pruebas. El objetivo es detectar errores de integración en minutos, no en
semanas.

**Entrega continua (Continuous Delivery, CD)**: extiende CI para que, además
de compilar y probar, el software quede **siempre en un estado desplegable**
— empaquetado, versionado y validado — aunque el despliegue a producción siga
siendo una decisión humana (un clic, una aprobación).

**Despliegue continuo (Continuous Deployment)**: va un paso más allá — todo
cambio que pasa el pipeline se despliega a producción **automáticamente**, sin
intervención humana.

### Diferencias clave

| | Compila y prueba | Empaqueta y deja listo para desplegar | Despliega a producción sin humano |
|---|:---:|:---:|:---:|
| Continuous Integration | ✅ | ❌ | ❌ |
| Continuous Delivery | ✅ | ✅ | ❌ (requiere aprobación) |
| Continuous Deployment | ✅ | ✅ | ✅ |

## Ejemplo práctico

En este laboratorio, el `Jenkinsfile` implementa **Continuous Delivery**: las
etapas `Checkout` → `Build` → `Unit Test` → `Package` → `Docker Build` →
`Integration Test` corren automáticamente en cada ejecución, pero la etapa
`Approval` exige una aprobación humana (`input`) antes de `Deploy` cuando
`ENVIRONMENT == 'production'`. Si quitaras ese `input` y el pipeline
desplegara sin preguntar, pasarías a Continuous Deployment.

## Cuándo usarlo

- **CI** es el mínimo indispensable en cualquier equipo con más de una persona
  tocando el mismo código: sin ella, los conflictos de integración se
  descubren tarde y cuestan más resolver.
- **Continuous Delivery** encaja cuando el negocio quiere control humano sobre
  *cuándo* sale algo a producción (ventanas de mantenimiento, aprobaciones de
  QA/negocio), pero no quiere fricción técnica para llegar a ese punto.
- **Continuous Deployment** encaja con equipos maduros, buena cobertura de
  pruebas automatizadas y mecanismos de rollback rápidos (feature flags,
  despliegues canario) — el riesgo de un despliegue malo se mitiga con
  detección y reversión rápidas, no con revisión manual previa.

## Errores comunes

- Confundir "tenemos un pipeline" con "tenemos CI real": si nadie corre el
  pipeline hasta el final de la semana, no hay integración *continua*.
- Saltarse las pruebas para "ir más rápido": elimina el valor principal de CI,
  que es detectar errores temprano.
- Tratar Continuous Delivery y Continuous Deployment como sinónimos —no lo son.

## Buenas prácticas

- Integra a la rama principal al menos una vez al día por desarrollador.
- Mantén el pipeline rápido (minutos, no horas) para que integrar sea
  indoloro.
- El pipeline debe ser la **única** fuente de verdad de si algo está listo
  para producción, no el juicio de una persona sin evidencia automatizada.

## Preguntas de comprobación

1. ¿Cuál es la diferencia concreta entre Continuous Delivery y Continuous
   Deployment en términos de *quién* decide desplegar a producción?
2. ¿Por qué "tener un Jenkinsfile" no es lo mismo que "hacer CI"?
3. ¿Qué riesgo mitigan las pruebas automatizadas que una aprobación manual no
   mitiga, y viceversa?

## Ejercicio sugerido

Dibuja (papel, pizarra o herramienta de diagramas) el flujo de un cambio de
código desde que un desarrollador hace `git push` hasta que llega a
producción en **tres** escenarios: sin CI/CD, con CI + Continuous Delivery, y
con Continuous Deployment. Señala en cada uno dónde interviene un humano.
