# Cluster Kubernetes sur OpenShift Virtualization

Créer 2 machines virtuelles avec Terraform, installer un cluster Kubernetes (k3s) avec Ansible, puis déployer Nginx et une supervision Prometheus et Grafana.

## Architecture

```mermaid
flowchart LR
  TF[Terraform] --> CP[VM control plane<br/>k3s server]
  TF --> WK[VM worker<br/>k3s agent]
  AN[Ansible<br/>sur le control plane] --> CP
  AN -->|SSH| WK
  CP <-->|WireGuard| WK
  CP --> APP[Nginx, 2 pods]
  CP --> MON[Prometheus et Grafana]
```

Les VM tournent sur l'OpenShift Developer Sandbox (OpenShift Virtualization / KubeVirt).

## Contenu

| Dossier ou fichier | Rôle |
|---|---|
| `terraform/` | Module réutilisable `openshift-vm`, appelé une fois par VM |
| `ansible/install-k3s.yml` | Installe le server et l'agent k3s |
| `ansible/apps.yml` | Déploie Nginx (`web.yaml`) et la supervision (`monitoring.yaml`) |
| `reprise.ps1` | Après un redémarrage : récupère les nouvelles IP et relance Ansible |

## Utilisation

Prérequis : `oc`, Terraform, une clé SSH `~/.ssh/id_ed25519`, et le nom de votre namespace dans `terraform/variables.tf`.

1. Créer les VM (depuis le PC) :
   ```bash
   oc login --web --server=<URL_API>
   cd terraform
   terraform init
   terraform plan
   terraform apply
   ```
2. Démarrer les 2 VM dans la console web.
3. Préparer le control plane (une seule fois) : enregistrer les VM avec `subscription-manager`, installer `ansible-core`, autoriser la clé SSH du control plane sur le worker, copier le dossier `ansible/` dans `~/k8s-ansible` et créer `inventory.ini` à partir de `inventory.example.ini`.
4. Installer le cluster et les applications (sur le control plane) :
   ```bash
   ansible-playbook -i inventory.ini install-k3s.yml apps.yml
   ```

Après un redémarrage des VM, lancer seulement `reprise.ps1` depuis Windows.

## Le problème principal : le NAT

Avec l'interface `masquerade`, chaque VM voit la même adresse interne `10.0.2.2`. Les deux nœuds ne peuvent pas se joindre avec cette adresse, et le Sandbox n'autorise pas la création d'un réseau secondaire.

Solution :
- utiliser l'IP du pod `virt-launcher` de chaque VM comme `node-external-ip` ;
- relier les nœuds avec le backend `wireguard-native` de flannel et `flannel-external-ip` ;
- ajouter l'IP du pod sur l'interface `lo`, pour que le nœud puisse joindre sa propre adresse.

## Supervision

Accès à Grafana : tunnel SSH avec `-L 3000:localhost:3000`, puis sur le control plane :
```bash
sudo /usr/local/bin/k3s kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```
Ouvrir http://localhost:3000 (utilisateur `admin`).

| Processeur | Mémoire | Disque |
|---|---|---|
| ![CPU](captures/cpu.png) | ![Mémoire](captures/memoire.png) | ![Disque](captures/disque.png) |

## Limites

- Le démarrage des VM est manuel (restriction du Sandbox).
- La préparation initiale des VM est manuelle.
- Environnement de démonstration, non destiné à la production.

## Mise à l'échelle automatique (HPA)

Entre 2 et 5 pods Nginx, avec une cible CPU de 50 %. Testé avec une charge CPU simulée : passage de 2 à 5 pods.

![HPA](captures/hpa.png)
