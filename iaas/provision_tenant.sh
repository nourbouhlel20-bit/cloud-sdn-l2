#!/bin/bash
set -e

# provision_tenant.sh <tenant_name> <vni> <instances>
# Exemple: ./iaas/provision_tenant.sh tenant1 100 2
# Ce script crée un port VXLAN pour le tenant (VNI) et provisionne N containers
# attachés au bridge br0. Les adresses IP sont attribuées en 10.<vni%250>.<n>.10/24

if [ "$#" -lt 3 ]; then
  echo "Usage: $0 <tenant_name> <vni> <instances>"
  exit 1
fi

TENANT=$1
VNI=$2
INSTANCES=$3

# Base third octet derived from VNI to avoid conflicts (simple mapping)
THIRD=$((VNI % 250 + 1))

# Create VXLAN port on br0 (use 'flow' for remote_ip for local testing)
# Ensure br0 exists and OVS is ready (wait up to 30s)
i=0
until docker exec ovs-switch bash -lc "ovs-vsctl br-exists br0" >/dev/null 2>&1 || [ $i -ge 30 ]; do
  echo "Waiting for br0 to be ready... ($i)"
  sleep 1
  i=$((i+1))
done
if ! docker exec ovs-switch bash -lc "ovs-vsctl br-exists br0" >/dev/null 2>&1; then
  echo "br0 not found after wait; creating br0 inside ovs-switch container"
  docker exec ovs-switch bash -lc "ovs-vsctl --may-exist add-br br0"
fi

# Create VXLAN port on br0 (use 'flow' for remote_ip for local testing)
./ovs/create_vxlan.sh ${VNI} flow

for i in $(seq 1 ${INSTANCES}); do
  NAME=${TENANT}-vm${i}
  IP=10.${THIRD}.${i}.10/24
  echo "Provisioning ${NAME} with IP ${IP}"
  # Remove any existing container with the same name to make the operation idempotent
  docker rm -f ${NAME} >/dev/null 2>&1 || true
  # Use Ubuntu base image to ensure `ip`/`iproute2` availability; install if missing
  # Use locally-built tenant image that already contains iproute2 to avoid runtime installs
  python3 ./scripts/provision_container.py --name ${NAME} --image iaas/tenant-base:latest --ip ${IP} --cmd "sleep infinity" || true
  sleep 1
done

echo "Tenant ${TENANT} provisioned: ${INSTANCES} instances on VNI ${VNI} (subnet 10.${THIRD}.x.0/24)"
