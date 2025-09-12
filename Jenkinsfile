pipeline {
    agent any
    environment {
        DOCKER_IMAGE = "himanshu085/ot-ms"      // Replace with your registry
        AWS_REGION   = "us-east-1"
        TF_DIR       = "terraform"
        GOCACHE      = "${WORKSPACE}/.cache/go-build" // Go build cache inside workspace
    }

    stages {

        // --------------------------
        stage('Checkout Code') {
            agent { docker { image 'alpine/git:latest' } }
            steps {
                echo "Cloning OT-MS repository..."
                git branch: 'main', 
                    url: 'https://github.com/himanshu085/employee-api.git', 
                    credentialsId: 'git-credential'
            }
        }

        // --------------------------
        stage('Build') {
            agent { docker { image 'golang:1.22-alpine'; args '-u root:root' } }
            steps {
                echo "Building OT-MS service..."
                sh 'mkdir -p ${GOCACHE}'
                sh 'go build -o ot-ms .'
            }
        }

        // --------------------------
        stage('Unit Tests') {
            agent { docker { image 'golang:1.22-alpine'; args '-u root:root' } }
            steps {
                echo "Running Unit Tests..."
                sh 'go test ./...'
            }
        }

        // --------------------------
        stage('Dockerize & Push') {
            agent { docker { image 'docker:24.0.2'; args '--privileged -v /var/run/docker.sock:/var/run/docker.sock' } }
            environment {
                IMAGE_TAG  = "${env.BUILD_ID}"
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

        // --------------------------
        stage('Infra Provisioning') {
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
                        echo "Saving Terraform outputs..."
                        sh 'terraform output -json > ../tf_outputs.json'
                    }
                }
            }
        }

        // --------------------------
        stage('Deploy') {
            agent { docker { image 'python:3.12-alpine' } }
            steps {
                echo "Deploying OT-MS to App Layer..."
                sh 'python deploy_app.py'  // Your deployment logic (Ansible / ECS / K8s)
            }
        }

        // --------------------------
        stage('Post-Deployment Validation') {
            agent { docker { image 'curlimages/curl:8.4.0' } }
            steps {
                script {
                    def outputs = readJSON file: 'tf_outputs.json'
                    def app_url = outputs.app_alb_dns.value
                    echo "Running smoke test on http://${app_url}/health"
                    sh """
                        sleep 20
                        curl -fsS http://${app_url}/health || (echo 'Health check failed' && exit 1)
                    """
                }
            }
        }
    }

    post {
        always {
            node {
                echo "Cleaning up workspace..."
                cleanWs()
            }
        }
        success { echo "✅ Pipeline completed successfully!" }
        failure { echo "❌ Pipeline failed!" }
    }
}
