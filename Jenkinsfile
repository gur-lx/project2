pipeline {
    agent any

    environment {
        DOCKER_IMAGE_NAME = "gurlx/project-practice"
        EC2_HOST = "44.204.92.174"
    }

    stages {
        stage('Checkout Code') {
            steps {
                echo '📦 Checking out source code from GitHub...'
                git branch: 'main', url: 'https://github.com/gur-lx/project2.git'
            }
        }

        stage('Build Docker Image') {
            steps {
                echo '🏗️ Building Docker image...'
                script {
                    sh "docker build -t ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER} ."
                    sh "docker tag ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER} ${env.DOCKER_IMAGE_NAME}:latest"
                }
            }
        }

        stage('Push to Docker Hub') {
            steps {
                echo '📤 Pushing image to Docker Hub...'
                script {
                    withCredentials([usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )]) {
                        sh """
                            echo "Logging into Docker Hub..."
                            docker login -u $DOCKER_USER -p $DOCKER_PASS
                            echo "Pushing image ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER}"
                            docker push ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER}
                            echo "Pushing image ${env.DOCKER_IMAGE_NAME}:latest"
                            docker push ${env.DOCKER_IMAGE_NAME}:latest
                            echo "Logging out from Docker Hub..."
                            docker logout
                        """
                    }
                }
            }
        }

        stage('Test SSH Connection') {
            steps {
                echo '🔗 Testing SSH connection to EC2...'
                script {
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 ubuntu@${env.EC2_HOST} "echo '✅ SSH connection successful'"
                        """
                    }
                }
            }
        }

        stage('Deploy to EC2') {
            options {
                timeout(time: 3, unit: 'MINUTES')
            }
            steps {
                echo '🚀 Deploying to EC2 server...'
                script {
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 ubuntu@${env.EC2_HOST} "
                                echo '1. Pulling latest Docker image...'
                                docker pull ${env.DOCKER_IMAGE_NAME}:latest
                                
                                echo '2. Stopping existing container...'
                                docker stop my-live-site || echo 'No running container to stop'
                                
                                echo '3. Removing existing container...'
                                docker rm my-live-site || echo 'No container to remove'
                                
                                echo '4. Starting new container...'
                                docker run -d -p 80:80 --name my-live-site --restart unless-stopped ${env.DOCKER_IMAGE_NAME}:latest
                                
                                echo '5. Deployment completed successfully!'
                            "
                        """
                    }
                }
            }
        }

        stage('Verify Deployment') {
            steps {
                echo '✅ Verifying deployment...'
                script {
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            echo 'Checking container status...'
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 ubuntu@${env.EC2_HOST} "
                                docker ps --filter name=my-live-site --format 'table {{.Names}}\\t{{.Status}}\\t{{.Ports}}'
                            "
                            
                            echo 'Testing website...'
                            STATUS_CODE=\$(curl -s -o /dev/null -w '%{http_code}' http://${env.EC2_HOST}/ || echo '000')
                            echo "HTTP Status Code: \$STATUS_CODE"
                            
                            if [ \"\$STATUS_CODE\" = \"200\" ]; then
                                echo '✅ Website is responding correctly!'
                            else
                                echo '❌ Website test failed!'
                                exit 1
                            fi
                        """
                    }
                }
            }
        }
    }

    post {
        always {
            echo '🏁 Pipeline execution completed'
            script {
                // Clean up Docker credentials
                sh 'docker logout || true'
            }
        }
        success {
            echo '🎉 Pipeline executed successfully!'
            echo "🌐 Your application is live at: http://${env.EC2_HOST}"
        }
        failure {
            echo '❌ Pipeline failed! Check the logs above for details.'
        }
    }
}
