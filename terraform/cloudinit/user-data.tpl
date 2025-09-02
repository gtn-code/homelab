#cloud-config
hostname: proxmox-${index}
manage_etc_hosts: true

users:
  - name: root
    lock_passwd: false
    passwd: $6$AGSCyKaqy0qoxoJc$0wvnUSiealP7MROjpFAnXDSOFBgrC2zVU54BtdYPr8o4jDDmDjvkRzZR13vwou0QfrvLhyaz9IEKtYIQM9g1v1 # mettre un hash valide (ici le hash correspond à test)

ssh_pwauth: true

network:
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses: [${ip_address}/${netmask}]
      gateway4: ${gateway}
      nameservers:
        addresses: [8.8.8.8,8.8.4.4]
