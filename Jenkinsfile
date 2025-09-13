pipeline {
    agent any
    environment {
        GIT_REPO        = "https://github.com/himanshu085/employee-api.git"
        GIT_CRED        = "git-credential"
        DOCKER_IMAGE    = "employee-api:latest"
        DOCKER_REGISTRY = "himanshu085/employee-service"
        DOCKER_CRED     = "docker-hub-credentials"
        TERRAFORM_DIR   = "terraform"
        APP_HEALTHCHECK = "http://localhost:8080/health"   // fallback if no terraform output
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

        stage('Build & Unit Tests') {
            agent {
                docker {
                    image 'golang:1.22-alpine'
                    args '-u 0:0'
                }
            }
            steps {
                echo "Building & testing Employee API..."
                sh '''
                    go mod tidy
                    go test ./... -v
                    CGO_ENABLED=0 GOOS=linux go build -o employee-api .
                '''
            }
        }

        stage('Dockerize & Push') {
            steps {
                script {
                    echo "Building & pushing Docker image..."
                    withCredentials([usernamePassword(credentialsId: "${DOCKER_CRED}", usernameVariable: 'DOCKER_USER', passwordVariable: 'DOCKER_PASS')]) {
                        sh '''
                            echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                            docker build -t ${DOCKER_IMAGE} .
                            docker tag ${DOCKER_IMAGE} ${DOCKER_REGISTRY}:${BUILD_NUMBER}
                            docker push ${DOCKER_REGISTRY}:${BUILD_NUMBER}
                        '''
                    }
                }
            }
        }

        stage('Infra Provisioning') {
            steps {
                withCredentials([
                    string(credentialsId: 'aws-access-key-id', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'aws_secret_access_key', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    dir("${TERRAFORM_DIR}") {
                        echo "Running Terraform..."
                        sh """
                            export AWS_DEFAULT_REGION=us-east-1
                            terraform init
                            terraform plan -out=tfplan -var="app_image=${DOCKER_REGISTRY}:${BUILD_NUMBER}"
                            terraform apply -auto-approve tfplan
                            # Try fetching app_url output, else fallback
                            terraform output -raw app_url > ../app_url.txt || echo "${APP_HEALTHCHECK}" > ../app_url.txt
                        """
                    }
                }
            }
        }

        stage('Deploy') {
            steps {
                echo "Deploy Employee API..."
                sh 'echo "Add deploy logic here (ssh/ansible/k8s)"'
            }
        }

        stage('Post-Deployment Validation') {
            steps {
                script {
                    def healthUrl = readFile('app_url.txt').trim()
                    echo "Running smoke test on ${healthUrl} ..."
                    sh "curl -f ${healthUrl} || exit 1"
                }
            }
        }
    }

    post {
        always {
            echo "Cleaning workspace..."
            cleanWs()
        }
        success {
            echo "✅ Pipeline succeeded!"
        }
        failure {
            echo "❌ Pipeline failed!"
        }
    }
}
