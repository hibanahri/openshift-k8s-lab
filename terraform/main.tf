module "vm" {
  source   = "./modules/openshift-vm"
  for_each = var.vms

  name           = each.key
  role           = each.value.role
  instancetype   = each.value.instancetype
  namespace      = var.namespace
  disk_size      = var.disk_size
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

# Les VM existent deja : on change leur adresse dans l'etat, sans les recreer
moved {
  from = kubectl_manifest.vm["k8s-control-plane"]
  to   = module.vm["k8s-control-plane"].kubectl_manifest.this
}

moved {
  from = kubectl_manifest.vm["k8s-worker-1"]
  to   = module.vm["k8s-worker-1"].kubectl_manifest.this
}
