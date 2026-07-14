# Imagen propia de Apache JMeter con version fijada (reproducibilidad), igual
# patron que el proyecto hermano ../../jmeter/Dockerfile: en lugar de una
# imagen de terceros con tag "latest" (impredecible), se construye sobre una
# base oficial de Java y se descarga una version exacta y verificada de
# JMeter. Usada por la etapa "Performance Test" del Jenkinsfile.
FROM eclipse-temurin:17-jre-jammy

ARG JMETER_VERSION=5.6.3
ENV JMETER_HOME=/opt/apache-jmeter-${JMETER_VERSION}
ENV JMETER_BIN=${JMETER_HOME}/bin
ENV PATH=${JMETER_BIN}:${PATH}

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://archive.apache.org/dist/jmeter/binaries/apache-jmeter-${JMETER_VERSION}.tgz" -o /tmp/jmeter.tgz \
    && tar -xzf /tmp/jmeter.tgz -C /opt \
    && rm /tmp/jmeter.tgz

# Ejecucion no-GUI (headless) en contenedores: formato csv en el .jtl para no
# inflar el archivo de resultados con campos que no se usan en el reporte.
RUN sed -i \
    -e 's/^jmeter.save.saveservice.output_format=.*/jmeter.save.saveservice.output_format=csv/' \
    ${JMETER_HOME}/bin/jmeter.properties

WORKDIR /scripts

ENTRYPOINT ["jmeter"]
CMD ["--help"]
