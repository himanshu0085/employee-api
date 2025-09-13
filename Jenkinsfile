pipeline {
    agent any

    parameters {
        string(name: 'APP_URL', defaultValue: 'http://localhost:8080', description: 'Application health check URL')
    }

    environment {
        DOCKER_IMAGE = "himanshu085/employee-api:latest"
    }

    stages {
        stage('Checkout Code') {
            steps {
                git branch: 'main', url: 'https://github.com/himanshu085/employee-api.git'
            }
        }

        stage('Build & Test') {
            steps {
                script {
                    echo "🛠️ Running Go build & tests..."
                    sh """
                        go mod tidy
                        go build -o employee-api main.go
                        go test ./... -v
                    """
                }
            }
        }

        stage('Dockerize & Push') {
            steps {
                script {
                    echo "🐳 Building & pushing Docker image..."
                    sh """
                        docker build -t ${DOCKER_IMAGE} .
                        docker login -u himanshu085 -p ${DOCKER_HUB_PASS}
                        docker push ${DOCKER_IMAGE}
                    """
                }
            }
        }

        stage('Infra Provisioning') {
            steps {
                script {
                    echo "⚙️ Provisioning Infra with Terraform..."
                    sh """
                        cd infra
                        terraform init
                        terraform apply -auto-approve
                    """
                }
            }
        }

        stage('Deploy') {
            steps {
                script {
                    echo "🚀 Deploying Employee API..."
                    sh """
                        docker run -d -p 8080:8080 ${DOCKER_IMAGE}
                    """
                }
            }
        }

        stage('Post-Deployment Validation') {
            steps {
                script {
                    try {
                        echo "🔍 Running Smoke Test on ${params.APP_URL}/health ..."
                        sh "curl -f ${params.APP_URL}/health"
                        echo "✅ Deployment succeeded!"
                    } catch (err) {
                        echo "❌ Deployment failed!"
                        error("Smoke test failed, stopping pipeline.")
                    }
                }
            }
        }
    }

    post {
        success {
            echo "🎉 Pipeline completed successfully!"
        }
        failure {
            echo "🚨 Pipeline failed!"
        }
    }
}
