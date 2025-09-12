pipeline {
    agent none
    environment {
        DOCKER_REGISTRY = 'your-dockerhub-or-ecr-repo' // Replace with your registry
        IMAGE_NAME = 'employee-api'
        IMAGE_TAG = "v${env.BUILD_NUMBER}"
        TERRAFORM_DIR = 'terraform'
    }

    stages {
        stage('Checkout Code') {
            agent { label 'master' }
            steps {
                echo "Cloning Employee API repository..."
                checkout([$class: 'GitSCM',
                    branches: [[name: '*/main']],
                    userRemoteConfigs: [[url: 'https://github.com/OT-MICROSERVICES/employee-api.git', credentialsId: 'git-credential']]
                ])
            }
        }

        stage('Build') {
            agent { docker { image 'golang:1.22-alpine'; args '-u root' } }
            environment {
                GOCACHE = "${env.WORKSPACE}/.cache/go-build"
            }
            steps {
                echo "Building Employee API..."
                sh '''
                    mkdir -p $GOCACHE
                    export GOCACHE=$GOCACHE
                    CGO_ENABLED=0 GOOS=linux go build -o employee-api .
                '''
            }
        }

        stage('Unit Tests') {
            agent { docker { image 'golang:1.22-alpine'; args '-u root' } }
            environment {
                GOCACHE = "${env.WORKSPACE}/.cache/go-build"
            }
            steps {
                echo "Running Unit Tests..."
                sh '''
                    export GOCACHE=$GOCACHE
                    go test ./...
                '''
            }
        }

        stage('Dockerize & Push') {
            agent { docker { image 'docker:24-dind'; args '--privileged' } }
            steps {
                echo "Building Docker image..."
                sh """
                    docker build -t ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG} .
                    docker push ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                """
            }
        }

        stage('Infra Provisioning') {
            agent { docker { image 'hashicorp/terraform:1.6.3' } }
            steps {
                dir("${TERRAFORM_DIR}") {
                    echo "Running Terraform plan & apply..."
                    sh '''
                        terraform init -input=false
                        terraform plan -out=tfplan -input=false
                        terraform apply -input=false tfplan
                    '''
                }
            }
        }

        stage('Deploy') {
            agent { docker { image 'python:3.12-alpine' } }
            steps {
                echo "Deploying Employee API to App Layer..."
                sh 'python deploy_app.py' // Replace with your actual deployment logic if needed
            }
        }

        stage('Post-Deployment Validation') {
            agent { docker { image 'curlimages/curl:8.3.0' } }
            steps {
                echo "Running smoke tests..."
                sh '''
                    STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://app-layer-endpoint/health)
                    if [ "$STATUS" != "200" ]; then
                        echo "Health check failed!"
                        exit 1
                    fi
                    echo "Health check passed!"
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
            echo "✅ Pipeline completed successfully!"
        }
        failure {
            echo "❌ Pipeline failed!"
        }
    }
}
