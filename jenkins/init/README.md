# init/

Carpeta reservada para scripts Groovy de arranque (`*.groovy`), montados o
copiados en `/usr/share/jenkins/ref/init.groovy.d/` dentro del contenedor.
Jenkins los ejecuta una sola vez, en orden alfabético, en cada arranque del
controller — antes de que termine de inicializar.

Este laboratorio **no los usa**: toda la configuración inicial (usuario admin,
seguridad, URL, seed job) vive en [`../casc/jenkins.yaml`](../casc/jenkins.yaml)
vía Jenkins Configuration as Code, que es el mecanismo declarativo recomendado
hoy en día. Esta carpeta se deja preparada por si necesitas una acción
imperativa que CasC no cubre (por ejemplo, generar una clave criptográfica en
el primer arranque) — es la excepción, no la regla.
