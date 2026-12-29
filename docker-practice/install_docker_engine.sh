#!/bin/sh
set -eu
. /etc/os-release
[ "$ID" = ubuntu ] || { echo "This script requires Ubuntu." >&2; exit 1; }
suite=${UBUNTU_CODENAME:-$VERSION_CODENAME}

apt-get update
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $suite stable" > /etc/apt/sources.list.d/docker.list
apt-get update
