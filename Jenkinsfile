pipeline {
    agent none

    environment {
        GIT_REPO       = "https://github.com/OT-MICROSERVICES/employee-api.git"
        GIT_CRED       = "git-credential"
        DOCKER_IMAGE   = "employee-api:latest"
        DOCKER_REGISTRY = "himanshu085"   // Your DockerHub username
        TERRAFORM_DIR  = "infra"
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
            agent any
            steps {
                echo "Building & pushing Docker image..."
                sh '''
                    docker build -t ${DOCKER_IMAGE} .
                    docker tag ${DOCKER_IMAGE} ${DOCKER_REGISTRY}/${DOCKER_IMAGE}
                    docker login -u ${DOCKER_REGISTRY} -p $DOCKER_HUB_PASSWORD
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
                    echo "Running Terraform..."
                    sh '''
                        terraform init
                        terraform plan -out=tfplan
                        terraform apply -auto-approve tfplan
                    '''
                }
            }
        }

        stage('Deploy') {
            agent any
            steps {
                echo "Deploying Employee API to App Layer..."
                sh 'echo "Deploying employee-api..."'
                // Replace with ansible/kubectl/ssh deploy logic
            }
        }

        stage('Post-Deployment Validation') {
            agent any
            steps {
                echo "Running Smoke Tests..."
                sh '''
                    curl -f http://your-app-url/api/employee/health || exit 1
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
