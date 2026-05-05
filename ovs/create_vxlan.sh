#!/bin/bash
set -e

# create_vxlan.sh <vni> <remote_ip>
# Ajoute un port VXLAN sur br0 avec l'ID VNI fourni (remote_ip peut être 'flow' ou une IP distante).

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <vni> <remote_ip>"
  exit 1
fi

VNI=$1
REMOTE=$2
PORT_NAME="vxlan${VNI}"

# Create VXLAN port on br0 inside the ovs-switch container
docker exec ovs-switch bash -lc "ovs-vsctl --may-exist add-port br0 ${PORT_NAME} -- set interface ${PORT_NAME} type=vxlan options:key=${VNI} options:remote_ip=${REMOTE} options:dst_port=4789" || true

# Bring up the interface inside the container (if supported)
docker exec ovs-switch bash -lc "ip link set ${PORT_NAME} up || true" || true

echo "Created VXLAN port ${PORT_NAME} (VNI=${VNI}, remote=${REMOTE}) on br0 (inside ovs-switch)"
