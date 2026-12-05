pipeline {
    agent { label 'windows' }
    triggers {
        // Comprueba main cada cinco minutos mientras Jenkins esta activo.
        pollSCM('H/5 * * * *')
    }
    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        timeout(time: 60, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }
    parameters {
        booleanParam(name: 'GENERAR_APK', defaultValue: false, description: 'Compilar APK debug despues de las pruebas')
        booleanParam(name: 'GENERAR_WINDOWS', defaultValue: false, description: 'Compilar bundle Windows debug despues de las pruebas')
    }
    environment {
        CI = 'true'
        MAVEN_OPTS = '-Xmx512m'
        FLUTTER_SUPPRESS_ANALYTICS = 'true'
    }
    stages {
        stage('Obtener codigo') {
            steps {
                checkout scm
                // Workspace de Jenkins: retirar solo informes regenerables anteriores.
                dir('tecnologia/resultados/verificacion') { deleteDir() }
                dir('tecnologia/empresa-agua/target/surefire-reports') { deleteDir() }
                dir('tecnologia/nivora-backend/target/surefire-reports') { deleteDir() }
                dir('tecnologia/empresa-agua/target/site/jacoco') { deleteDir() }
                dir('tecnologia/nivora-backend/target/site/jacoco') { deleteDir() }
                dir('tecnologia/nivora-frontend/coverage') { deleteDir() }
            }
        }
        stage('Comprobar herramientas') {
            steps {
                powershell encoding: 'UTF-8', script: '''
                    & './tecnologia/herramientas/VerificarProyecto.ps1' -SoloComprobar
                    exit $LASTEXITCODE
                '''
            }
        }
        stage('Verificar proyecto') {
            steps {
                powershell encoding: 'UTF-8', script: '''
                    & './tecnologia/herramientas/VerificarProyecto.ps1' -GenerarApk:($env:GENERAR_APK -eq 'true') -GenerarWindows:($env:GENERAR_WINDOWS -eq 'true')
                    exit $LASTEXITCODE
                '''
            }
        }
    }
    post {
        always {
            junit testResults: 'tecnologia/empresa-agua/target/surefire-reports/TEST-*.xml,tecnologia/nivora-backend/target/surefire-reports/TEST-*.xml', allowEmptyResults: true
            archiveArtifacts artifacts: 'tecnologia/resultados/verificacion/resumen.json,tecnologia/nivora-frontend/coverage/lcov.info,tecnologia/empresa-agua/target/site/jacoco/**,tecnologia/nivora-backend/target/site/jacoco/**', allowEmptyArchive: true
        }
    }
}
