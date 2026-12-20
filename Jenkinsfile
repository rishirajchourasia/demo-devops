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
        EC2_INSTANCE_ID = 'i-016b3a8d260c77dfd'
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
stage('Test SSM Connectivity') {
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

                echo "Testing Jenkins to EC2 communication through SSM..."

                COMMAND_ID=$(aws ssm send-command \
                    --instance-ids "${EC2_INSTANCE_ID}" \
                    --document-name "AWS-RunShellScript" \
                    --parameters 'commands=["echo Jenkins successfully connected to EC2 through AWS SSM","hostname","whoami"]' \
                    --query "Command.CommandId" \
                    --output text)

                echo "SSM Command ID: ${COMMAND_ID}"

                for i in $(seq 1 30); do
                    STATUS=$(aws ssm get-command-invocation \
                        --command-id "${COMMAND_ID}" \
                        --instance-id "${EC2_INSTANCE_ID}" \
                        --query "Status" \
                        --output text 2>/dev/null || true)

                    echo "SSM execution status: ${STATUS}"

                    case "${STATUS}" in
                        Success)
                            echo "SSM connectivity test successful!"

                            aws ssm get-command-invocation \
                                --command-id "${COMMAND_ID}" \
                                --instance-id "${EC2_INSTANCE_ID}" \
                                --query "StandardOutputContent" \
                                --output text

                            exit 0
                            ;;
                        Failed|TimedOut|Cancelled|Cancelling)
                            echo "SSM command failed."
                            aws ssm get-command-invocation \
                                --command-id "${COMMAND_ID}" \
                                --instance-id "${EC2_INSTANCE_ID}" \
                                --output json
                            exit 1
                            ;;
                    esac

                    sleep 5
                done

                echo "SSM command did not complete within the expected time."
                exit 1
            '''
        }
    }
}
        stage('Deploy to EC2') {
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

                        IMAGE="${ECR_REGISTRY}/${ECR_REPOSITORY}:${GIT_SHORT_SHA}"

                        echo "Deploying image: ${IMAGE}"

                        cat > deploy.sh <<'REMOTE_SCRIPT'
#!/bin/bash
set -Eeuo pipefail

IMAGE="__IMAGE_PLACEHOLDER__"
REGION="us-east-1"
REGISTRY="347688209913.dkr.ecr.us-east-1.amazonaws.com"

OLD_EXISTS=false
OLD_RENAMED=false
DEPLOYMENT_SUCCESS=false

rollback() {
    STATUS=$?

    if [ "${DEPLOYMENT_SUCCESS}" != "true" ]; then
        echo "Deployment failed. Starting rollback..."

        if [ "${OLD_RENAMED}" = "true" ]; then
            docker rm -f demo-devops >/dev/null 2>&1 || true

            docker rename demo-devops-previous demo-devops || true
            docker start demo-devops || true

            echo "Previous version restored."

        elif [ "${OLD_EXISTS}" = "true" ]; then
            docker start demo-devops || true
            echo "Previous container restarted."
        else
            docker rm -f demo-devops >/dev/null 2>&1 || true
        fi
    fi

    exit "${STATUS}"
}

trap rollback EXIT

echo "Authenticating with ECR..."

aws ecr get-login-password --region "${REGION}" |
    docker login --username AWS --password-stdin "${REGISTRY}"

echo "Pulling image: ${IMAGE}"
docker pull "${IMAGE}"

if docker inspect demo-devops >/dev/null 2>&1; then
    OLD_EXISTS=true

    echo "Stopping previous container..."
    docker stop demo-devops

    echo "Renaming previous container..."
    docker rename demo-devops demo-devops-previous

    OLD_RENAMED=true
fi

echo "Starting new container..."

docker run -d \
    --name demo-devops \
    -p 8080:8080 \
    --restart unless-stopped \
    "${IMAGE}"

echo "Waiting for application health..."

HEALTHY=false

for i in $(seq 1 30); do
    if curl -fsS http://localhost:8080/api/health; then
        HEALTHY=true
        break
    fi

    sleep 5
done

if [ "${HEALTHY}" != "true" ]; then
    echo "Health check failed."
    exit 1
fi

DEPLOYMENT_SUCCESS=true
trap - EXIT

if [ "${OLD_RENAMED}" = "true" ]; then
    docker rm -f demo-devops-previous || true
fi

echo "Deployment completed successfully."
REMOTE_SCRIPT

                        sed -i "s|__IMAGE_PLACEHOLDER__|${IMAGE}|" deploy.sh

                        DEPLOY_B64=$(base64 -w 0 deploy.sh)

                        printf '{"commands":["echo %s | base64 -d | bash"]}' \
                            "${DEPLOY_B64}" > ssm-parameters.json

                        COMMAND_ID=$(aws ssm send-command \
                            --instance-ids "${EC2_INSTANCE_ID}" \
                            --document-name "AWS-RunShellScript" \
                            --parameters file://ssm-parameters.json \
                            --query "Command.CommandId" \
                            --output text)

                        echo "Deployment command: ${COMMAND_ID}"

                        for i in $(seq 1 60); do
                            STATUS=$(aws ssm get-command-invocation \
                                --command-id "${COMMAND_ID}" \
                                --instance-id "${EC2_INSTANCE_ID}" \
                                --query "Status" \
                                --output text 2>/dev/null || true)

                            echo "Deployment status: ${STATUS}"

                            case "${STATUS}" in
                                Success)
                                    aws ssm get-command-invocation \
                                        --command-id "${COMMAND_ID}" \
                                        --instance-id "${EC2_INSTANCE_ID}" \
                                        --query "StandardOutputContent" \
                                        --output text
                                    exit 0
                                    ;;
                                Failed|TimedOut|Cancelled|Cancelling)
                                    aws ssm get-command-invocation \
                                        --command-id "${COMMAND_ID}" \
                                        --instance-id "${EC2_INSTANCE_ID}" \
                                        --output json
                                    exit 1
                                    ;;
                            esac

                            sleep 5
                        done

                        echo "Deployment timed out."
                        exit 1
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
