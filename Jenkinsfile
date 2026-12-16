pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        AWS_REGION = 'us-east-1'
        ECR_REPOSITORY = 'demo-devops'
        DOCKER_TAG = "${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out source code from GitHub'
                checkout scm
            }
        }

        stage('Verify Source Code') {
            steps {
                sh '''
                    pwd
                    ls -la
                    ls -la pom.xml
                    ls -la Dockerfile
                '''
            }
        }

        stage('Build and Test') {
            steps {
                echo 'Building and testing Spring Boot application'
                sh '''
                    chmod +x mvnw
                    ./mvnw clean verify
                '''
            }
        }

        stage('Archive Artifact') {
            steps {
                archiveArtifacts artifacts: 'target/*.jar',
                                 fingerprint: true
            }
        }

        stage('Docker Build') {
            steps {
                echo 'Building Docker image'
                sh '''
                    docker build -t ${ECR_REPOSITORY}:${DOCKER_TAG} .
                '''
            }
        }

        stage('Docker Image Verification') {
            steps {
                sh 'docker image inspect ${ECR_REPOSITORY}:${DOCKER_TAG}'
            }
        }

        stage('Push to AWS ECR') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-ecr-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        set -e

                        export AWS_DEFAULT_REGION="${AWS_REGION}"

                        ACCOUNT_ID=$(aws sts get-caller-identity \
                            --query Account --output text)

                        ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

                        echo "Authenticating with Amazon ECR..."

                        aws ecr get-login-password \
                            --region "${AWS_REGION}" | \
                            docker login \
                            --username AWS \
                            --password-stdin "${ECR_REGISTRY}"

                        echo "Tagging Docker image..."

                        docker tag \
                            "${ECR_REPOSITORY}:${DOCKER_TAG}" \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${DOCKER_TAG}"

                        echo "Pushing image to ECR..."

                        docker push \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${DOCKER_TAG}"

                        docker logout "${ECR_REGISTRY}"

                        echo "Image successfully pushed to ECR."
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'CI/CD pipeline completed successfully!'
            echo 'Docker image successfully pushed to AWS ECR.'
        }

        failure {
            echo 'Pipeline failed. Check Console Output.'
        }

        always {
            echo 'Pipeline execution completed.'
        }
    }
}

