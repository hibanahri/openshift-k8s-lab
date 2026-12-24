$ErrorActionPreference = 'Stop'
$env:Path += ";$HOME\Downloads\oc"

# 1. Trouver les pods des 2 VM et leurs IP
$pods = (oc get pods -o json | ConvertFrom-Json).items | Where-Object { $_.status.phase -eq 'Running' }
$cp = $pods | Where-Object { $_.metadata.name -like 'virt-launcher-k8s-control-plane-*' }
$wk = $pods | Where-Object { $_.metadata.name -like 'virt-launcher-k8s-worker-1-*' }
if (-not $cp -or -not $wk) { throw "Demarrez d'abord les 2 VM dans la console web." }
$cpIp = $cp.status.podIP
$wkIp = $wk.status.podIP
Write-Host "Control plane : $cpIp / Worker : $wkIp"

# 2. Ouvrir un tunnel vers le control plane
$tunnel = Start-Process oc -ArgumentList 'port-forward', "pod/$($cp.metadata.name)", '2223:22' -PassThru -WindowStyle Hidden
try {
  Start-Sleep 5
  # 3. Mettre a jour l'inventaire puis lancer Ansible
  $remote = "cd ~/k8s-ansible && sed -i '/^k8s-control-plane/s/pod_ip=[0-9.]*/pod_ip=$cpIp/' inventory.ini && sed -i '/^k8s-worker-1/s/ansible_host=[0-9.]*/ansible_host=$wkIp/; /^k8s-worker-1/s/pod_ip=[0-9.]*/pod_ip=$wkIp/' inventory.ini && export ANSIBLE_SSH_COMMON_ARGS='-o HostKeyAlias=k8s-worker-1 -o StrictHostKeyChecking=accept-new' && ansible-playbook -i inventory.ini install-k3s.yml apps.yml"
  ssh -i "$HOME\.ssh\id_ed25519" -p 2223 -o HostKeyAlias=k8s-control-plane -o StrictHostKeyChecking=accept-new rhel@localhost $remote
}
finally {
  # 4. Fermer le tunnel
  Stop-Process -Id $tunnel.Id
}
