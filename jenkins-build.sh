#!/bin/bash
# Paste this into Jenkins Freestyle job > Build Steps > Execute shell
# (or run it as: bash jenkins-build.sh)
# Requires credential binding variables: DOCKERHUB_USER, DOCKERHUB_PASS
set -e
echo "== Validate =="
test -f index.html && test -f Dockerfile
echo "== Build image =="
docker build -t $DOCKERHUB_USER/cloudcart-ecommerce:latest .
echo "== Test container =="
docker rm -f cc-test 2>/dev/null || true
docker run -d --name cc-test -p 8082:80 $DOCKERHUB_USER/cloudcart-ecommerce:latest
sleep 3
curl -f http://localhost:8082 > /dev/null && echo "Test passed"
docker rm -f cc-test
echo "== Push to Docker Hub =="
echo "$DOCKERHUB_PASS" | docker login -u "$DOCKERHUB_USER" --password-stdin
docker push $DOCKERHUB_USER/cloudcart-ecommerce:latest
docker logout
echo "== Deploy on EC2 =="
docker rm -f cloudcart 2>/dev/null || true
docker run -d --name cloudcart -p 8081:80 --restart unless-stopped $DOCKERHUB_USER/cloudcart-ecommerce:latest
echo "SUCCESS: CloudCart deployed!"
