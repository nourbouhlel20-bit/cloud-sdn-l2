#!/usr/bin/env python3
"""
provision_container.py

Crée un container Docker sans réseau, crée une paire veth et connecte l'extrémité hôte
au bridge OVS `br0`. Optionnellement configure une adresse IP dans le namespace du container.

Usage (exemple):
  sudo python3 scripts/provision_container.py --name vm1 --image alpine --ip 10.10.1.10/24

Remarques:
- Doit être exécuté depuis WSL2 en tant que root (ou via sudo).
- Nécessite `docker`, `ip`, `ovs-vsctl`, `nsenter` disponibles sur l'hôte WSL.
"""
import argparse
import subprocess
import sys
import time
import shutil


def run(cmd, check=True, capture=False):
    print('+', ' '.join(cmd))
    if capture:
        return subprocess.run(cmd, check=check, text=True, stdout=subprocess.PIPE).stdout.strip()
    else:
        return subprocess.run(cmd, check=check)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--name', required=True, help='Nom du container')
    p.add_argument('--image', default='alpine', help='Image Docker')
    p.add_argument('--ip', help='Adresse IP à configurer dans le container (ex: 10.10.1.10/24)')
    p.add_argument('--cmd', default='sleep infinity', help='Commande à lancer dans le container')
    args = p.parse_args()

    name = args.name

    # 1) Lancer container sans réseau
    run(['docker', 'run', '-d', '--name', name, '--network', 'none', '--privileged', args.image] + ['sh', '-c', args.cmd])

    # 2) Récupérer PID du container
    pid = run(['docker', 'inspect', '-f', '{{.State.Pid}}', name], capture=True)
    if not pid:
        print('Impossible d obtenir le PID du container', file=sys.stderr)
        sys.exit(1)
    print('PID du container:', pid)

    # Sanitize and shorten veth names to fit interface name limits (<=15 chars)
    safe = ''.join(ch for ch in name if ch.isalnum())[:12]
    host_veth = f'h{safe}'
    cont_veth = f'c{safe}'

    # 3) Vérifier que la commande `ip` est disponible sur l'hôte
    if not shutil.which('ip'):
        print('La commande `ip` est introuvable sur l hôte. Installez `iproute2` dans WSL (sudo apt install iproute2).', file=sys.stderr)
        sys.exit(2)

    # 4) Créer paire veth (noms courts pour respecter IFNAMSIZ)
    # Nettoyage préalable si les interfaces existent (idempotence)
    run(['ip', 'link', 'del', host_veth], check=False)
    run(['ip', 'link', 'del', cont_veth], check=False)
    run(['ip', 'link', 'add', host_veth, 'type', 'veth', 'peer', 'name', cont_veth])

    # 5) Ajouter l'extrémité host au bridge OVS br0 (dans le container ovs-switch)
    run(['docker', 'exec', 'ovs-switch', 'ovs-vsctl', '--may-exist', 'add-port', 'br0', host_veth])

    # 6) Mettre l'extrémité hôte up
    run(['ip', 'link', 'set', host_veth, 'up'])

    # 7) Configurer l'extrémité cont depuis l'intérieur du container
    #    Nous utilisons `docker exec` pour exécuter les commandes réseau à l'intérieur
    #    du container (installation iproute2 si besoin, renommage de l'interface,
    #    activation et assignation d'IP). On effectue plusieurs tentatives pour
    #    supporter des latences de création.
    setup_cmds = []
    # Installer iproute2 si absent (supporte alpine et debian/ubuntu)
    setup_cmds.append("(apk add --no-cache iproute2 || (apt-get update && apt-get install -y iproute2) || true)")
    # Tenter de renommer l'interface cont_veth en eth0, la mettre up et ajouter l'IP
    rename_cmd = f"ip link set {cont_veth} name eth0 || true; ip link set eth0 up || true"
    setup_cmds.append(rename_cmd)
    if args.ip:
        setup_cmds.append(f"ip addr add {args.ip} dev eth0 || true")

    # concatener en un seul sh -c
    setup_script = " && ".join(setup_cmds)

    max_attempts = 8
    for attempt in range(1, max_attempts + 1):
        try:
            print(f"Attempt {attempt}/{max_attempts}: configuring network inside container {name}")
            run(['docker', 'exec', name, 'sh', '-c', setup_script])
            # vérifier que l'interface eth0 existe à l'intérieur (capture)
            out = subprocess.run(['docker', 'exec', name, 'ip', 'link', 'show', 'eth0'], text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            if out.returncode == 0 and 'eth0' in out.stdout:
                print('Interface eth0 configurée dans le container')
                break
        except subprocess.CalledProcessError:
            pass
        time.sleep(0.8)
    else:
        print(f"Échec: impossible de configurer l'interface {cont_veth} dans le container {name}", file=sys.stderr)
        # On continue quand même — l'interface host est connectée au bridge OVS

    print(f'Container {name} provisionné et connecté au bridge br0')


if __name__ == '__main__':
    main()
