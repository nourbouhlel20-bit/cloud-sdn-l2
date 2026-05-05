#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 3 ]; then
  echo "Usage: $0 <tenant> <tenant_id> <count> [subnet] [gateway] [parent_iface]"
  echo "Example: $0 tenant1 100 2 192.168.100.0/24 192.168.100.1 eth0"
  exit 2
fi

TENANT=$1
TENANT_ID=$2
COUNT=$3
SUBNET=${4:-"192.168.${TENANT_ID}.0/24"}
GATEWAY=${5:-"192.168.${TENANT_ID}.1"}
PARENT=${6:-"eth0"}
NET_NAME="${TENANT}_net${TENANT_ID}"

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# create macvlan network (idempotent)
"${SCRIPT_DIR}/create_macvlan_network.sh" "${NET_NAME}" "${SUBNET}" "${GATEWAY}" "${PARENT}"

IMAGE=${IAAS_TENANT_IMAGE:-"iaas/tenant-base:latest"}

for i in $(seq 1 "${COUNT}"); do
  NAME="${TENANT}-vm${i}"
  if docker ps -a --format '{{.Names}}' | grep -q "^${NAME}$"; then
    echo "Container ${NAME} exists, ensuring it's started"
    docker start "${NAME}" || true
    docker network connect "${NET_NAME}" "${NAME}" || true
  else
    echo "Creating container ${NAME} on network ${NET_NAME}"
    docker run -d --name "${NAME}" --network "${NET_NAME}" --hostname "${NAME}" "${IMAGE}" sleep infinity
  fi
done

echo "Provisioning (macvlan) complete: ${COUNT} containers attached to ${NET_NAME}"
