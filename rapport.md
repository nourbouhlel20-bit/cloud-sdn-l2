# Rapport technique — Projet Cloud-SDN L2

Date: 2026-05-05

## 1. Objectif
Rédiger un rapport technique final qui documente l'architecture, l'implémentation, les tests exécutés et les preuves de fonctionnement obtenues pour le prototype IaaS multi‑tenant (Ryu + OVS + provisionnement des tenants) et la brique DaaS (Guacamole + desktop XFCE).

## 2. Synthèse des composants livrés
- Contrôleur SDN: Ryu (service `ryu`).
- Commutateur: Open vSwitch (service `ovs`, image construite depuis [ovs/Dockerfile](ovs/Dockerfile)).
- IaaS: provisioning automatisé de containers tenants via réseau Docker `macvlan` (scripts sous [iaas/](iaas/)).
- DaaS: Desktop (XFCE + xrdp) et Apache Guacamole + guacd, avec backend MySQL pour authentication (services dans [docker-compose.yml](docker-compose.yml) sous les noms `daas-desktop`, `guacd`, `guacamole`, `guac-mysql`).

Fichiers clés (emplacement dans le dépôt):
- `docker-compose.yml` ([docker-compose.yml](docker-compose.yml))
- Scripts IaaS: [iaas/create_macvlan_network.sh](iaas/create_macvlan_network.sh), [iaas/provision_tenant_macvlan.sh](iaas/provision_tenant_macvlan.sh)
- Script de capture de preuves: [capture_demo.sh](capture_demo.sh)
- Automatisation Guacamole: [daas/setup_guacamole.sh](daas/setup_guacamole.sh)
- Documentation d'initialisation MySQL Guacamole: [daas/guacamole/mysql/README-init.md](daas/guacamole/mysql/README-init.md)
- README général: [README.md](README.md)

## 3. Déploiement (résumé rapide)
Exemples de commandes à exécuter depuis WSL2 (répertoire racine du projet):

1) Construire l'image tenant:

```bash
sudo docker build -t iaas/tenant-base:latest iaas/
```

2) Construire / recréer OVS:

```bash
sudo docker compose build ovs
sudo docker compose up -d --no-deps --force-recreate ovs
```

3) Provisionner les containers tenant (macvlan):

```bash
sudo ./iaas/provision_tenant_macvlan.sh tenant1 100 2 192.168.100.0/24 192.168.100.1 eth0
```

4) Déployer la brique DaaS (optionnel — automation fournie):

```bash
# Télécharger et initialiser Guacamole + MySQL automatiquement
chmod +x daas/setup_guacamole.sh
sudo ./daas/setup_guacamole.sh 1.5.4
```

Remarque: certaines commandes demandent `sudo` dans WSL2 selon la configuration Docker Desktop. Remplacez les mots de passe par défaut avant usage en production.

## 4. Tests exécutés et preuves collectées
Un script d'automatisation de capture a été ajouté: [capture_demo.sh](capture_demo.sh). Ce script collecte et écrit dans `demo_output.txt` les éléments suivants:
- `ip -br link show` (interfaces hôte)
- `ovs-vsctl show` (état OVS, bridges et ports)
- `ovs-ofctl -O OpenFlow13 dump-flows br0` (flux OpenFlow sur `br0`)
- `docker ps -a` (liste complète des containers)
- Pour chaque container `tenant1-*`: `docker inspect` et `ip -br addr` à l'intérieur du container
- Logs du contrôleur Ryu (`docker logs ryu`)

Emplacement attendu du résultat: `demo_output.txt` (généré par `capture_demo.sh`).

Exemple de commandes pour générer les preuves manuellement:

```bash
sudo ./capture_demo.sh
# puis récupérer demo_output.txt
```

## 5. Résultats observés (résumé des runs)
- `ovs-vsctl show` a montré la présence d'un bridge `br0` et la configuration du contrôleur (`tcp:ryu:6633`) lors des runs où `ovs` tournait en `network_mode: host`.
- `ovs-ofctl -O OpenFlow13 dump-flows br0` a retourné le flux par défaut pointant vers le contrôleur (priority 0 → CONTROLLER) dans les essais initiaux.
- Les containers tenants créés via le provisionnement `macvlan` apparaissent dans `docker ps` et obtiennent des adresses IP sur le réseau macvlan dédié (ex: `tenant1_net100`).
- Guacamole est exposé sur le port `8090` sur l'hôte et peut être configuré pour utiliser la base MySQL (`guac-mysql`) pour l'authentification JDBC.

Note: les logs et fichiers précis contenant ces preuves se trouvent dans `demo_output.txt` lorsqu'il est généré — le rapport référence ce fichier comme preuve unique consolidée.

## 6. Points ouverts et limites
- La création de `veth` depuis WSL2 a été abandonnée à cause de limitations de visibilité de netns; la solution retenue est `macvlan` ou bridge Linux côté hôte.
- Certains tests (build d'images, démarrage des services) nécessitent un accès `sudo` dans WSL2 et n'ont été déclenchés automatiquement que partiellement par l'assistant (l'utilisateur peut exécuter les commandes locales pour finaliser).
- Pour Guacamole en production, sécuriser les mots de passe et activer HTTPS est requis.

## 7. Reproduire le rapport complet
1. Suivre la section Déploiement (section 3) pour lancer tous les services.
2. Exécuter `sudo ./capture_demo.sh` pour générer `demo_output.txt`.
3. Joindre `demo_output.txt` au rapport si vous souhaitez conserver les preuves statiques.

## 8. Références (fichiers du dépôt)
- `docker-compose.yml` — configuration des services ([docker-compose.yml](docker-compose.yml))
- Scripts IaaS: [iaas/create_macvlan_network.sh](iaas/create_macvlan_network.sh), [iaas/provision_tenant_macvlan.sh](iaas/provision_tenant_macvlan.sh)
- DaaS: [daas/setup_guacamole.sh](daas/setup_guacamole.sh), [daas/desktop/Dockerfile](daas/desktop/Dockerfile), [daas/guacamole/user-mapping.xml](daas/guacamole/user-mapping.xml)
- Capture script: [capture_demo.sh](capture_demo.sh)
- Documentation d'initialisation Guacamole MySQL: [daas/guacamole/mysql/README-init.md](daas/guacamole/mysql/README-init.md)

---
Fin du rapport.
