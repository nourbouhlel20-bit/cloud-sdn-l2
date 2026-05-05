#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 4 ]; then
  echo "Usage: $0 <network_name> <subnet> <gateway> <parent_iface>"
  echo "Example: $0 tenant1_net100 192.168.100.0/24 192.168.100.1 eth0"
  exit 2
fi

NET_NAME=$1
SUBNET=$2
GATEWAY=$3
PARENT=$4

if docker network ls --format '{{.Name}}' | grep -q "^${NET_NAME}$"; then
  echo "Docker network ${NET_NAME} already exists"
  docker network inspect "${NET_NAME}"
  exit 0
fi

echo "Creating macvlan network ${NET_NAME} (subnet=${SUBNET}, gateway=${GATEWAY}, parent=${PARENT})"
docker network create -d macvlan \
  --subnet="${SUBNET}" --gateway="${GATEWAY}" \
  -o parent="${PARENT}" \
  "${NET_NAME}"

echo "Created network ${NET_NAME}"
