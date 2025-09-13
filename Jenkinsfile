pipeline {
    agent any   // Default agent so post actions like cleanWs work
    environment {
        GIT_REPO = "https://github.com/OT-MICROSERVICES/employee-api.git"
        GIT_CRED = "git-credential"
        DOCKER_IMAGE = "employee-api:latest"
        DOCKER_REGISTRY = "himanshu085/employee-service"
        TERRAFORM_DIR = "infra"
    }

    stages {

        stage('Checkout Code') {
            steps {
                echo "Cloning Employee API repository..."
                checkout([$class: 'GitSCM',
                    branches: [[name: '*/main']],
                    userRemoteConfigs: [[url: "${GIT_REPO}", credentialsId: "${GIT_CRED}"]]
                ])
            }
        }

        stage('Build') {
            agent {
                docker {
                    image 'golang:1.22-alpine'
                    args '-u 0:0'
                }
            }
            steps {
                echo "Building Employee API..."
                sh '''
                    go mod tidy
                    CGO_ENABLED=0 GOOS=linux go build -o employee-api .
                '''
            }
        }

        stage('Unit Tests') {
            agent {
                docker {
                    image 'golang:1.22-alpine'
                    args '-u 0:0'
                }
            }
            steps {
                echo "Running Unit Tests..."
                sh 'go test ./... -v'
            }
        }

        stage('Dockerize & Push') {
            agent {
                docker {
                    image 'docker:24.0.5'
                    args '--privileged -v /var/run/docker.sock:/var/run/docker.sock'
                }
            }
            steps {
                echo "Building & pushing Docker image..."
                sh '''
                    docker build -t ${DOCKER_IMAGE} .
                    docker tag ${DOCKER_IMAGE} ${DOCKER_REGISTRY}:${BUILD_NUMBER}
                    docker push ${DOCKER_REGISTRY}:${BUILD_NUMBER}
                '''
            }
        }

        stage('Infra Provisioning') {
            agent {
                docker {
                    image 'hashicorp/terraform:1.6.4'
                    args '-u 0:0'
                }
            }
            steps {
                dir("${TERRAFORM_DIR}") {
                    echo "Initializing Terraform..."
                    sh 'terraform init'
                    echo "Planning Terraform changes..."
                    sh 'terraform plan -out=tfplan'
                    echo "Applying Terraform..."
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }

        stage('Deploy') {
            steps {
                echo "Deploying Employee API to App Layer..."
                sh 'echo "Deploy logic goes here (ssh/ansible/k8s)"'
            }
        }

        stage('Post-Deployment Validation') {
            steps {
                echo "Running Smoke Tests..."
                sh '''
                    curl -f http://your-app-url/health || exit 1
                '''
            }
        }
    }

    post {
        always {
            echo "Cleaning up workspace..."
            cleanWs()
        }
        success {
            echo "✅ Pipeline Succeeded!"
        }
        failure {
            echo "❌ Pipeline Failed!"
        }
    }
}
