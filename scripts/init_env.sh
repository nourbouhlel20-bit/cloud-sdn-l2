#!/bin/bash
set -e

# init_env.sh - prépare l'environnement et démarre les services Docker
# Usage: sudo ./scripts/init_env.sh

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker n'est pas installé ou non trouvé dans le PATH" >&2
  exit 1
fi

# Rendre exécutable le script d'init OVS
chmod +x ./ovs/init_ovs.sh || true

# Démarrer la stack
docker compose up -d

echo "Services démarrés. Vérifiez les logs avec: docker compose logs -f ryu ovs"
