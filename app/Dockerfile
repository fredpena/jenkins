# Build multi-stage: compila con Maven (via wrapper) + JDK, corre con solo un
# JRE (imagen final liviana). El JAR ya fue probado por el Jenkinsfile antes de
# llegar aqui; este build NO vuelve a correr los tests (-DskipTests) porque esa
# responsabilidad ya la cumplio la etapa "Unit Test" del pipeline.
FROM eclipse-temurin:21-jdk-jammy AS build
WORKDIR /build

COPY mvnw .
COPY .mvn ./.mvn
COPY pom.xml .
COPY src ./src

RUN chmod +x mvnw \
    && ./mvnw -B -q clean package -DskipTests

FROM eclipse-temurin:21-jre-jammy
WORKDIR /app

# curl solo para el HEALTHCHECK del contenedor (usado por docker-compose y por
# la etapa "Integration Test" del Jenkinsfile).
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /build/target/tasks-api.jar app.jar

# BUILD_NUMBER se pasa en tiempo de ejecucion (docker run -e BUILD_NUMBER=...)
# para que GET /api/info permita verificar que corre la imagen del build correcto.
ENV BUILD_NUMBER=local

EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=10 \
    CMD curl -fs http://localhost:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
