pipeline {
    agent none
    environment {
        DOCKER_IMAGE = "himanshu085/ot-ms"
        AWS_REGION   = "us-east-1"
        TF_DIR       = "terraform"
    }

    stages {
        stage('Checkout Code') {
            agent any
            steps {
                echo "Cloning OT-MS repository..."
                git branch: 'main', 
                    url: 'https://github.com/himanshu085/employee-api.git', 
                    credentialsId: 'git-credential'
            }
        }

        stage('Build') {
            agent { docker { image 'golang:1.22-alpine' } }
            steps {
                echo "Building OT-MS service..."
                sh 'CGO_ENABLED=0 GOOS=linux go build -o ot-ms .'
            }
        }

        stage('Unit Tests') {
            agent { docker { image 'golang:1.22-alpine' } }
            steps {
                echo "Running unit tests..."
                sh 'go test ./...'
            }
        }

        stage('Dockerize & Push') {
            agent { docker { image 'docker:24.0.2'; args '--privileged -v /var/run/docker.sock:/var/run/docker.sock' } }
            environment {
                IMAGE_TAG  = "${env.BUILD_ID}"
                IMAGE_FULL = "${DOCKER_IMAGE}:${IMAGE_TAG}"
            }
            steps {
                withCredentials([usernamePassword(credentialsId:'docker-hub-credentials', usernameVariable:'DOCKER_USER', passwordVariable:'DOCKER_PASS')]) {
                    sh 'echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin'
                    sh 'docker build -t ${IMAGE_FULL} .'
                    sh 'docker push ${IMAGE_FULL}'
                }
            }
        }

        stage('Infra Provisioning') {
            agent { docker { image 'hashicorp/terraform:1.6.8' } }
            environment {
                TF_VAR_app_image = "${DOCKER_IMAGE}:${env.BUILD_ID}"
            }
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-creds']]) {
                    dir("${TF_DIR}") {
                        sh 'terraform init -input=false'
                        sh 'terraform apply -auto-approve -input=false'
                        sh 'terraform output -json > ../tf_outputs.json'
                    }
                }
            }
        }

        stage('Deploy') {
            agent { docker { image 'python:3.12-alpine' } }
            steps {
                echo "Deploying OT-MS to App Layer..."
                sh 'python deploy_app.py'
            }
        }

        stage('Post-Deployment Validation') {
            agent { docker { image 'curlimages/curl:8.4.0' } }
            steps {
                script {
                    def outputs = readJSON file: 'tf_outputs.json'
                    def app_url = outputs.app_alb_dns.value
                    sh """
                        sleep 20
                        curl -fsS http://${app_url}/health || (echo 'Health check failed' && exit 1)
                    """
                }
            }
        }
    }

    post {
        always { cleanWs() }
        success { echo "✅ Pipeline completed successfully!" }
        failure { echo "❌ Pipeline failed!" }
    }
}
