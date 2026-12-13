CLOUDCART CI/CD - Jenkins + GitHub + Docker + Docker Hub on AWS EC2
====================================================================
Reference: Jenkins CI/CD Automation Guide (CloudCart lab).
Flow: push to GitHub -> Jenkins Freestyle job checks out code ->
builds Docker image -> tests container -> pushes to Docker Hub ->
deploys container on EC2 port 8081. No Jenkinsfile needed.

FILES IN THIS ZIP
-----------------
index.html        CloudCart storefront (working Add to Cart)
Dockerfile        nginx:alpine, copies index.html, EXPOSE 80
ec2-setup.sh      one-time EC2 setup: Git, Docker, Java 21, Jenkins
jenkins-build.sh  the CI/CD script for the Jenkins Execute shell step
README.txt        this guide

STEP 1 - LAUNCH EC2 (AWS CONSOLE GUI)
-------------------------------------
EC2 > Launch instance:
- Name: CloudCart-Jenkins-Server
- AMI: Amazon Linux 2023
- Instance type: t3.medium (4 GiB RAM - Jenkins + Docker need it)
- Key pair: create/download .pem (keep it safe)
- Security group inbound, source = My IP for all:
    SSH 22 | Jenkins 8080 | Website 8081
  (Do NOT open 22/8080 to 0.0.0.0/0 - Jenkins is a common target.)
- Storage: 25 GiB gp3
- Launch instance, note the Public IPv4 address.
COST NOTE: t3.medium is NOT free-tier and charges hourly while running.
Stop or terminate the instance when you finish practising.

STEP 2 - INSTALL TOOLS ON EC2
-----------------------------
SSH from your Windows machine (PowerShell, in the folder with the .pem):
  ssh -i jenkins-key.pem ec2-user@<EC2-Public-IP>
Upload/copy ec2-setup.sh to the server (or paste its commands), then:
  bash ec2-setup.sh
It installs Git, Docker, Java 21 and Jenkins, adds jenkins + ec2-user
to the docker group (without this the job fails with
"permission denied ... docker.sock"), starts both services, and prints
the Jenkins initial admin password.

STEP 3 - JENKINS FIRST-TIME SETUP (GUI)
---------------------------------------
Open http://<EC2-Public-IP>:8080
- Paste the initial admin password > Continue
- Install suggested plugins
- Create your admin user > Start using Jenkins

STEP 4 - GITHUB REPO
--------------------
Create a public repo named cloudcart-ecommerce, then push these files
(index.html + Dockerfile are the ones Jenkins needs):
  git init
  git add .
  git commit -m "Initial commit"
  git branch -M main
  git remote add origin https://github.com/YOUR-USERNAME/cloudcart-ecommerce.git
  git push -u origin main
(GitHub push needs a personal access token or SSH key, not password.)

STEP 5 - DOCKER HUB
-------------------
hub.docker.com > Create repository: cloudcart-ecommerce (Public).
Account settings > Personal access tokens > generate token with
Read, Write, Delete. Copy it now - shown only once.

STEP 6 - JENKINS CREDENTIALS (GUI)
----------------------------------
Manage Jenkins > Credentials > System > Global credentials >
Add Credentials:
- Kind: Username with password
- Username: your Docker Hub username
- Password: the access TOKEN (not your account password)
- ID: dockerhub-creds

STEP 7 - JENKINS FREESTYLE JOB (GUI)
------------------------------------
New Item > name CloudCart-CICD-Pipeline > Freestyle project > OK.
Source Code Management: Git
- Repository URL: https://github.com/YOUR-USERNAME/cloudcart-ecommerce.git
- Branch Specifier: */main
Build Environment: tick "Use secret text(s) or file(s)" >
Add > Username and password (separated):
- Credentials: dockerhub-creds
- Username Variable: DOCKERHUB_USER
- Password Variable: DOCKERHUB_PASS
Build Steps > Add build step > Execute shell:
- Paste the full contents of jenkins-build.sh
Save.

STEP 8 - RUN + VIEW
-------------------
Build Now > open build #1 > Console Output > expect Finished: SUCCESS.
Open http://<EC2-Public-IP>:8081 - CloudCart storefront is live.
Anyone can also run the published image anywhere:
  docker run -d -p 8081:80 YOUR-DOCKERHUB-USER/cloudcart-ecommerce:latest

STEP 9 - AUTOMATE (CI/CD LOOP)
------------------------------
Job > Configure > Build Triggers > tick Poll SCM > schedule: H/2 * * * *
Save. Now every git push is picked up within ~2 minutes and the live
site updates by itself. (Polling is used instead of a webhook because
the security group only allows your IP on port 8080.)

TROUBLESHOOTING
---------------
- permission denied docker.sock: sudo usermod -aG docker jenkins,
  then sudo systemctl restart jenkins.
- denied: requested access to the resource is denied: wrong Docker Hub
  username/token, token lacks Write, or image name != your username.
- port 8081 already allocated: docker ps, remove the old container.
- Site not opening on :8081: security group missing 8081 for your
  current IP, or container not running (docker ps).
- Failed to connect to repository: check repo URL + branch */main.
- Jenkins not loading on :8080: sudo systemctl status jenkins and
  check port 8080 is open to your current IP.

CLEANUP
-------
Stop the EC2 instance when practising is done (keeps disk, stops
compute charges), or terminate it + delete key pair/security group
to remove everything.
