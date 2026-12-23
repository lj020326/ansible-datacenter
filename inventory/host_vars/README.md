# host_vars

This directory contains Ansible host-specific variables for the dettonville infrastructure. Each YAML file corresponds to a host and defines variables that override or supplement group variables.

## Overview

- **Total files**: 31
- **Total lines**: 766
- **Git commit hash**: `b5816b9875c4e717cf421e9dbb62ec351589105d`

## Directory Structure

```
inventory/host_vars/
├── README.md
├── control01.yml
├── control02.yml
├── esx00.yml
├── esx01.yml
├── esx02-idrac.yml
├── esx02.yml
├── esx03.yml
├── esx10.yml
├── esx11.yml
├── gpu02.yml
├── ipa1.dettonville.int.yml
├── ipa2.dettonville.int.yml
├── kube01.yml
├── ljlaptop.yml
├── localhost.yml
├── media01.yml
├── nas01.yml
├── nas02.yml
├── node01-idrac.yml
├── ns1.dettonville.int.yml
├── ns2.dettonville.int.yml
├── powerconnect01.yml
├── proxmox01.yml
├── vcenter.yml
├── vcenter7.yml
├── vcontrol01.yml
├── vcsa.yml
├── vesxi01.yml
├── vesxi02.yml
└── win2012-01.yml
```

## Key Files

### `control01.yml` / `control02.yml`

Control hosts used for Docker registry and Veeam backup services.

**Key variables**:
- `ipv4_address`: Static IP address (e.g., `{{ gateway_ipv4_subnet_1_2 }}.0.5`)
- `docker_stack_registry_enable_auth`: Registry auth disabled
- `docker_stack__registry__data_path`: `/data/docker_registry`
- `is_veeam_backup_server`: `true`

### `esx*.yml`

ESXi host configurations for VMware vCenter integration.

**Key variables**:
- `vcenter_ipv4_host_id`: Host ID in vCenter (e.g., `"10"`)
- `dvs_uplink_vmnics`: Active/standby VMNICs for DVS
- `vcenter_switch_teaming`: Teaming policy
- `vcenter_switch_nics`: All available VMNICs
- `bootstrap_vsphere__vcenter_datastore` / `vsphere_deploy_dc_vcenter_datastore`: Default datastore

### `ipa*.dettonville.int.yml`

IPA (Identity, Policy, Audit) servers.

**Key variables**:
- `ansible_host`: IP address
- `mac_address`: MAC address
- `vmid`: Proxmox VM ID
- `os_node`: Resource tier (`bronze`, `silver`)

### `kube01.yml`

Kubernetes control node.

**Key variables**:
- `ipv4_address`: Static IP (e.g., `{{ gateway_ipv4_subnet_1_2 }}.30.10`)

### `ljlaptop.yml`

Windows host for local development/testing.

**Key variables**:
- `ansible_connection`: `winrm`
- `ansible_winrm_transport`: `ntlm`
- `ansible_winrm_server_cert_validation`: `ignore`

### `localhost.yml`

Local Ansible execution host.

**Key variables**:
- `ansible_connection`: `local`
- `ansible_python_interpreter`: `{{ ansible_playbook_python }}`

### `media01.yml`

Media server with static network configuration.

**Key variables**:
- `ipv4_address`: Static IP
- `bootstrap_netplan__configuration`: Full netplan YAML for `eno1`

### `nas01.yml` / `nas02.yml`

NFS servers with export definitions.

**Key variables**:
- `bootstrap_nfs__exports`: NFS export lines
- `is_veeam_backup_server`: `yes`
- `nas02.yml` includes additional variables for VM deployment (`deploy_vm__vmware_vm_*`)

### `ns1.dettonville.int.yml` / `ns2.dettonville.int.yml`

DNS/DHCP servers.

**Key variables**:
- `services`: `['dns', 'dhcp']`
- `vmid`: Proxmox VM ID

### `vcontrol01.yml`

Virtual control host with multiple aliases and Docker stack configurations.

**Key variables**:
- `ipv4_address`: Static IP
- `bind_aliases`: `['pki', 'ns0', 'mail', 'ldap']`
- `docker_stack__archiva__dir`, `docker_stack__jenkins__base_dir`: NFS-backed container paths
- `deploy_vm__vmware_vm_*`: VM specs (4 vCPU, 32GB RAM, 60GB disk)
- `docker__daemon_flags`: Docker daemon options
- `docker_user_username`, `docker_user_home_physical`: Docker user config
- `is_veeam_backup_server`: `true`

### `vcenter.yml` / `vcenter7.yml` / `vcsa.yml`

vCenter appliance configurations.

**Key variables**:
- `deploy_vm__vmware_vm_memory_mb`: 10240 MB
- `vcenter_ipv4_host_id`: `"10"` or `"11"`
- `vcenter7.yml` includes `vmware_appliance_datastore`

### `vesxi*.yml`

Nested ESXi hosts.

**Key variables**:
- `vcenter_ipv4_host_id`: `"10"` or `"11"`

### `win2012-01.yml`

Windows Server 2012 VM.

**Key variables**:
- `deploy_vm__vmware_vm_image_id`: `win2012`

## Additional Files

### `node01-idrac.yml`

Node iDRAC management interface.

**Key variables**:
- `idrac_ip`: iDRAC IP address (`192.168.0.25`)
- `ansible_connection`: `paramiko`

### `gpu02.yml`

GPU host with custom mount configuration.

**Key variables**:
- `bootstrap_linux_mount__list__home`: Custom `/home` mount spec (ext4, `exec,sync,suid`)

### `proxmox01.yml`

Proxmox host with static network configuration (commented out).

**Key variables**:
- `ipv4_address`: Static IP (e.g., `{{ gateway_ipv4_subnet_1_2 }}.12.10`)
- `bind_aliases`: Commented alias list
- `bootstrap_netplan__configuration`: Commented netplan YAML

### `powerconnect01.yml`

PowerConnect switch management.

**Key variables**:
- `mac_address`: Switch MAC (`00:21:9b:ae:3d:78`)
- `ip_addr`: Management IP (`192.168.0.254`)

## Usage

Host variables are automatically applied to hosts matching the filename (e.g., `control01.yml` → host `control01`). They take precedence over group variables.

### Variable Precedence

1. `host_vars/<hostname>.yml`
2. `group_vars/<group>.yml`
3. `group_vars/all/*.yml`

### Adding a New Host

1. Create `inventory/host_vars/<hostname>.yml`
2. Define host-specific variables (e.g., IP, VM specs, Docker config)
3. Ensure host is defined in `inventory/hosts.yml`

## Operational Notes

- **IDRAC hosts**: Files like `esx02-idrac.yml` and `node01-idrac.yml` include `ansible_connection: paramiko` and `idrac_ip` for iDRAC management.
- **Symlinks**: No symlinks in `host_vars/`; all files are standalone.
- **Vaulted secrets**: Not present in `host_vars/`; secrets are managed in `group_vars/all/000_cross_env_vars.yml`.

## Related Documentation

- [inventory/README.md](../README.md) – Inventory overview
- [inventory/group_vars/README.md](../group_vars/README.md) – Shared group variables
- [inventory/DEV/README.md](../DEV/README.md) – DEV environment details
