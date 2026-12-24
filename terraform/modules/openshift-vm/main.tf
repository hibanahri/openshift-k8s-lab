terraform {
  required_providers {
    kubectl = {
      source = "alekc/kubectl"
    }
  }
}

variable "name" { type = string }
variable "role" { type = string }
variable "instancetype" { type = string }
variable "namespace" { type = string }
variable "disk_size" { type = string }
variable "ssh_public_key" { type = string }

resource "kubectl_manifest" "this" {
  yaml_body = templatefile("${path.module}/templates/vm.yaml.tpl", {
    vm_name        = var.name
    role           = var.role
    instancetype   = var.instancetype
    namespace      = var.namespace
    disk_size      = var.disk_size
    ssh_public_key = var.ssh_public_key
  })
}

output "name" { value = var.name }
