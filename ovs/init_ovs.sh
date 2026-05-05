#!/bin/bash
set -e

# Simple init script for Open vSwitch inside the container
# Starts ovsdb-server and ovs-vswitchd, creates bridge `br0` and points it to the Ryu controller.

# Start ovsdb-server (use default database location)
if command -v ovsdb-server >/dev/null 2>&1; then
  ovsdb-server --remote=punix:/var/run/openvswitch/db.sock --remote=db:Open_vSwitch,manager_options --pidfile --detach || true
else
  echo "ovsdb-server not found, attempting to install Open vSwitch (apt)..."
fi

sleep 1

# Initialize database if needed
if command -v ovs-vsctl >/dev/null 2>&1; then
  # Ensure runtime directories exist
  mkdir -p /var/run/openvswitch /var/log/openvswitch /var/lib/openvswitch
  
  ovs-vsctl --no-wait init || true
  ovs-vswitchd --pidfile --detach || true
else
  echo "ovs-vsctl not found. Installing Open vSwitch packages..."
  apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y openvswitch-switch || true
  if command -v ovs-vsctl >/dev/null 2>&1; then
    # Start ovsdb-server and ovs-vswitchd
    ovsdb-server --remote=punix:/var/run/openvswitch/db.sock --remote=db:Open_vSwitch,manager_options --pidfile --detach || true
    sleep 1
    ovs-vsctl --no-wait init || true
    ovs-vswitchd --pidfile --detach || true
    sleep 1
    # Create bridge and set controller
    ovs-vsctl --may-exist add-br br0 || true
    ovs-vsctl set-controller br0 tcp:ryu:6633 || true
    ovs-vsctl set-fail-mode br0 secure || true
  else
    echo "Installation failed or ovs-vsctl still not available"
  fi
fi

sleep 1

# Create bridge and set controller to the Ryu service (Docker DNS name `ryu`)
ovs-vsctl --may-exist add-br br0
ovs-vsctl set-controller br0 tcp:ryu:6633
ovs-vsctl set-fail-mode br0 secure

# Keep container running for debugging
tail -f /dev/null
