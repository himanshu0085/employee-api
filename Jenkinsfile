pipeline {
  agent none   // 👈 No global agent, each stage runs in its own Docker container
  tools {
    go 'go1.22'   // 👈 Go plugin setup (will be available inside stages where agent = any)
  }
  environment {
    AWS_REGION = 'us-east-1'
    TF_DIR = 'terraform'
    DOCKER_IMAGE = 'himanshu085/employee-service'
  }

  stages {

    stage('Checkout') {
      agent { docker { image 'alpine/git:latest' } }   // Fresh Git container
      steps {
        echo "Cloning repository..."
        git branch: 'main', url: 'https://github.com/himanshu085/employee-api.git', credentialsId: 'git-credential'
      }
    }

    stage('Build') {
      agent { docker { image 'golang:1.22-alpine' } }   // Fresh Go container
      steps {
        echo "Running tests..."
        sh 'go version'
        sh 'go test ./...'
        echo "Building Go binary..."
        sh 'CGO_ENABLED=0 GOOS=linux go build -o employee-api .'
      }
    }

    stage('Dockerize & Push') {
      agent { docker { image 'docker:24.0.2'; args '--privileged -v /var/run/docker.sock:/var/run/docker.sock' } }
      environment {
        IMAGE_TAG = "${env.BUILD_ID}"
        IMAGE_FULL = "${DOCKER_IMAGE}:${IMAGE_TAG}"
      }
      steps {
        withCredentials([usernamePassword(credentialsId:'dockerhub-creds', usernameVariable:'DOCKER_USER', passwordVariable:'DOCKER_PASS')]) {
          echo "Logging into Docker Hub..."
          sh 'docker login -u "$DOCKER_USER" -p "$DOCKER_PASS"'
          echo "Building Docker image..."
          sh 'docker build -t ${IMAGE_FULL} .'
          echo "Pushing Docker image..."
          sh 'docker push ${IMAGE_FULL}'
        }
      }
    }

    stage('Terraform Apply') {
      agent { docker { image 'hashicorp/terraform:1.6.8' } }   // Fresh Terraform container
      environment { 
        TF_VAR_app_image = "${DOCKER_IMAGE}:${env.BUILD_ID}" 
      }
      steps {
        withCredentials([[$class:'AmazonWebServicesCredentialsBinding', credentialsId:'aws-creds']]) {
          dir("${TF_DIR}") {
            echo "Initializing Terraform..."
            sh 'terraform init -input=false'
            echo "Applying Terraform..."
            sh 'terraform apply -auto-approve -input=false'
          }
        }
      }
    }

    stage('Smoke Test') {
      agent { docker { image 'curlimages/curl:8.4.0' } }   // Fresh curl container
      steps {
        echo "Running smoke test..."
        sh '''
          ALB=$(cat ${TF_DIR}/tf_outputs.json | jq -r .alb_dns.value)
          sleep 10
          curl -fsS http://$ALB/health || (echo "Health check failed" && exit 1)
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
      echo "Pipeline completed successfully!"
    }
    failure {
      echo "Pipeline failed!"
    }
  }
}
