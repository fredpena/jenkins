# Imagen propia del Jenkins controller: LTS + JDK 21 (coherente con la app de
# ejemplo), plugins fijados via plugins.txt y arranque 100% desatendido via
# Jenkins Configuration as Code (CasC) - sin setup wizard.
#
# Se usa el tag flotante "lts-jdk21" (siempre la ultima LTS) en lugar de un
# patch exacto (ej. "2.479.3-lts-jdk21") para no depender de un numero de
# version que puede dejar de publicarse. Para una clase reproducible byte a
# byte, fija un patch concreto revisando los tags vigentes en
# https://hub.docker.com/r/jenkins/jenkins/tags antes de la sesion.
FROM jenkins/jenkins:lts-jdk21

# Se documenta explicitamente: el controller corre como root para poder acceder
# de forma reproducible a /var/run/docker.sock montado desde el host (ver
# docker-compose.yml y docs/15-seguridad.md). El GID del grupo "docker" del
# host varia entre Linux/macOS/Windows (Docker Desktop), y forzar a "jenkins" a
# unirse a ese grupo requeriria conocer ese GID en tiempo de build. Correr como
# root evita ese problema de portabilidad a costa de seguridad -- aceptable
# SOLO en un laboratorio local, nunca en un controller expuesto o compartido.
USER root

# Docker CLI (no el daemon): el controller solo necesita el cliente para hablar
# con el daemon del host a traves del socket montado (patron "Docker outside of
# Docker" / DooD). No se instala Docker-in-Docker (dind): eso duplicaria un
# daemon completo dentro del contenedor, mas pesado e innecesario para un lab.
RUN apt-get update \
    && apt-get install -y --no-install-recommends docker.io \
    && rm -rf /var/lib/apt/lists/*

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Configuration as Code: el controller se configura leyendo este archivo al
# arrancar (usuario admin, seguridad, URL, seed job). Ver casc/jenkins.yaml.
ENV CASC_JENKINS_CONFIG=/var/jenkins_home/casc_configs/jenkins.yaml
COPY casc/jenkins.yaml /var/jenkins_home/casc_configs/jenkins.yaml

# Desactiva el asistente de instalacion inicial (setup wizard): en un lab
# reproducible el estado deseado ya esta descrito por CasC, no por clics
# manuales en la primera carga.
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"

EXPOSE 8080 50000
