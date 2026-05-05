# Projet Cloud-SDN L2

Résumé
-------
Ce dépôt contient un prototype IaaS multi‑tenant utilisant un contrôleur SDN (Ryu) et Open vSwitch (OVS) orchestrés avec Docker Compose. L'objectif est de provisionner des réseaux isolés par locataire (VXLAN) et des instances conteneurisées connectées au plan de données géré par OVS.

Architecture
------------
- Controller: Ryu (OpenFlow 1.3) — service Docker `ryu`.
- Switching: Open vSwitch — service Docker `ovs` (image construite depuis `./ovs/Dockerfile`).
- Orchestration: `docker compose` pour lancer `ryu` + `ovs`.
- IaaS: images containers tenants pré‑construites sous `iaas/` (image par défaut `iaas/tenant-base:latest`).
- Réseaux: initialement basé sur paires `veth` créées depuis WSL2 (approche abandonnée). Nouvelle approche: utilisation de réseaux Docker `macvlan` (ou bridge Docker) évitant toute manipulation de namespaces depuis WSL2.

Raison du changement
--------------------
Sur Docker Desktop sous WSL2, les interfaces `veth` créées sur l'hôte n'étaient pas toujours visibles depuis les containers (mismatch de netns / PID visibility). Pour éviter toute manipulation de netns depuis WSL2 nous utilisons désormais un réseau `macvlan` Docker ou un bridge Docker relié à OVS côté hôte.

Fichiers clés
-------------
- `docker-compose.yml` — définition des services `ryu` et `ovs`.
- `ovs/` — `Dockerfile` et `init_ovs.sh` pour construire l'image OVS.
- `iaas/` — `Dockerfile` tenant, `create_macvlan_network.sh`, `provision_tenant_macvlan.sh`, et scripts de provision.
- `scripts/provision_container.py` — ancienne approche veth (conserver pour référence).

Commandes de déploiement
------------------------
Toutes commandes à lancer depuis WSL (chemin racine du projet):

1) Construire l'image tenant (préinstallée avec `iproute2`)

```bash
cd /mnt/c/Users/NOUR\  i7/Desktop/L2
sudo docker build -t iaas/tenant-base:latest iaas/
```

2) Construire et (re)créer le service OVS

```bash
sudo docker compose build ovs
sudo docker compose up -d --no-deps --force-recreate ovs
```

3) Provisionner les containers tenant via macvlan (exemple)

```bash
sudo ./iaas/provision_tenant_macvlan.sh tenant1 100 2 192.168.100.0/24 192.168.100.1 eth0
```

Vérifications / commandes utiles
--------------------------------
- Lister containers: `sudo docker ps -a`
- Inspecter réseau macvlan: `sudo docker network inspect <network_name>` (ex: `tenant1_net100`)
- Vérifier OVS: `sudo docker exec ovs-switch bash -lc 'ovs-vsctl show'`
- Flux OpenFlow: `sudo docker exec ovs-switch bash -lc 'ovs-ofctl -O OpenFlow13 dump-flows br0'`
- Interfaces hôte: `ip -br link show`

Résultats des tests et observations
-----------------------------------
- Historique: des runs précédents ont montré que `ovs-vsctl show` pouvait retourner `Bridge br0` avec `Controller "tcp:ryu:6633"` quand `ovs` tournait en `host` network.
- `ovs-ofctl -O OpenFlow13 dump-flows br0` a renvoyé le flux par défaut (priority 0 → CONTROLLER) lors de tests initiaux.
- Problèmes constatés: création de veth depuis WSL2 menait à erreurs intermittentes (`No such device`, `RTNETLINK answers: No such process`, ou `File exists`) dues à la visibilité de netns entre l'hôte WSL et les containers Docker Desktop.
- Solution adoptée: basculer vers `macvlan` (ou bridge Docker côté hôte) pour attacher directement les containers au réseau sans créer de veth depuis WSL2.

Prochaines étapes / recommandations
-----------------------------------
- Exécuter les commandes de build et de provision (voir ci‑dessus) depuis WSL pour valider la chaîne end‑to‑end.
- Si vous préférez isoler traffic tenant → OVS sans exposer l'interface physique, créer un bridge Linux côté hôte, connecter ce bridge à OVS (`ovs-vsctl add-port br0 <bridge>`) et attacher les containers Docker au bridge (driver `bridge`).
- Documenter les tests additionnels: ping inter‑tenant, capture traffic sur `br0`, et vérification OpenFlow (flows installés par Ryu).

DaaS (Desktop-as-a-Service)
---------------------------
Le projet contient désormais un service DaaS composé de:

- Un container `daas-desktop` (xfce + xrdp) construit depuis `daas/desktop/Dockerfile`.
- Le composant `guacd` (guacamole proxy) via `guacamole/guacd:1.5.4`.
- L'interface web `guacamole` via `guacamole/guacamole:1.5.4`.

Commandes DaaS
---------------
1) Construire l'image desktop:

```bash
cd /mnt/c/Users/NOUR\  i7/Desktop/L2
sudo docker build -t daas/desktop:latest daas/desktop
```

2) Lancer les services DaaS avec Docker Compose (ou `docker compose up -d guacd guacamole daas-desktop`)

```bash
sudo docker compose up -d guacd guacamole daas-desktop
```

Accès
-----
-- Guacamole (web): http://localhost:8090/guacamole
	- Utilisateur de démonstration: `demo` / `demo`
	- Connexion préconfigurée: `tenant-desktop` (RDP vers `daas-desktop:3389`, user `guac` / `guacpass`)
- MySQL-backed authentication: the stack now includes a MySQL service `guac-mysql`.

Instructions to enable MySQL authentication for Guacamole
-------------------------------------------------------
1. Download the JDBC extension tarball matching the Guacamole version (example 1.5.4) and extract it:

```bash
cd /mnt/c/Users/NOUR\  i7/Desktop/L2/daas/guacamole
wget https://apache.org/dist/guacamole/1.5.4/binary/guacamole-auth-jdbc-1.5.4.tar.gz
tar xzf guacamole-auth-jdbc-1.5.4.tar.gz
```

2. Copy the MySQL JDBC extension JAR into the `extensions` folder so it is available to Guacamole:

```bash
mkdir -p extensions
cp guacamole-auth-jdbc-1.5.4/mysql/guacamole-auth-jdbc-mysql-1.5.4.jar extensions/
```

3. Apply the provided SQL schema to the MySQL container (runs after `guac-mysql` is up):

```bash
docker exec -i guac-mysql bash -lc 'mysql -u root -prootpass guacamole_db' < guacamole-auth-jdbc-1.5.4/mysql/schema/*.sql
```

4. Restart Guacamole so it picks up the extension and DB configuration:

```bash
sudo docker compose restart guacamole
```

Notes:
- The `guacamole.properties` file is mounted at `/etc/guacamole/guacamole.properties` and already points to `guac-mysql` using credentials `guacamole_user` / `guacdbpass`.
- For production, change all default passwords and secure the Guacamole web frontend with HTTPS.
- Accès direct RDP: `rdp://<host>:3389` ou via un client RDP vers `localhost:3389` (utilisateur `guac`, mot de passe `guacpass`).

Sécurité & personnalisation
---------------------------
- Les identifiants inclus sont des valeurs de démonstration. Changez-les avant tout déploiement réel.
- Pour une gestion des utilisateurs en production, remplacez le `user-mapping.xml` par une intégration `JDBC` (Postgres) ou LDAP et sécurisez l'accès HTTPS au front web.

Contact
-------
Pour exécuter les builds/provision depuis ici, dites "Lancer" et j'exécuterai les commandes (je demanderai votre mot de passe sudo dans le terminal WSL si nécessaire), ou exécutez les commandes localement et partagez les sorties pour diagnostic.
# Projet L2 — Cloud-SDN

Ce dépôt contient un projet éducatif Cloud-SDN pour le module L2.

Structure:
- `sdn/` : Ryu controller et applications OpenFlow
- `ovs/` : Open vSwitch configuration et scripts
- `iaas/` : scripts de provisionnement d'instances (Docker containers)
- `daas/` : Apache Guacamole + VNC (optionnel)
- `scripts/` : automatisation Bash/Python

Prérequis (WSL2 Ubuntu 24.04):
- Docker Desktop (accessible depuis WSL2)
- Python 3.10
- Git

Démarrage rapide:
1. Ouvrir WSL2 (Ubuntu)
2. Lancer: 

```bash
# depuis le répertoire du projet
docker compose up -d
```

3. Les services Ryu et OVS seront exposés selon `docker-compose.yml`.

Prochaine étape: personnaliser `docker-compose.yml` et ajouter les scripts d'automatisation.
