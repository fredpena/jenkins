// Jenkinsfile - Pipeline declarativo del laboratorio (jenkins-masterclass).
//
// Construye, prueba, empaqueta y "despliega" (en el mismo host de laboratorio)
// la app de ejemplo `app/` (Tasks API, Spring Boot). Cada etapa esta pensada
// para explicarse en clase por separado -- ver docs/07-pipeline-declarativo.md
// para el detalle de cada bloque (agent, environment, parameters, options,
// stages, steps, post).
pipeline {

    // "agent any": el controller ejecuta el pipeline en su propio built-in
    // node (ver docs/08-agentes-y-ejecutores.md sobre por que esto NO es
    // recomendable en produccion).
    agent any

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        // Retiene solo los ultimos 10 builds (y sus artefactos): evita que
        // JENKINS_HOME crezca sin limite (ver docs/16-backup-y-recuperacion.md).
        buildDiscarder(logRotator(numToKeepStr: '10', artifactNumToKeepStr: '10'))
        disableConcurrentBuilds()
    }

    parameters {
        choice(
            name: 'ENVIRONMENT',
            choices: ['dev', 'qa', 'production'],
            description: 'Ambiente de destino de la etapa Deploy. "production" exige aprobacion manual.'
        )
        booleanParam(
            name: 'RUN_PERFORMANCE',
            defaultValue: false,
            description: 'Ejecutar la etapa Performance Test (JMeter). NO se recomienda marcarla en cada commit -- ver docs/12-pruebas-y-calidad.md'
        )
        string(name: 'PERF_THREADS', defaultValue: '10', description: 'Performance Test: usuarios concurrentes')
        string(name: 'PERF_RAMPUP', defaultValue: '10', description: 'Performance Test: segundos de ramp-up')
        string(name: 'PERF_LOOPS', defaultValue: '5', description: 'Performance Test: iteraciones por usuario')
    }

    environment {
        APP_DIR     = 'app'
        IMAGE_NAME  = 'tasks-api'
        // Dos tags para el mismo build: uno legible/incremental (BUILD_NUMBER)
        // y uno trazable a un commit exacto (GIT_COMMIT) -- ver docs/13-docker-en-pipelines.md.
        IMAGE_TAG_BUILD  = "${env.BUILD_NUMBER}"
        IMAGE_TAG_COMMIT = "${env.GIT_COMMIT ? env.GIT_COMMIT.take(7) : 'nogit'}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Validate') {
            steps {
                sh '''
                    echo ">> Herramientas disponibles en el agente:"
                    java -version
                    docker version --format 'Docker {{.Server.Version}}'
                    chmod +x ${APP_DIR}/mvnw
                    ${APP_DIR}/mvnw -f ${APP_DIR}/pom.xml -v
                '''
            }
        }

        stage('Build') {
            steps {
                sh '${APP_DIR}/mvnw -B -f ${APP_DIR}/pom.xml clean compile'
            }
        }

        stage('Unit Test') {
            steps {
                // No usamos -DskipTests aqui: esta es la etapa que existe
                // precisamente para correr las pruebas y fallar el pipeline
                // si alguna no pasa (comportamiento por defecto de "mvn test").
                sh '${APP_DIR}/mvnw -B -f ${APP_DIR}/pom.xml test'
            }
            post {
                // Los reportes se publican en post{always{}} y NO dentro del
                // bloque steps: si "mvn test" falla, Jenkins marca el build
                // como failed pero el step `post` se ejecuta igual, así que
                // los reportes (y el motivo del fallo) quedan visibles. Si el
                // junit step viviera en steps{} y la etapa fallara antes de
                // llegar a el, se perderia la evidencia de que fallo.
                always {
                    junit testResults: "${APP_DIR}/target/surefire-reports/*.xml", allowEmptyResults: true
                }
            }
        }

        stage('Static Analysis') {
            steps {
                // El plugin jacoco-maven-plugin (pom.xml) ya genero
                // target/jacoco.exec durante "mvn test". Aqui solo se publica
                // el reporte de cobertura en la UI de Jenkins.
                jacoco(
                    execPattern: "${APP_DIR}/target/jacoco.exec",
                    classPattern: "${APP_DIR}/target/classes",
                    sourcePattern: "${APP_DIR}/src/main/java"
                )
            }
        }

        stage('Package') {
            steps {
                // -DskipTests: las pruebas ya corrieron y publicaron su
                // reporte en la etapa anterior; empaquetar no debe repetirlas.
                sh '${APP_DIR}/mvnw -B -f ${APP_DIR}/pom.xml package -DskipTests'
            }
        }

        stage('Docker Build') {
            steps {
                sh """
                    docker build \
                        -t ${IMAGE_NAME}:${IMAGE_TAG_BUILD} \
                        -t ${IMAGE_NAME}:${IMAGE_TAG_COMMIT} \
                        ${APP_DIR}
                """
            }
        }

        stage('Integration Test') {
            steps {
                // Se levanta el contenedor recien construido y se valida su
                // propio HEALTHCHECK y el endpoint funcional -- vía "docker
                // exec" (no se publica ningun puerto al host), evitando
                // colisiones de puertos entre builds concurrentes.
                sh """
                    docker run -d --rm --name ${IMAGE_NAME}-it-${BUILD_NUMBER} \
                        -e BUILD_NUMBER=${IMAGE_TAG_BUILD} \
                        ${IMAGE_NAME}:${IMAGE_TAG_BUILD}

                    timeout 60 sh -c '
                        until [ "\$(docker inspect -f "{{.State.Health.Status}}" ${IMAGE_NAME}-it-${BUILD_NUMBER})" = "healthy" ]; do
                            sleep 2
                        done
                    '

                    docker exec ${IMAGE_NAME}-it-${BUILD_NUMBER} curl -fs http://localhost:8080/api/info
                """
            }
            post {
                always {
                    // Limpieza del contenedor de prueba pase o falle la
                    // verificacion -- nunca debe quedar huerfano en el host.
                    sh "docker stop ${IMAGE_NAME}-it-${BUILD_NUMBER} || true"
                }
            }
        }

        stage('Performance Test') {
            // Una prueba de rendimiento no deberia correr en cada commit (ver
            // docs/12-pruebas-y-calidad.md): aqui es opt-in via el parametro
            // RUN_PERFORMANCE, pensado para ejecutarse manualmente o desde un
            // job programado antes de un release.
            when {
                expression { return params.RUN_PERFORMANCE }
            }
            steps {
                sh """
                    docker network create ${IMAGE_NAME}-net-${BUILD_NUMBER} || true

                    docker run -d --rm --name ${IMAGE_NAME}-perf-${BUILD_NUMBER} \
                        --network ${IMAGE_NAME}-net-${BUILD_NUMBER} \
                        -e BUILD_NUMBER=${IMAGE_TAG_BUILD} \
                        ${IMAGE_NAME}:${IMAGE_TAG_BUILD}

                    timeout 60 sh -c '
                        until [ "\$(docker inspect -f "{{.State.Health.Status}}" ${IMAGE_NAME}-perf-${BUILD_NUMBER})" = "healthy" ]; do
                            sleep 2
                        done
                    '

                    docker build -t jmeter-runner:${BUILD_NUMBER} jmeter

                    mkdir -p reports/performance
                    docker run --rm \
                        --network ${IMAGE_NAME}-net-${BUILD_NUMBER} \
                        -v "\$WORKSPACE/jmeter/tests:/scripts/tests:ro" \
                        -v "\$WORKSPACE/reports/performance:/reports" \
                        jmeter-runner:${BUILD_NUMBER} \
                        -n -t /scripts/tests/load-test.jmx \
                        -l /reports/results.jtl \
                        -e -o /reports/html \
                        -Jhost=${IMAGE_NAME}-perf-${BUILD_NUMBER} \
                        -Jport=8080 -Jprotocol=http \
                        -Jthreads=${params.PERF_THREADS} \
                        -Jrampup=${params.PERF_RAMPUP} \
                        -Jloops=${params.PERF_LOOPS}
                """
                script {
                    // Criterio de aceptacion basico: la etapa falla si el
                    // error rate reportado por JMeter supera el 5%. Sin esto,
                    // "Performance Test" solo generaria un reporte bonito sin
                    // hacer cumplir nada.
                    def stats = readJSON file: 'reports/performance/html/statistics.json'
                    def errorPct = stats['Total']['errorPct'] as Double
                    echo ">> Error rate observado: ${errorPct}%"
                    if (errorPct > 5.0) {
                        error("Performance Test fallo: error rate ${errorPct}% supera el umbral aceptado (5%).")
                    }
                }
            }
            post {
                always {
                    sh """
                        docker stop ${IMAGE_NAME}-perf-${BUILD_NUMBER} || true
                        docker network rm ${IMAGE_NAME}-net-${BUILD_NUMBER} || true
                    """
                    archiveArtifacts artifacts: 'reports/performance/**', allowEmptyArchive: true
                }
            }
        }

        stage('Approval') {
            // Aprobacion manual SOLO para production: dev/qa se despliegan
            // sin intervencion humana (ver docs/09-credenciales-y-secretos.md
            // y docs/18-ejercicios.md para variantes de este gate).
            when {
                expression { params.ENVIRONMENT == 'production' }
            }
            steps {
                input message: "Desplegar ${IMAGE_NAME}:${IMAGE_TAG_BUILD} a PRODUCTION?", ok: 'Desplegar'
            }
        }

        stage('Deploy') {
            steps {
                // "Deploy" en este laboratorio corre el contenedor en el
                // mismo host, publicando un puerto distinto por ambiente. En
                // un caso real este stage llamaria a kubectl/helm/terraform u
                // otra herramienta de orquestacion -- ver docs/14-reportes-y-artefactos.md
                // y la seccion "Casos reales de uso" del README.
                script {
                    def hostPort = [dev: 8081, qa: 8082, production: 8083][params.ENVIRONMENT]
                    sh """
                        docker rm -f ${IMAGE_NAME}-${params.ENVIRONMENT} || true
                        docker run -d --name ${IMAGE_NAME}-${params.ENVIRONMENT} \
                            -p ${hostPort}:8080 \
                            -e BUILD_NUMBER=${IMAGE_TAG_BUILD} \
                            --restart unless-stopped \
                            ${IMAGE_NAME}:${IMAGE_TAG_BUILD}
                    """
                    echo ">> Desplegado en ${params.ENVIRONMENT}: http://localhost:${hostPort}/api/info"
                }
            }
        }

        stage('Example: registry login (no publica nada)') {
            // Demostracion de manejo seguro de credenciales con
            // withCredentials(): el password nunca se imprime en el log
            // (Jenkins lo enmascara automaticamente si aparece). El login
            // apunta a un registry de ejemplo y no se hace push -- ver
            // docs/09-credenciales-y-secretos.md y docs/11-webhooks.md para
            // como conectar un registry real (Docker Hub, GHCR, ECR, ACR,
            // Artifact Registry).
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'registry-credentials',
                        usernameVariable: 'REGISTRY_USER',
                        passwordVariable: 'REGISTRY_PASSWORD'
                    )
                ]) {
                    sh 'echo "Login de ejemplo con usuario: $REGISTRY_USER (password enmascarado por Jenkins)"'
                }
            }
        }
    }

    post {
        always {
            // Artefacto principal del build: el .jar empaquetado. El reporte
            // JUnit ya se publico en el post{} de "Unit Test"; aqui solo se
            // archivan artefactos y se limpia el workspace.
            archiveArtifacts artifacts: "${APP_DIR}/target/*.jar", fingerprint: true, allowEmptyArchive: true
            cleanWs()
        }
        success {
            echo ">> Pipeline completo. Imagen: ${IMAGE_NAME}:${IMAGE_TAG_BUILD} (${IMAGE_TAG_COMMIT})"
        }
        failure {
            echo ">> El pipeline fallo. Revisa los reportes JUnit y los logs de la etapa marcada en rojo."
        }
    }
}
