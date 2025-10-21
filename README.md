# Jenkins + Terraform + AWS ECS (Fargate) CI/CD Pipeline

## 📘 Overview
This project demonstrates a **complete CI/CD pipeline** that automates the build, testing, containerization, and deployment of a Node.js application on **AWS ECS (Fargate)** using **Jenkins**, **Docker**, and **Terraform**.

It is designed to showcase practical DevOps skills across:
- Infrastructure-as-Code (Terraform)
- Continuous Integration (Jenkins)
- Continuous Deployment (ECS Fargate via ECR)
- AWS Cloud services (VPC, ALB, ECS, ECR, IAM, CloudWatch)

---

## 🏗️ Architecture

```
Developer → GitHub → Jenkins → Docker → AWS ECR → ECS (Fargate) → ALB → End User
```

**Components Used:**
- **Terraform** → Builds AWS infrastructure (VPC, subnets, ALB, ECS cluster, task, service, ECR).
- **Jenkins** → Automates build, test, push, and deploy stages.
- **Docker** → Packages the Node.js app into an immutable image.
- **AWS ECR** → Stores Docker images.
- **AWS ECS Fargate** → Runs containerized workloads.
- **AWS ALB** → Routes external traffic to ECS tasks.

---

## 🚀 Phase 1 — Local / Jenkins EC2 Setup

### 1️⃣ Install Required Tools
Run these commands on your **Jenkins EC2 instance** (Ubuntu):

```bash
sudo apt update -y
sudo apt install -y unzip git awscli docker.io terraform
sudo systemctl enable docker && sudo systemctl start docker
```

### 2️⃣ Install Jenkins
```bash
sudo apt install openjdk-17-jdk -y
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io.key | sudo tee   /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc]   https://pkg.jenkins.io/debian-stable binary/ | sudo tee   /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt update
sudo apt install jenkins -y
sudo systemctl enable jenkins && sudo systemctl start jenkins
```

Open Jenkins:  
`http://<EC2-Public-IP>:8080`

Install recommended plugins: **Git, Pipeline, Docker, AWS Credentials, CloudWatch**.

### 3️⃣ Configure AWS Access
Attach an IAM role to the EC2 with:
- `AmazonECSFullAccess`
- `AmazonEC2ContainerRegistryFullAccess`
- `CloudWatchLogsFullAccess`
- `AmazonS3FullAccess` *(optional for Terraform state)*

Verify:
```bash
aws sts get-caller-identity
```

---

## 🧱 Phase 2 — Terraform Infrastructure Setup

Folder: `terraform/`

### Key Files:
- **`provider.tf`** → AWS provider, region.
- **`vpc.tf`** → VPC, subnets, route tables, IGW.
- **`alb.tf`** → Application Load Balancer & Target Group.
- **`ecs.tf`** → ECS Cluster, Task Definition, Fargate Service.
- **`ecr.tf`** → ECR Repository.
- **`iam.tf`** → IAM roles/policies for ECS tasks.

### Commands:
```bash
cd terraform
terraform init
terraform validate
terraform plan
terraform apply -auto-approve
```

**Outputs:**
- ECS Cluster ARN
- ALB DNS Name
- ECR Repository URL

Example:
```
Outputs:
alb_dns = "jenkins-ecs-alb-1234567890.us-west-2.elb.amazonaws.com"
ecr_repo_url = "471112504410.dkr.ecr.us-west-2.amazonaws.com/jenkins-ecs-terraform-demo"
```

---

## ⚙️ Phase 3 — Application & Docker Setup

### Project Structure
```
jenkins-ecs-terraform-demo/
├── app/
│   └── src/
│       └── server.js
├── terraform/
├── Dockerfile
├── Jenkinsfile
├── package.json
└── README.md
```

### Dockerfile
```dockerfile
FROM node:18-slim
WORKDIR /workspace
COPY package*.json ./
RUN npm install --omit=dev
COPY app ./app
WORKDIR /workspace/app/src
EXPOSE 80
CMD ["node", "server.js"]
```

### Node.js App (`server.js`)
```js
const express = require('express');
const app = express();
const PORT = process.env.PORT || 80;

app.get('/', (_, res) => res.send('Hello from Jenkins + Terraform + ECS (Fargate)!'));
app.get('/health', (_, res) => res.status(200).json({ status: 'ok' }));

app.listen(PORT, '0.0.0.0', () => console.log(`App listening on port ${PORT}`));
```

### `package.json`
```json
{
  "name": "ecs-demo",
  "version": "1.0.0",
  "main": "app/src/server.js",
  "scripts": {
    "start": "node app/src/server.js"
  },
  "dependencies": {
    "express": "^4.18.2"
  }
}
```

---

## 🧪 Phase 4 — Jenkins CI/CD Pipeline

### Jenkinsfile
```groovy
pipeline {
  agent any

  environment {
    AWS_REGION = 'us-west-2'
    ECR_REPO = 'jenkins-ecs-terraform-demo'
    ACCOUNT_ID = '471112504410'
    IMAGE_TAG = "latest"
  }

  stages {
    stage('Checkout Code') {
      steps {
        git 'https://github.com/<your-username>/jenkins-ecs-terraform-demo.git'
      }
    }

    stage('Build Docker Image') {
      steps {
        sh 'docker build -t $ECR_REPO:$IMAGE_TAG .'
      }
    }

    stage('Push to ECR') {
      steps {
        sh '''
          aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
          docker tag $ECR_REPO:$IMAGE_TAG $ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO:$IMAGE_TAG
          docker push $ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO:$IMAGE_TAG
        '''
      }
    }

    stage('Deploy to ECS') {
      steps {
        sh '''
          aws ecs update-service --cluster jenkins-ecs-cluster             --service demo-service             --force-new-deployment --region $AWS_REGION
        '''
      }
    }
  }

  post {
    success {
      echo '✅ Deployment successful!'
    }
    failure {
      echo '❌ Deployment failed. Check Jenkins logs.'
    }
  }
}
```

---

## 🌐 Phase 5 — Verify Deployment

1. Go to **AWS ECS → demo-service → Tasks**
   - You should see **1 Running Task**.

2. Go to **EC2 → Target Groups → Targets**
   - Status = **healthy**

3. Visit ALB DNS:
   ```
   http://jenkins-ecs-alb-<id>.us-west-2.elb.amazonaws.com
   ```
   ✅ You’ll see:
   ```
   Hello from Jenkins + Terraform + ECS (Fargate)!
   ```

---

## 🧩 Common Issues & Fixes

| Issue | Cause | Solution |
|-------|--------|-----------|
| 503 Service Temporarily Unavailable | App not bound to 0.0.0.0 | Use `app.listen(PORT, '0.0.0.0')` |
| CannotPullContainerError | Wrong repo/tag in ECS | Update task definition with correct ECR repo |
| Missing start script | No `"start"` in `package.json` | Add `"start": "node app/src/server.js"` |
| npm ci fails | No package-lock.json | Use `npm install --omit=dev` |

---

## 📊 Skills Demonstrated

✅ Infrastructure as Code (Terraform)  
✅ Continuous Integration (Jenkins Pipelines)  
✅ Containerization (Docker)  
✅ AWS ECS + Fargate Orchestration  
✅ Automated ECR Push & ECS Deployment  
✅ Health Checks, Logging, and Troubleshooting  

---

## 🧠 Future Enhancements
- Add **Slack notifications** for build/deploy events  
- Integrate **SonarQube** for code quality scanning  
- Implement **CloudWatch Alarms + Auto Rollback**  
- Add **Blue/Green Deployment strategy**

---


## 🏁 Outcome
This project demonstrates an end-to-end **DevOps CI/CD pipeline** — provisioning infrastructure with Terraform, containerizing with Docker, automating builds and deployments via Jenkins, and running production-grade workloads in AWS ECS Fargate.
