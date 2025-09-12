pipeline {
    agent none
    environment {
        GIT_REPO = "https://github.com/OT-MICROSERVICES/employee-api.git"
        GIT_CRED = "git-credential"
        DOCKER_IMAGE = "employee-api:latest"
        DOCKER_REGISTRY = "himanshu085/employee-service" // Replace with your registry
        TERRAFORM_DIR = "infra"
    }
    stages {

        stage('Checkout Code') {
            agent any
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
                    args '-u 0:0' // run as root to avoid permission issues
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
                    image 'docker:24.0.5' // docker CLI inside container
                    args '--privileged -v /var/run/docker.sock:/var/run/docker.sock'
                }
            }
            steps {
                echo "Building Docker image..."
                sh '''
                    docker build -t ${DOCKER_IMAGE} .
                    docker tag ${DOCKER_IMAGE} ${DOCKER_REGISTRY}/${DOCKER_IMAGE}
                    docker push ${DOCKER_REGISTRY}/${DOCKER_IMAGE}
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
            agent any
            steps {
                echo "Deploying Employee API to App Layer..."
                // Replace with actual deploy logic, e.g., ssh, ansible, or k8s
                sh 'echo "Deploying employee-api..."'
            }
        }

        stage('Post-Deployment Validation') {
            agent any
            steps {
                echo "Running Smoke Tests..."
                sh '''
                    # Example health check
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
