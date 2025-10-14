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
                    withCredentials([usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )]) {
                        sh """
                            docker login -u $DOCKER_USER -p $DOCKER_PASS
                            docker push ${env.DOCKER_IMAGE_NAME}:${env.BUILD_NUMBER}
                            docker push ${env.DOCKER_IMAGE_NAME}:latest
                            docker logout
                        """
                    }
                }
            }
        }

        stage('Deploy to EC2') {
            options {
                timeout(time: 5, unit: 'MINUTES')
            }
            steps {
                script {
                    sshagent(['ec2-ssh-key']) {
                        // Use a simpler SSH command without complex scripting
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 ubuntu@${env.EC2_HOST} "
                                docker pull ${env.DOCKER_IMAGE_NAME}:latest
                            "
                        """
                        
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 ubuntu@${env.EC2_HOST} "
                                docker stop my-live-site || true
                            "
                        """
                        
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 ubuntu@${env.EC2_HOST} "
                                docker rm my-live-site || true
                            "
                        """
                        
                        sh """
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 ubuntu@${env.EC2_HOST} "
                                docker run -d -p 80:80 --name my-live-site --restart unless-stopped ${env.DOCKER_IMAGE_NAME}:latest
                            "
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
                            ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 ubuntu@${env.EC2_HOST} "
                                docker ps | grep my-live-site
                            "
                        """
                        
                        // Test the website
                        sh "curl -s -o /dev/null -w '%{http_code}' http://${env.EC2_HOST}/ | grep 200"
                    }
                }
            }
        }
    }

    post {
        always {
            echo "=== Pipeline execution completed ==="
        }
    }
}
