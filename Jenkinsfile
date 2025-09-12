pipeline {
  agent any

  environment {
    // docker image name (no tag) - we'll tag with build id
    DOCKER_IMAGE = 'himanshu085/employee-service'
    TF_DIR = 'terraform'
    // images used for ephemeral stages
    GIT_IMAGE = 'alpine/git:latest'
    GO_IMAGE  = 'golang:1.22-alpine'
    DOCKER_CLI_IMAGE = 'docker:24.0.2'      // requires docker.sock mount
    TF_IMAGE  = 'hashicorp/terraform:1.6.8'
    CURL_IMAGE = 'curlimages/curl:8.4.0'
  }

  stages {

    stage('Checkout') {
      steps {
        script {
          // run git inside short-lived container
          docker.image(GIT_IMAGE).inside {
            echo "Checking out repo..."
            checkout([
              $class: 'GitSCM',
              branches: [[name: '*/main']],
              userRemoteConfigs: [[
                url: 'https://github.com/himanshu085/employee-api.git',
                credentialsId: 'git-credential'
              ]]
            ])
          }
        }
      }
    }

    stage('Build') {
      steps {
        script {
          docker.image(GO_IMAGE).inside {
            echo "Go version:"
            sh 'go version || true'

            echo "Downloading modules..."
            sh 'go mod download'

            echo "Running unit tests..."
            sh 'go test ./...'

            echo "Building binary..."
            sh 'CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o employee-api .'
          }
        }
      }
    }

    stage('Dockerize & Push') {
      steps {
        script {
          // Use docker CLI image but mount host docker socket so build/push uses host daemon
          docker.image(DOCKER_CLI_IMAGE).inside('--privileged -v /var/run/docker.sock:/var/run/docker.sock') {
            withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'DOCKERHUB_USER', passwordVariable: 'DOCKERHUB_PASS')]) {
              env.IMAGE_TAG = "${env.BUILD_ID}"
              env.IMAGE_FULL = "${DOCKER_IMAGE}:${env.IMAGE_TAG}"

              echo "Docker login..."
              sh '''
                echo "$DOCKERHUB_PASS" | docker login -u "$DOCKERHUB_USER" --password-stdin
              '''

              echo "Build Docker image ${IMAGE_FULL}..."
              sh "docker build -t ${IMAGE_FULL} ."

              echo "Push Docker image..."
              sh "docker push ${IMAGE_FULL}"

              // Save IMAGE_FULL to a file for downstream stages
              sh "echo ${IMAGE_FULL} > image_full.txt"
            }
          }
        }
      }
    }

    stage('Infra Provisioning (Terraform plan & apply)') {
      steps {
        script {
          // Run terraform inside container and create a tf_outputs.json in workspace
          docker.image(TF_IMAGE).inside {
            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-creds']]) {
              // Read image tag previously created
              def IMAGE_FULL = readFile('image_full.txt').trim()
              echo "Using app image: ${IMAGE_FULL}"

              dir("${TF_DIR}") {
                sh 'terraform --version'
                // Ensure backend is configured and uses S3 + DynamoDB.
                sh "terraform init -input=false"

                // plan with app_image var and then apply
                sh "terraform plan -var='app_image=${IMAGE_FULL}' -out=tfplan -input=false"
                sh "terraform apply -input=false tfplan"

                // export outputs so other stages can use them
                sh 'terraform output -json > ../tf_outputs.json || true'
                sh 'cat ../tf_outputs.json || true'
                // also write alb DNS to txt if available
                sh "jq -r .alb_dns.value ../tf_outputs.json > ../alb_dns.txt || true"
              }
            }
          }
        }
      }
    }

    stage('Deploy') {
      steps {
        script {
          // Deployment approach: we run terraform apply with the same image variable again to ensure app user_data
          // picks up the image tag (user_data rendering in Terraform should use var.app_image).
          // This stage exists explicitly to separate infra provisioning from 'app deploy' action.
          // If you want zero-downtime updates, replace this with a remote docker pull+restart via SSH/SSM/Ansible.
          docker.image(TF_IMAGE).inside {
            withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-creds']]) {
              def IMAGE_FULL = readFile('image_full.txt').trim()
              echo "Deploying image ${IMAGE_FULL} via terraform apply (re-apply)."
              dir("${TF_DIR}") {
                // re-init (fast if already initialized)
                sh 'terraform init -input=false || true'
                sh "terraform apply -auto-approve -var='app_image=${IMAGE_FULL}' -input=false"
                // refresh outputs
                sh 'terraform output -json > ../tf_outputs.json || true'
                sh "jq -r .alb_dns.value ../tf_outputs.json > ../alb_dns.txt || true"
              }
            }
          }
        }
      }
    }

    stage('Post-Deployment Validation') {
      steps {
        script {
          // Read ALB DNS created by terraform
          def alb = sh(script: 'cat alb_dns.txt || true', returnStdout: true).trim()
          if (!alb) {
            echo "ALB DNS not found in alb_dns.txt — trying tf_outputs.json"
            alb = sh(script: "jq -r .alb_dns.value tf_outputs.json || true", returnStdout: true).trim()
          }

          if (!alb) {
            error("ALB DNS not found — cannot run smoke test.")
          }

          echo "ALB DNS: ${alb}"

          // run health check in a fresh curl container
          docker.image(CURL_IMAGE).inside {
            sh "sleep 10"
            sh "curl -fS http://${alb}/health || (echo 'Health check failed' && exit 1)"
            echo "Smoke test passed"
          }
        }
      }
    }

  } // stages

  post {
    always {
      script {
        echo "Post: cleaning workspace and printing useful debug files"
        sh 'ls -la || true'
        sh 'if [ -f image_full.txt ]; then echo "Image:"; cat image_full.txt; fi || true'
        sh 'if [ -f alb_dns.txt ]; then echo "ALB:"; cat alb_dns.txt; fi || true'
      }
      cleanWs()
    }

    success {
      echo "Pipeline succeeded — OT-MS deployed"
    }

    failure {
      echo "Pipeline failed — check console output for errors"
    }
  }
}
