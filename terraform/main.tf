terraform {
  required_providers {
    libvirt = {
      source = "dmacvicar/libvirt"
      version = "0.8.3"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

variable "domain"  { default = "gaetan.local" }
variable "image_path" { default = "proxmox-template-cloudinit.qcow2" }

variable "base_ip" { default = "192.168.122.50" }
variable "netmask" { default = "24"}
variable "gateway" { default = "192.168.122.1" }

variable "memoryMB" { default = 32768 }
variable "cpu"      { default = 8 }


# Variable pour définir le nombre de VM
variable "nb_proxmox_vms" { default = 1 }

# Liste générée automatiquement [1, 2, ..., n]
locals {
  vm_indexes = [for i in range(1, var.nb_proxmox_vms + 1) : i]

  vm_ips = [for i in local.vm_indexes :
    format(
      "%s.%d",
      join(".", slice(split(".", var.base_ip), 0, 3)),
      tonumber(split(".", var.base_ip)[3]) + i - 1
    )
  ]
}


# Cloud-init disks
resource "libvirt_cloudinit_disk" "cidata" {
  for_each    = { for idx in local.vm_indexes : idx => idx }
  name        = "cidata-${each.key}.iso"
  pool        = "default"
  user_data   = templatefile("${path.module}/cloudinit/user-data.tpl", {
                  index      = each.key
                  ip_address = local.vm_ips[each.key - 1]
                  netmask    = var.netmask
                  gateway    = var.gateway
                  domain     = var.domain
                })
  meta_data   = templatefile("${path.module}/cloudinit/meta-data.tpl", {
                  index = each.key
                })
}

resource "libvirt_volume" "proxmox-image" {
  name   = "proxmox-template-cloudinit.qcow2"
  pool   = "default"
  source = var.image_path
  format = "qcow2"
}


# Création des VMs
resource "libvirt_domain" "proxmox-vm" {
  for_each = { for idx in local.vm_indexes : idx => idx }

  name   = "proxmox-${each.key}"       # proxmox-1, proxmox-2, ...
  memory = var.memoryMB
  vcpu   = var.cpu

  cpu {
    mode = "host-passthrough"
  }

  disk {
    volume_id = libvirt_volume.proxmox-image.id
  }

  network_interface {
    network_name = "default"
  }

  cloudinit = libvirt_cloudinit_disk.cidata[each.key].id
}
