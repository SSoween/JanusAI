#!/bin/bash
#
# install-prereqs.sh — Install system prerequisites for JanusAI
# Usage: bash scripts/setup/install-prereqs.sh
#

set -e

echo "=== JanusAI — System prerequisites ==="
echo ""

# 1. Base packages
echo "→ Installing base packages..."
sudo apt update
sudo apt install -y \
    build-essential cmake git curl wget \
    libcurl4-openssl-dev \
    nvidia-cuda-toolkit

# 2. Docker
echo "→ Installing Docker..."
if ! command -v docker &>/dev/null; then
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
        sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg

    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable" | \
        sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io \
        docker-buildx-plugin docker-compose-plugin

    sudo usermod -aG docker "$USER"
    echo "⚠️  Log out and back in for docker group to take effect"
fi

# 3. NVIDIA Container Toolkit
echo "→ Installing NVIDIA Container Toolkit..."
if ! command -v nvidia-ctk &>/dev/null; then
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
        sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

    curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
        sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
        sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

    sudo apt update
    sudo apt install -y nvidia-container-toolkit
    sudo nvidia-ctk runtime configure --runtime=docker
    sudo systemctl restart docker
fi

# 4. Docker network
echo "→ Creating Docker network ai-net..."
docker network create ai-net 2>/dev/null || echo "   (already exists)"

# 5. Directory structure
echo "→ Creating ~/ai-server directory structure..."
mkdir -p "$HOME"/ai-server/{compose,scripts,configs,logs,bonsai-image}

echo ""
echo "✔ Prerequisites installed."
echo ""
echo "Next steps:"
echo "  1. Log out and back in (docker group)"
echo "  2. Run: bash scripts/setup/build-prismml.sh"
echo "  3. Run: bash scripts/setup/download-models.sh"
