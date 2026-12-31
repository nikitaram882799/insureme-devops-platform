// InsureMe CI/CD pipeline
//
// DEPLOY_TARGET=local -> build the image and deploy to Docker Desktop Kubernetes (free)
// DEPLOY_TARGET=eks   -> build, push to ECR, and deploy to the EKS cluster (costs money)
//
// Tools the Jenkins agent needs on its PATH: docker, git, helm, kubectl
// (aws CLI too, for the eks target).

pipeline {
    agent any

    parameters {
        choice(name: 'DEPLOY_TARGET', choices: ['local', 'eks'],
               description: 'local = Docker Desktop Kubernetes (free), eks = AWS EKS (costs money)')
        booleanParam(name: 'RUN_SCAN', defaultValue: false,
                     description: 'Scan the image with Trivy and fail on CRITICAL vulnerabilities')
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        APP_NAME     = 'insureme'
        NAMESPACE    = 'insureme'
        AWS_REGION   = 'us-east-1'
        ECR_REGISTRY = '211125427820.dkr.ecr.us-east-1.amazonaws.com'
        ECR_REPO     = "${ECR_REGISTRY}/insureme-dev"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                script {
                    // The image tag is the short commit SHA, so every build is traceable
                    env.IMAGE_TAG = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                }
                echo "Building ${APP_NAME}:${env.IMAGE_TAG} for target: ${params.DEPLOY_TARGET}"
            }
        }

        stage('Test') {
            steps {
                sh 'cd application && mvn -B test'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'application/target/surefire-reports/*.xml'
                }
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build -t ${APP_NAME}:${IMAGE_TAG} application'
            }
        }

        stage('Scan image') {
            when { expression { params.RUN_SCAN } }
            steps {
                sh '''
                    docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
                      aquasec/trivy image --exit-code 1 --severity CRITICAL \
                      ${APP_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Push to ECR') {
            when { expression { params.DEPLOY_TARGET == 'eks' } }
            steps {
                // 'aws-insureme' is a Jenkins credential holding an AWS access key or SSO session
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-insureme']]) {
                    sh '''
                        aws ecr get-login-password --region ${AWS_REGION} \
                          | docker login --username AWS --password-stdin ${ECR_REGISTRY}
                        docker tag ${APP_NAME}:${IMAGE_TAG} ${ECR_REPO}:${IMAGE_TAG}
                        docker push ${ECR_REPO}:${IMAGE_TAG}
                    '''
                }
            }
        }

        stage('Deploy to local Kubernetes') {
            when { expression { params.DEPLOY_TARGET == 'local' } }
            environment {
                KUBE_CONTEXT = 'docker-desktop'
                IMAGE_REPO   = 'insureme'          // local image, already built by Docker
            }
            steps {
                sh '''
                    helm upgrade --install ${APP_NAME} application/helm/insureme \
                      --kube-context ${KUBE_CONTEXT} \
                      --namespace ${NAMESPACE} --create-namespace \
                      --set image.repository=${IMAGE_REPO} \
                      --set image.tag=${IMAGE_TAG} \
                      --set image.pullPolicy=IfNotPresent \
                      --atomic --wait --timeout 5m
                    kubectl --context ${KUBE_CONTEXT} -n ${NAMESPACE} \
                      rollout status deployment/${APP_NAME} --timeout=2m
                '''
            }
        }

        stage('Deploy to EKS') {
            when { expression { params.DEPLOY_TARGET == 'eks' } }
            environment {
                KUBE_CONTEXT = 'insureme-dev'
                IMAGE_REPO   = "${ECR_REPO}"
            }
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: 'aws-insureme']]) {
                    sh '''
                        helm upgrade --install ${APP_NAME} application/helm/insureme \
                          --kube-context ${KUBE_CONTEXT} \
                          --namespace ${NAMESPACE} --create-namespace \
                          --set image.repository=${IMAGE_REPO} \
                          --set image.tag=${IMAGE_TAG} \
                          --set image.pullPolicy=IfNotPresent \
                          --atomic --wait --timeout 5m
                        kubectl --context ${KUBE_CONTEXT} -n ${NAMESPACE} \
                          rollout status deployment/${APP_NAME} --timeout=2m
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Deployed ${APP_NAME}:${env.IMAGE_TAG} to ${params.DEPLOY_TARGET}"
        }
        failure {
            // --atomic already rolled the release back. Check the cause with:
            //   helm history insureme -n insureme   and   kubectl get events -n insureme
            echo 'Deploy failed. The Helm release was rolled back automatically.'
        }
    }
}
