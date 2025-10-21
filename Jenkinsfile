pipeline {
  agent any

  environment {
    AWS_DEFAULT_REGION = 'us-west-2'
    REPO_NAME = 'jenkins-ecs-terraform-demo'
  }

  stages {
    stage('Checkout') { steps { checkout scm } }

    stage('Build Docker Image') {
      steps { sh 'docker build -t $REPO_NAME:$BUILD_NUMBER .' }
    }

    stage('Unit Tests') {
      steps { sh 'npm test || true' }
    }

    stage('Login to ECR & Push') {
      steps {
        sh '''
          ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
          ECR_URL=$ACCOUNT_ID.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com
          aws ecr describe-repositories --repository-names $REPO_NAME >/dev/null 2>&1 ||             aws ecr create-repository --repository-name $REPO_NAME

          aws ecr get-login-password | docker login --username AWS --password-stdin $ECR_URL
          docker tag $REPO_NAME:$BUILD_NUMBER $ECR_URL/$REPO_NAME:$BUILD_NUMBER
          docker tag $REPO_NAME:$BUILD_NUMBER $ECR_URL/$REPO_NAME:latest
          docker push $ECR_URL/$REPO_NAME:$BUILD_NUMBER
          docker push $ECR_URL/$REPO_NAME:latest
        '''
      }
    }

    stage('Deploy to ECS (Fargate)') {
      steps {
        sh '''
          CLUSTER="jenkins-ecs-cluster"
          SERVICE="demo-service"
          aws ecs update-service --cluster $CLUSTER --service $SERVICE --force-new-deployment
        '''
      }
    }
  }
}
