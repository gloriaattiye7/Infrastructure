# Name : Gloria Attiye

# Fitnesstrack Deployment Script
This script automates the deployment of the **Fitnesstrack** web application on an Azure VM using Docker, NGINX with SSL via Let's Encrypt and DuckDNS dynamic DNS.

## What the Script Does
- Creates a full Azure setup: Resource Group, VM, VNet, NSG, Public IP, SSH Key.
- Opens ports for SSH (22), HTTP (80), and HTTPS (443).
- Installs Docker, Docker Compose, and Git on the VM.
- Registers your VM's IP with DuckDNS and sets up automatic DNS updates via `cron`.
- Clones your GitLab project and starts the app using Docker Compose.
- Configures NGINX with path-based or host-based routing and SSL termination.

## Accessing the Project to Configure the Script
Before the deployment script can be edited or used, you first need access to the project files.

### Steps:
1. Open a terminal and clone the project repository locally:
   ```bash
   git clone

## Prerequisites: Azure Login
Before running the deployment script, ensure you are logged into Azure CLI by executing:

```bash
az login
# This command opens a browser window where you can sign in with your Azure account.
# If you are using a terminal without a browser (like SSH or CI/CD), use:
az login --use-device-code
```

### Verify you are logged in with:
az account show

## Configurations to Set Up Before Running the Script
1.	Go to the Azure Portal
2.	Navigate to SSH Keys and create a new one with the following:
-	Name: sshkey-infra3
-	Public Key: Paste your existing public SSH key (e.g., from ~/.ssh/id_rsa.pub)
-	Make sure it’s assigned to resource group rg-infra3
3.	Edit the deployment script to set your:
-	CONTACT_EMAIL
-	DUCKDNS_TOKEN
-	DUCKDNS_DOMAIN

## Clone the Project on the VM
1.	SSH into your VM (replace <public-ip> with your VM’s IP):
      ssh student@<public-ip>
2. Clone the project repository and start the app:
```bash
git clone project
   cd project
   sudo docker compose up --build -d
```

## GitLab Deploy Token Setup(Easier way to be able to clone the project automatically with the script)

To allow the deployment script to clone the project automatically, you need to create a **GitLab Deploy Token** with read repository permissions.

### Steps:
1. Go to your GitLab project page.
2. Navigate to **Settings** > **Repository**.
3. Scroll down to the **Deploy Tokens** section.
4. Click **Expand** and then **Add deploy token**.
5. Enter a **Name** for the token (e.g., `infra3-deploy-token`).
6. Check the box for **read_repository** permission.
7. Optionally set an expiration date, or leave blank.
8. Click **Create deploy token**.
9. **Copy** the **username** and **token** shown immediately — you won’t be able to see the token again!

---

## Configure `GIT_REPO` Variable

In the deployment script, set the `GIT_REPO` variable with your deploy token credentials as follows:

```bash
GIT_REPO=
```

## Possible Issue: HTTP and HTTPS Ports Not Working
Sometimes, even though the script opens ports 80 and 443, the **Azure Network Security Group (NSG)** might not apply the rules correctly.

### If your website is not reachable after deployment:

1. Go to the [Azure Portal](https://portal.azure.com).
2. Navigate to your **Resource Group** (e.g., `rg-infra3`).
3. Select the **Network Security Group** (NSG) associated with your VM (e.g., `nsg-infra3`).
4. Under **Settings**, click on **Inbound Security Rules**.
5. Check if **HTTP (80)** and **HTTPS (443)** are listed.
6. If they are missing, click **Add** and create them manually:
    - **Source**: Any
    - **Protocol**: TCP
    - **Port range**: `80` or `443`
    - **Action**: Allow
    - **Priority**: Set a lower number than Deny All (e.g., 1000)
    - **Name**: `Allow-HTTP` or `Allow-HTTPS`
7. Save and try accessing your domain again.

This ensures web traffic can reach your application if the script rules don't take effect immediately.