pipeline {
  agent none
  environment {
    AWS_REGION = 'us-east-1'
    TF_DIR = 'terraform'
    DOCKER_IMAGE = 'himanshu085/employee-service'
  }
  stages {
    stage('Checkout') {
      agent { docker { image 'alpine/git:2.40.0' } }
      steps { git branch: 'main', url: 'https://github.com/OT-MICROSERVICES/employee-api.git' }
    }
    stage('Build') {
      agent { docker { image 'golang:1.20-alpine' } }
      steps {
        sh 'go test ./...'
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
          sh '''
            docker login -u "$DOCKER_USER" -p "$DOCKER_PASS"
            docker build -t ${IMAGE_FULL} .
            docker push ${IMAGE_FULL}
          '''
        }
      }
    }
    stage('Terraform Apply') {
      agent { docker { image 'hashicorp/terraform:1.6.8' } }
      environment { TF_VAR_app_image = "${DOCKER_IMAGE}:${IMAGE_TAG}" }
      steps {
        withCredentials([[$class:'AmazonWebServicesCredentialsBinding', credentialsId:'aws-creds']]) {
          dir("${TF_DIR}") {
            sh 'terraform init -input=false'
            sh 'terraform apply -auto-approve -input=false'
          }
        }
      }
    }
    stage('Smoke Test') {
      agent { docker { image 'curlimages/curl:8.4.0' } }
      steps {
        sh '''
          ALB=$(cat ${TF_DIR}/tf_outputs.json | jq -r .alb_dns.value)
          sleep 10
          curl -fsS http://$ALB/health || (echo "Health check failed" && exit 1)
        '''
      }
    }
  }
}

