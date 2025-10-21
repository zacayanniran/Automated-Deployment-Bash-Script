#!/bin/bash

LOG_FILE="deploy_$(date +%Y%m%d).log"
exec > >(tee -a "$LOG_FILE") 2>&1

trap 'echo "[ERROR] An unexpected error occurred. Exiting."; exit 1' ERR

# --- Collect Inputs ---
read -p "Enter Git Repository URL: " REPO_URL
read -p "Enter Personal Access Token: " PAT
read -p "Enter Branch (default: main): " BRANCH
BRANCH=${BRANCH:-main}
read -p "Enter SSH Username: " SSH_USER
read -p "Enter Server IP: " SERVER_IP
read -p "Enter SSH Key Path: " SSH_KEY
read -p "Enter App Internal Port: " APP_PORT

# Validate inputs
if [[ -z "$REPO_URL" || -z "$PAT" || -z "$SSH_USER" || -z "$SERVER_IP" || -z "$SSH_KEY" || -z "$APP_PORT" ]]; then
    echo "[ERROR] Missing required input."
    exit 1
fi

# --- Clone Repo ---
if [ -d "app" ]; then
    echo "[INFO] Repo exists. Pulling latest changes..."
    cd app && git pull origin "$BRANCH"
else
    echo "[INFO] Cloning repository..."
    git clone -b "$BRANCH" "https://${PAT}@${REPO_URL#https://}" app
    cd app || exit 1
fi

# Check for Dockerfile or docker-compose.yml
if [[ ! -f "Dockerfile" && ! -f "docker-compose.yml" ]]; then
    echo "[ERROR] No Dockerfile or docker-compose.yml found."
    exit 1
fi

# --- SSH into Remote Server ---
ssh -i "$SSH_KEY" "$SSH_USER@$SERVER_IP" bash <<EOF
set -e
echo "[INFO] Updating packages..."
sudo apt-get update -y
sudo apt-get install -y docker.io docker-compose nginx
sudo systemctl enable docker --now
sudo usermod -aG docker $SSH_USER

mkdir -p ~/app
EOF

# Transfer files
rsync -avz -e "ssh -i $SSH_KEY" ./ "$SSH_USER@$SERVER_IP:~/app"

# Deploy app
ssh -i "$SSH_KEY" "$SSH_USER@$SERVER_IP" bash <<EOF
cd ~/app
if [ -f "docker-compose.yml" ]; then
    docker-compose down || true
    docker-compose up -d --build
else
    docker build -t myapp .
    docker run -d -p $APP_PORT:$APP_PORT myapp
fi

# Configure Nginx
sudo tee /etc/nginx/sites-available/app.conf > /dev/null <<NGINX
server {
    listen 80;
    server_name _;
    location / {
        proxy_pass http://localhost:$APP_PORT;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
NGINX
sudo ln -sf /etc/nginx/sites-available/app.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
EOF

echo "[INFO] Deployment completed successfully!"
