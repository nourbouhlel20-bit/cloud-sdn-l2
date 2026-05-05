#!/usr/bin/env bash
set -e

echo "=== [1/5] Suppression des containers de test/tenant ==="
docker rm -f test-netcfg test-netcfg2 tenant1-vm1 tenant1-vm2 2>/dev/null && echo "Containers supprimés" || echo "(certains containers absents, OK)"

echo ""
echo "=== [2/5] Suppression des veths hôtes résiduels ==="
for IF in htenant1vm1 htenant1vm2 htestnetcfg htestnetcfg2; do
  if ip link show "$IF" &>/dev/null; then
    ip link del "$IF" && echo "Supprimé: $IF" || echo "Erreur suppression: $IF"
  else
    echo "Absent (OK): $IF"
  fi
done

# Chercher d'autres veths résiduels avec préfixe hten* ou htest*
for IF in $(ip link show | awk -F': ' '{print $2}' | grep -E '^(hten|htest|cten|ctest)' || true); do
  ip link del "$IF" && echo "Supprimé additionnel: $IF" || true
done

echo ""
echo "=== [3/5] Vérification interfaces hôtes restantes ==="
ip link show | grep -E 'hten|htest|cten|ctest' || echo "Aucun veth résiduel détecté ✓"

echo ""
echo "=== [4/5] Recréation ovs-switch ==="
cd /mnt/c/Users/NOUR\ \ i7/Desktop/L2
docker compose up -d --no-deps --force-recreate ovs
sleep 3
docker exec ovs-switch bash -lc 'ovs-vsctl show'

echo ""
echo "=== [5/5] Provisioning tenant1 ==="
sudo ./iaas/provision_tenant.sh tenant1 100 2

echo ""
echo "=== DONE ==="
