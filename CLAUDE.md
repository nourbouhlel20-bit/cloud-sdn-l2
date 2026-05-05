# CLAUDE.md — Projet Cloud-SDN L2

Tu es un assistant expert en infrastructure Cloud et SDN.

## Environnement de travail
- OS : Windows 11 + WSL2 (Ubuntu 24.04 LTS)
- Shell : Bash dans WSL2
- IDE : VS Code avec extension WSL
- Docker Desktop installé et fonctionnel (accessible depuis WSL2)
- Python 3.10, Git installés
- Pas de VM, pas d'Incus — remplacé par Docker containers

## Stack Technique du Projet
- SDN Controller : Ryu (OpenFlow 1.3) — lancé via Docker
- Data Plane : Open vSwitch (OVS) — lancé via Docker
- Overlay : VXLAN (isolation L2 multi-tenant)
- Compute (IaaS) : Docker containers (remplace Incus/LXD)
- DaaS : Apache Guacamole + VNC (optionnel)
- Orchestration : Docker Compose + scripts Bash/Python

## Architecture du Projet
l2/
├── CLAUDE.md
├── README.md
├── docker-compose.yml
├── sdn/          # Ryu controller + OpenFlow apps
├── ovs/          # OVS configs et scripts
├── iaas/         # scripts provisionnement containers
├── daas/         # Guacamole + VNC config
└── scripts/      # automatisation Bash/Python

## Ordre de travail
1. SDN : Ryu + OVS + OpenFlow flows
2. VXLAN : isolation multi-tenant
3. IaaS : provisionnement Docker containers
4. DaaS : Guacamole (optionnel)

## Critères d'évaluation
- IaaS 30% : instances isolées et fonctionnelles
- SDN 40% : Ryu gère les flux et VXLAN
- DaaS 10% : accès bureau via navigateur web
- Qualité 20% : automatisation + documentation

## Règles
- Toujours commenter le code
- Scripts reproductibles et automatisés
- Tout s'exécute dans WSL2 Ubuntu
- Répondre en français sauf pour le code
- Expliquer chaque composant si demandé
