// Assignment 3 – CI/CD pipeline for the Student Management System (PHP + MySQL)
// Triggered by a push to this repository (GitHub webhook). It brings the app up
// with Docker Compose, runs the Selenium test suite in a container, and emails
// the test results to the person who made the push (taken from the commit).

pipeline {
    agent any

    triggers {
        githubPush()
    }

    options {
        skipDefaultCheckout()
        timeout(time: 20, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }

    environment {
        DB_ROOT_PASSWORD = credentials('sms2-db-root-pass')
        DB_PASSWORD      = credentials('sms2-db-pass')
        COMPOSE_FILE     = 'docker-compose-part2.yml'
        APP_URL          = 'http://52.220.47.207:8086'
        TESTS_REPO       = 'https://github.com/MUHAMMAD-SAADUMAR/sms-selenium-tests.git'
        TEST_IMAGE       = 'sms-selenium-tests:latest'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    // Who pushed: the author of the newest commit (never hard-coded)
                    env.PUSHER_EMAIL = sh(script: "git log -1 --pretty=format:'%ae'", returnStdout: true).trim()
                    env.PUSHER_NAME  = sh(script: "git log -1 --pretty=format:'%an'", returnStdout: true).trim()
                    env.COMMIT_MSG   = sh(script: "git log -1 --pretty=format:'%h %s'", returnStdout: true).trim()
                }
                echo "Triggered by ${env.PUSHER_NAME} <${env.PUSHER_EMAIL}>: ${env.COMMIT_MSG}"
            }
        }

        stage('Lint PHP') {
            agent {
                docker {
                    image 'php:8.3-cli'
                    reuseNode true
                }
            }
            steps {
                sh 'find app -name "*.php" -print0 | xargs -0 -n1 php -l'
            }
        }

        stage('Build') {
            // Brings the containerized application up: MySQL + PHP/Apache on port 8086
            steps {
                sh 'docker compose -f $COMPOSE_FILE down || true'
                sh 'docker compose -f $COMPOSE_FILE up -d'
                sh '''
                    for i in $(seq 1 30); do
                        if curl -fs http://localhost:8086/health.php | grep -q '"status" *: *"ok"'; then
                            echo "App is UP at $APP_URL"
                            exit 0
                        fi
                        sleep 5
                    done
                    echo "App did not become healthy"
                    docker compose -f $COMPOSE_FILE logs --tail=50
                    exit 1
                '''
            }
        }

        stage('Test') {
            // Fetches the Selenium tests from GitHub and runs them in a container
            // (Python + headless Chromium) on the same Docker network as the app.
            steps {
                dir('selenium-tests') {
                    git url: env.TESTS_REPO, branch: 'main'
                    sh 'docker build -t $TEST_IMAGE .'
                    sh 'rm -rf reports && mkdir reports'
                    script {
                        def name = "sms-tests-${env.BUILD_NUMBER}"
                        def status = sh(returnStatus: true, script: """
                            docker rm -f ${name} >/dev/null 2>&1 || true
                            docker run --name ${name} --shm-size=512m --network sms2_default \
                                -e BASE_URL=http://web ${env.TEST_IMAGE}
                        """)
                        sh "docker cp ${name}:/tests/reports/. reports/ || true; docker rm -f ${name} >/dev/null 2>&1 || true"
                        if (status != 0) {
                            unstable("Some Selenium tests failed (pytest exit code ${status})")
                        }
                    }
                }
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'selenium-tests/reports/junit.xml'
                    archiveArtifacts allowEmptyArchive: true, artifacts: 'selenium-tests/reports/*'
                }
            }
        }
    }

    post {
        always {
            script {
                def esc = { String s -> s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;') }
                def summary = fileExists('selenium-tests/reports/summary.txt') ?
                        readFile('selenium-tests/reports/summary.txt') : 'The test stage did not produce results. See the console log.'
                def to = env.PUSHER_EMAIL
                if (!to) {
                    // Checkout failed before the pusher was read: try the commit again, never a fixed address
                    to = sh(script: "git log -1 --pretty=format:'%ae' 2>/dev/null || true", returnStdout: true).trim()
                }
                if (!to) {
                    echo 'Could not determine who pushed; no email sent.'
                    return
                }
                emailext(
                    to: to,
                    subject: "Test results: ${currentBuild.currentResult} – ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                    mimeType: 'text/html',
                    attachmentsPattern: 'selenium-tests/reports/report.html,selenium-tests/reports/junit.xml',
                    body: """<p>Hello ${esc(env.PUSHER_NAME ?: '')},</p>
                             <p>Your push (<code>${esc(env.COMMIT_MSG ?: '')}</code>) triggered build
                                <b>#${env.BUILD_NUMBER}</b> of <b>${env.JOB_NAME}</b>.</p>
                             <p>Build result: <b>${currentBuild.currentResult}</b><br>
                                Application: <a href="${env.APP_URL}">${env.APP_URL}</a></p>
                             <h3>Selenium test results (headless Chrome)</h3>
                             <pre style="font-family:Consolas,monospace;font-size:13px">${esc(summary)}</pre>
                             <p>The full HTML report and the JUnit XML are attached.<br>
                                Console log: <a href="${env.BUILD_URL}console">${env.BUILD_URL}console</a><br>
                                Test report: <a href="${env.BUILD_URL}testReport">${env.BUILD_URL}testReport</a></p>"""
                )
            }
        }
    }
}
