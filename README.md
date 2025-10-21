# Automated Deployment Script

## Overview
This script automates the setup and deployment of a Dockerized application on a remote Linux server with Nginx reverse proxy.

## Features
- Installs Docker, Docker Compose, and Nginx
- Deploys app via Docker or Docker Compose
- Configures Nginx as reverse proxy
- Includes logging, error handling, and validation

## Prerequisites
- Linux server with SSH access
- SSH key-based authentication
- GitHub Personal Access Token (PAT)

## Usage
1. Make script executable:
   ```bash
   chmod +x deploy.sh
   ```
2. Run the script:
   ```bash
   ./deploy.sh
   ```
3. Follow prompts for:
   - Git repo URL
   - PAT
   - Branch (default: main)
   - SSH details
   - App internal port

## Logs
Deployment logs are saved in `deploy_YYYYMMDD.log`.

## Cleanup
(Optional) Add `--cleanup` flag to remove containers and configs.
