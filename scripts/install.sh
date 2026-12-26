#!/usr/bin/env bash
set -euo pipefail

echo "=========================================="
echo "Infrastructure Project Installer"
echo "=========================================="
echo ""

if [[ $EUID -eq 0 ]]; then
  echo "Do not run this script as root. Use your normal user with sudo access."
  exit 1
fi

echo "Updating apt..."
sudo apt update

echo ""
echo "Installing baseline packages..."
sudo apt install -y \
  git \
  curl \
  wget \
  unzip \
  ca-certificates \
  gnupg \
  lsb-release \
  software-properties-common \
  make \
  jq \
  tree \
  openssl

echo ""
echo "Checking Docker..."
if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is missing. Install Docker Engine before continuing:"
  echo "https://docs.docker.com/engine/install/ubuntu/"
else
  echo "Docker: OK"
fi

echo ""
echo "Install complete."
echo "Next:"
echo "  make bootstrap"
echo "  make validate"
