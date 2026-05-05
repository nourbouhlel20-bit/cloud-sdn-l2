#!/usr/bin/env bash
set -euo pipefail

# capture_demo.sh - capture project runtime evidence into demo_output.txt
# Usage: sudo ./capture_demo.sh (use sudo in WSL if docker requires it)

OUT_FILE="demo_output.txt"
echo "Capture started: $(date --rfc-3339=seconds)" > "${OUT_FILE}"

echo "\n===== HOST: ip -br link show =====" >> "${OUT_FILE}"
ip -br link show >> "${OUT_FILE}" 2>&1 || true

echo "\n===== OVS: ovs-vsctl show (inside ovs-switch) =====" >> "${OUT_FILE}"
docker exec ovs-switch bash -lc 'ovs-vsctl show' >> "${OUT_FILE}" 2>&1 || echo "(failed to run ovs-vsctl inside ovs-switch)" >> "${OUT_FILE}"

echo "\n===== OVS: dump-flows br0 =====" >> "${OUT_FILE}"
docker exec ovs-switch bash -lc 'ovs-ofctl -O OpenFlow13 dump-flows br0' >> "${OUT_FILE}" 2>&1 || echo "(failed to dump flows)" >> "${OUT_FILE}"

echo "\n===== DOCKER: docker ps -a =====" >> "${OUT_FILE}"
docker ps -a --no-trunc >> "${OUT_FILE}" 2>&1 || true

echo "\n===== TENANT CONTAINERS: names, inspect, ip addr (tenant1-*) =====" >> "${OUT_FILE}"
for cname in $(docker ps -a --format '{{.Names}}' | grep '^tenant1-' || true); do
  echo "-- Container: ${cname} --" >> "${OUT_FILE}"
  docker inspect --format 'Name: {{.Name}}\nNetworks: {{range $k,$v := .NetworkSettings.Networks}}{{$k}}={{$.NetworkSettings.Networks.$k.IPAddress}} {{end}}' "${cname}" >> "${OUT_FILE}" 2>&1 || true
  docker exec "${cname}" ip -br addr >> "${OUT_FILE}" 2>&1 || echo "(could not exec ip inside ${cname})" >> "${OUT_FILE}"
  echo >> "${OUT_FILE}"
done

echo "\n===== RYU LOGS =====" >> "${OUT_FILE}"
docker logs ryu >> "${OUT_FILE}" 2>&1 || echo "(could not fetch ryu logs)" >> "${OUT_FILE}"

echo "\nCapture completed: $(date --rfc-3339=seconds)" >> "${OUT_FILE}"
echo "Saved output to ${OUT_FILE}"
