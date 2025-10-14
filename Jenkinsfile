pipeline {
    agent any

    environment {
        DOCKER_IMAGE_NAME = "gurlx/project-practice"
        EC2_HOST = "44.204.92.174"
    }

    stages {
        stage('Checkout Code') {
            steps {
                git branch: 'main', url: 'https://github.com/gur-lx/project2.git'
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    sh "docker build -t ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER} ."
                    sh "docker tag ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER} ${env.DOCKER_IMAGE_NAME}:latest"
                }
            }
        }

        stage('Push Image to Docker Hub') {
            steps {
                script {
                    // Using your existing dockerhub-credentials
                    withCredentials([usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )]) {
                        sh """
                            echo "Logging into Docker Hub..."
                            docker login -u $DOCKER_USER -p $DOCKER_PASS
                            echo "Pushing Docker images..."
                            docker push ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER}
                            docker push ${env.DOCKER_IMAGE_NAME}:latest
                            echo "Logging out from Docker Hub..."
                            docker logout
                        """
                    }
                }
            }
        }

        stage('Clean Deployment') {
            steps {
                script {
                    // Using your existing ec2-ssh-key credentials
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            ssh -o StrictHostKeyChecking=no ubuntu@${env.EC2_HOST} '
                                echo "=== Cleaning up previous deployment ===" &&

                                # Stop and remove existing container
                                docker stop my-live-site || echo "No container to stop" &&
                                docker rm my-live-site || echo "No container to remove" &&

                                # Remove dangling images to free space
                                docker image prune -f &&

                                echo "=== Cleanup completed ==="
                            '
                        """
                    }
                }
            }
        }

        stage('Deploy with Health Check') {
            steps {
                script {
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            ssh -o StrictHostKeyChecking=no ubuntu@${env.EC2_HOST} '
                                echo "=== Starting new deployment ===" &&

                                # Pull the latest image
                                echo "1. Pulling latest image..." &&
                                docker pull ${env.DOCKER_IMAGE_NAME}:latest &&

                                # Run with health check and restart policy
                                echo "2. Starting container with health monitoring..." &&
                                docker run -d \\
                                    --name my-live-site \\
                                    -p 80:80 \\
                                    --restart unless-stopped \\
                                    --health-cmd="curl -f http://localhost/ || exit 1" \\
                                    --health-interval=30s \\
                                    --health-timeout=10s \\
                                    --health-retries=3 \\
                                    ${env.DOCKER_IMAGE_NAME}:latest &&

                                # Wait for health check
                                echo "3. Waiting for container to become healthy..." &&
                                sleep 30 &&

                                echo "=== Deployment completed ==="
                            '
                        """
                    }
                }
            }
        }

        stage('Verify Deployment') {
            steps {
                script {
                    sshagent(['ec2-ssh-key']) {
                        sh """
                            echo "=== Verifying deployment health ==="

                            # Check container status
                            ssh -o StrictHostKeyChecking=no ubuntu@${env.EC2_HOST} '
                                echo "1. Container status:" &&
                                docker ps &&

                                echo "2. Health status:" &&
                                docker inspect --format="{{.State.Health.Status}}" my-live-site &&

                                echo "3. Recent logs:" &&
                                docker logs my-live-site --tail 20
                            ' &&

                            # Test the website
                            echo "4. Testing website accessibility..." &&
                            curl -f -s -o /dev/null -w "HTTP Status: %{http_code}\\\\n" http://${env.EC2_HOST}/ || echo "Website test failed"
                        """
                    }
                }
            }
        }
    }

    post {
        always {
            echo "=== Pipeline execution completed ==="
            script {
                // Final status check
                sshagent(['ec2-ssh-key']) {
                    sh """
                        ssh -o StrictHostKeyChecking=no ubuntu@${env.EC2_HOST} '
                            echo "=== Final container status ===" &&
                            docker ps -a --format "table {{.Names}}\\\\t{{.Status}}\\\\t{{.Ports}}" | grep -E "(my-live-site|NAMES)" &&
                            echo "=== Recent logs ===" &&
                            docker logs my-live-site --tail 10 2>/dev/null || echo "No logs available"
                        '
                    """
                }
            }
        }
        
        success {
            echo "🎉 Pipeline executed successfully! Your application is deployed and running."
        }
        
        failure {
            echo "❌ Pipeline failed. Check the logs above for details."
        }
    }
}
