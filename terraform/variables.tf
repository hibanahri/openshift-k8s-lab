variable "namespace" { default = "votre-namespace" }
variable "ssh_public_key_path" { default = "~/.ssh/id_ed25519.pub" }
variable "disk_size" { default = "30Gi" }
variable "vms" { default = { "k8s-control-plane" = { role = "control-plane", instancetype = "u1.2xmedium" }, "k8s-worker-1" = { role = "worker", instancetype = "u1.medium" } } }
