pipeline {
    agent none
    tools {
        go 'go1.22'
    }
    environment {
        AWS_REGION = 'us-east-1'
        TF_DIR = 'terraform'
        DOCKER_IMAGE = 'himanshu085/employee-service'
        GOCACHE = "${env.WORKSPACE}/.cache/go-build"
    }

    stages {

        stage('Checkout Code') {
            agent { docker { image 'alpine/git:latest' } }
            steps {
                echo "Cloning Employee API repository..."
                git branch: 'main', url: 'https://github.com/OT-MICROSERVICES/employee-api.git', credentialsId: 'git-credential'
            }
        }

        stage('Build') {
            agent { docker { image 'golang:1.22-alpine'; args '-u 1000:1000' } }
            steps {
                echo "Building Employee API..."
                sh 'mkdir -p ${GOCACHE}'
                sh 'export GOCACHE=${GOCACHE} && CGO_ENABLED=0 GOOS=linux go build -o employee-api .'
            }
        }

        stage('Unit Tests') {
            agent { docker { image 'golang:1.22-alpine'; args '-u 1000:1000' } }
            steps {
                echo "Running unit tests..."
                sh 'export GOCACHE=${GOCACHE} && go test ./...'
            }
        }

        stage('Dockerize & Push') {
            agent { docker { image 'docker:24.0.2'; args '--privileged -v /var/run/docker.sock:/var/run/docker.sock' } }
            environment {
                IMAGE_TAG = "${env.BUILD_ID}"
                IMAGE_FULL = "${DOCKER_IMAGE}:${IMAGE_TAG}"
            }
            steps {
                withCredentials([usernamePassword(credentialsId:'docker-hub-credentials', usernameVariable:'DOCKER_USER', passwordVariable:'DOCKER_PASS')]) {
                    echo "Logging into Docker Hub..."
                    sh 'echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin'
                    echo "Building Docker image..."
                    sh 'docker build -t ${IMAGE_FULL} .'
                    echo "Pushing Docker image..."
                    sh 'docker push ${IMAGE_FULL}'
                }
            }
        }

        stage('Terraform Apply') {
            agent { docker { image 'hashicorp/terraform:1.6.8' } }
            environment {
                TF_VAR_app_image = "${DOCKER_IMAGE}:${env.BUILD_ID}"
            }
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-creds']]) {
                    dir("${TF_DIR}") {
                        echo "Initializing Terraform..."
                        sh 'terraform init -input=false'
                        echo "Applying Terraform..."
                        sh 'terraform apply -auto-approve -input=false'
                        echo "Exporting Terraform outputs..."
                        sh 'terraform output -json > ../tf_outputs.json'
                    }
                }
            }
        }

        stage('Post-Deployment Validation') {
            agent { docker { image 'curlimages/curl:8.4.0' } }
            steps {
                script {
                    def outputs = readJSON file: 'tf_outputs.json'
                    def alb_dns = outputs.alb_dns.value
                    echo "Running smoke test on http://${alb_dns}/health"
                    sh """
                        sleep 20
                        curl -fsS http://${alb_dns}/health || (echo 'Health check failed' && exit 1)
                    """
                }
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
