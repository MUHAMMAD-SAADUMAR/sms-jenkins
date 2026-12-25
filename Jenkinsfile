// Assignment 4 – rebuilds the web image on every push, pushes it to Docker Hub
// and rolls it out on the K3s cluster (Jenkins runs on the K3s master).
pipeline {
    agent any

    triggers { githubPush() }

    options {
        timeout(time: 15, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
        disableConcurrentBuilds()
    }

    environment {
        IMAGE      = 'msaadumar/sms-k3s-web'
        TAG        = "build-${env.BUILD_NUMBER}"
        KUBECONFIG = '/var/lib/jenkins/.kube/config'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'echo "Commit: $(git log -1 --pretty=format:"%h %s (%an)")"'
                sh 'echo "RESPONSE_DELAY = $(cat RESPONSE_DELAY) second(s)"'
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build -t $IMAGE:$TAG -t $IMAGE:latest .'
            }
        }

        stage('Push to Docker Hub') {
            steps {
                sh 'docker push $IMAGE:$TAG'
                sh 'docker push $IMAGE:latest'
            }
        }

        stage('Deploy to K3s') {
            steps {
                sh 'kubectl set image deployment/sms-web web=$IMAGE:$TAG'
                sh 'kubectl rollout status deployment/sms-web --timeout=300s'
                sh 'kubectl get pods -l app=sms-web -o wide'
            }
        }
    }

    post {
        success { echo "Deployed $IMAGE:$TAG to http://54.251.90.66:30080" }
        always  { sh 'docker image prune -f || true' }
    }
}
