pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        AWS_REGION = 'us-east-1'
        ECR_REPOSITORY = 'demo-devops'
        DOCKER_IMAGE = 'demo-devops'
    }

    stages {

        stage('Verify Source Code') {
            steps {
                echo 'Verifying checked-out source code'

                sh '''
                    pwd
                    git rev-parse HEAD
                    ls -la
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

        stage('Prepare Image Metadata') {
            steps {
                script {
                    env.GIT_SHORT_SHA = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_CREATED = sh(
                        script: 'date -u +%Y-%m-%dT%H:%M:%SZ',
                        returnStdout: true
                    ).trim()
                }

                echo "Git commit: ${env.GIT_SHORT_SHA}"
                echo "Jenkins build: ${env.BUILD_NUMBER}"
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build \
                        --label org.opencontainers.image.title=demo-devops \
                        --label org.opencontainers.image.source=https://github.com/rishirajchourasia/demo-devops \
                        --label org.opencontainers.image.revision=${GIT_COMMIT} \
                        --label org.opencontainers.image.created=${IMAGE_CREATED} \
                        -t ${DOCKER_IMAGE}:${BUILD_NUMBER} \
                        -t ${DOCKER_IMAGE}:${GIT_SHORT_SHA} .
                '''
            }
        }

        stage('Docker Image Verification') {
            steps {
                sh '''
                    docker image inspect \
                        ${DOCKER_IMAGE}:${BUILD_NUMBER}

                    docker image inspect \
                        ${DOCKER_IMAGE}:${GIT_SHORT_SHA}
                '''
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
                        set -eu

                        export AWS_DEFAULT_REGION="${AWS_REGION}"

                        ACCOUNT_ID=$(aws sts get-caller-identity \
                            --query Account --output text)

                        ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

                        DOCKER_CONFIG=$(mktemp -d)
                        export DOCKER_CONFIG

                        cleanup() {
                            docker logout "${ECR_REGISTRY}" >/dev/null 2>&1 || true
                            rm -rf "${DOCKER_CONFIG}"
                        }

                        trap cleanup EXIT

                        echo "Authenticating with Amazon ECR..."

                        aws ecr get-login-password \
                            --region "${AWS_REGION}" | \
                            docker login \
                            --username AWS \
                            --password-stdin "${ECR_REGISTRY}"

                        echo "Tagging images for ECR..."

                        docker tag \
                            "${DOCKER_IMAGE}:${BUILD_NUMBER}" \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}"

                        docker tag \
                            "${DOCKER_IMAGE}:${GIT_SHORT_SHA}" \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${GIT_SHORT_SHA}"

                        echo "Pushing Jenkins build tag..."

                        docker push \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}"

                        echo "Pushing Git commit tag..."

                        docker push \
                            "${ECR_REGISTRY}/${ECR_REPOSITORY}:${GIT_SHORT_SHA}"

                        echo "Both image tags successfully pushed to ECR."
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'CI pipeline completed successfully!'
            echo 'Docker images successfully published to AWS ECR.'
        }

        failure {
            echo 'Pipeline failed. Check Console Output.'
        }

        always {
            echo 'Pipeline execution completed.'
        }
    }
}
