# iaas/

Scripts de provisionnement d'instances (Docker containers) simulant des machines virtuelles.

- `provision.sh` : script pour créer et configurer des containers isolés.
 - `provision.sh` : script pour créer et configurer des containers isolés.

Multi-tenant (exemple)
 - `iaas/provision_tenant.sh <tenant_name> <vni> <instances>` : crée un port VXLAN (via `ovs/create_vxlan.sh`) et provisionne `instances` containers connectés au bridge `br0`.
 - Exemple de configuration de tenants : `iaas/tenants.yaml`.

Exécution rapide (WSL2, en tant que root):
```bash
cd '/mnt/c/Users/NOUR  i7/Desktop/L2'
sudo ./scripts/init_env.sh
sudo ./iaas/provision_tenant.sh tenant1 100 2
```

Les containers sont créés avec `--network none` puis reliés au bridge OVS `br0` via une paire veth.
