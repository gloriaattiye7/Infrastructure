#!/bin/bash
set -e

# Configuration
RESOURCE_GROUP="rg-infra3"
LOCATION="westeurope"
VM_NAME="vm-infra3"
VM_SIZE="Standard_B2s"
IMAGE="almalinux:almalinux-x86_64:9-gen2:latest"
ADMIN_USERNAME="student"
SSH_KEY_NAME="sshkey-infra3"
PUBLIC_IP_NAME="pip-vm-infra3"
NSG_NAME="nsg-infra3-dev"
VNET_NAME="vnet-infra3"
SUBNET_NAME="subnet-infra3"
DISK_NAME="osdisk-vm-infra3"
CONTACT_EMAIL="gloria.attiye@student.kdg.be"
DUCKDNS_TOKEN="92bef919-a2bd-410a-bd0d-f7b97075f049"
DUCKDNS_DOMAIN="fitnesstrack"
GIT_REPO="https://gitlab+deploy-token-8120819:gldt-FkbFS2N7mu7yCT5QGbCY@gitlab.com/kdg-ti/infrastructure-3/2024-25/acs201/gloria-attiye.git"

# Create resource group
echo "Creating resource group..."
az group create --name "$RESOURCE_GROUP" --location "$LOCATION"

# SSH Key setup
echo "Checking SSH key..."
if ! az sshkey show --resource-group "$RESOURCE_GROUP" --name "$SSH_KEY_NAME" &> /dev/null; then
  echo "Creating SSH key..."
  az sshkey create --name "$SSH_KEY_NAME" --resource-group "$RESOURCE_GROUP"
else
  echo "SSH key already exists."
fi

# Network setup
echo "Creating network components..."
az network public-ip create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$PUBLIC_IP_NAME" \
  --sku Standard \
  --allocation-method Static

az network vnet create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$VNET_NAME" \
  --subnet-name "$SUBNET_NAME"

az network nsg create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$NSG_NAME"

# Security rules
MY_IP=$(curl -s ifconfig.me)
az network nsg rule create \
  --resource-group "$RESOURCE_GROUP" \
  --nsg-name "$NSG_NAME" \
  --name "AllowSSH" \
  --priority 1000 \
  --direction Inbound \
  --access Allow \
  --protocol Tcp \
  --source-address-prefixes "$MY_IP" \
  --destination-port-ranges 22

az network nsg rule create \
  --resource-group "$RESOURCE_GROUP" \
  --nsg-name "$NSG_NAME" \
  --name "AllowHTTP" \
  --priority 100 \
  --direction Inbound \
  --access Allow \
  --protocol Tcp \
  --destination-port-ranges 80

az network nsg rule create \
  --resource-group "$RESOURCE_GROUP" \
  --nsg-name "$NSG_NAME" \
  --name "AllowHTTPS" \
  --priority 110 \
  --direction Inbound \
  --access Allow \
  --protocol Tcp \
  --destination-port-ranges 443

# VM Creation
echo "Creating VM..."
az vm create \
  --name "$VM_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --size "$VM_SIZE" \
  --accept-term \
  --image "$IMAGE" \
  --admin-username "$ADMIN_USERNAME" \
  --public-ip-sku Standard \
  --public-ip-address "$PUBLIC_IP_NAME" \
  --storage-sku Standard_LRS \
  --os-disk-name "$DISK_NAME" \
  --ssh-key-name "$SSH_KEY_NAME" \
  --nsg "$NSG_NAME" \
  --vnet-name "$VNET_NAME" \
  --subnet "$SUBNET_NAME" \
  --tags "ContactEmail=$CONTACT_EMAIL"

# Get Public IP
echo "Fetching public IP..."
PUBLIC_IP=$(az network public-ip show \
  --resource-group "$RESOURCE_GROUP" \
  --name "$PUBLIC_IP_NAME" \
  --query ipAddress \
  --output tsv)

echo "Public IP: $PUBLIC_IP"

# DuckDNS Update
echo "Registering IP with DuckDNS..."
curl -s "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&ip=$PUBLIC_IP"

# Install Docker with retries
echo "Installing Docker & Docker Compose on VM..."
az vm run-command invoke \
  --command-id RunShellScript \
  --name "$VM_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --scripts '
    for i in {1..3}; do
      sudo dnf install -y dnf-plugins-core && \
      sudo dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo && \
      sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin git && \
      sudo systemctl start docker && \
      sudo systemctl enable docker && \
      break || sleep 30
    done
    sudo usermod -aG docker $USER
  '

# Configure automatic DNS updates
az vm run-command invoke \
  --command-id RunShellScript \
  --name "$VM_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --scripts '
    echo "Creating DNS update script..."
    cat > /home/student/update_dns.sh <<EOL
#!/bin/bash
PUBLIC_IP=\$(curl -s ifconfig.me)
curl -s "https://www.duckdns.org/update?domains=fitnesstrack&token=92bef919-a2bd-410a-bd0d-f7b97075f049&ip=\$PUBLIC_IP"
EOL

    chmod +x /home/student/update_dns.sh

    echo "Setting up cron job..."
    (crontab -l 2>/dev/null; echo "*/5 * * * * /home/student/update_dns.sh") | crontab -

    echo "Installing DNS tools..."
    sudo dnf install -y bind-utils

    echo "Current DNS resolution:"
    dig +short fitnesstrack.duckdns.org
  '

# Project deployment with error handling
echo "Deploying project..."
az vm run-command invoke \
  --command-id RunShellScript \
  --name "$VM_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --scripts "
    set -e
    cd /home/student

    # Clone or update project
    if [ -d project ]; then
      echo 'Updating existing project...'
      cd project
      git reset --hard HEAD
      git clean -fd
      git pull --ff-only
    else
      echo 'Cloning fresh project...'
      git clone '$GIT_REPO' project
      cd project
    fi

    # Docker operations with timeouts
    echo 'Stopping any existing containers...'
    timeout 30 sudo docker compose down || true

    echo 'Building and starting containers...'
    timeout 300 sudo docker compose up --build -d

    # Verify deployment
    echo 'Checking running containers:'
    sudo docker ps -a
    echo 'Checking nginx status:'
    curl -sI localhost
  "

echo "Deployment complete!"
echo "Access application at:"
echo " - http://$PUBLIC_IP"
echo " - https://$DUCKDNS_DOMAIN.duckdns.org"