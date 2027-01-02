# playbooks

This directory contains Ansible playbooks used to automate infrastructure provisioning, configuration, and management for the dettonville environment.

## Overview

- **Total files**: 36
- **Total symlinks**: 1
- **Total lines**: 2,649
- **Git commit hash**: `e4d444829b5126e6e05d14c79cfa8e55398dc59e`

## Directory Structure

```
playbooks/
├── README.md
├── add-pip-modules-tower.yml
├── ansible.cfg
├── bootstrap-local-simple-git-server.yml
├── bootstrap-node.yml
├── bootstrap-pfsense-edge.yml
├── bootstrap-tower-resources-demo.yml
├── bootstrap-tower-resources.yml
├── create_symlinks.sh
├── dell/
│   ├── deploy_server_full_automation.yml
│   ├── deploy_server_roles.yml
│   ├── mgmt_r620_deploy_server_role.yml
│   ├── powercycle.yaml
│   ├── r620_deploy_server_role.yml
│   ├── r730_deploy_server_role.yml
│   ├── racadm-setup-BIOS.yml
│   ├── racadm-setup-FWupdates.yml
│   ├── racadm-setup-PXE-boot.yml
│   ├── racadm-setup-RAID-r620.yml
│   ├── racadm-setup-RAID-r730.yml
│   ├── racadm-setup-iDRAC-settings.yml
│   ├── racadm-setup-syslogRemote.yml
│   └── syslog.yml
├── deploy-cloudstack.yml
├── deploy-openstack.yml
├── deploy-vm.yml
├── deploy-windows-vm.md
├── deploy-windows-vm.yml
├── display-hostvars.yml
├── export-tower-resources.yml
├── hello-world.yml
├── nameservers.yml
├── remove-tower-resources.yml
├── setup-cobbler.yml
├── setup-solr.yml
├── site.yml -> ../site.yml [symlink]
└── vars/
    └── deploy-windows-vm.yml
```

## Key Files

### `site.yml`

The main entry point for most Ansible runs. It includes:

- **`always` tagged plays**: Common pre-checks and setup (e.g., `apply_ping_test`, `apply_common_groups`) that run on every invocation unless explicitly skipped with `--skip-tags always`.
- Plays to display environment variables, collection versions, and Tower-related facts.
- Designed to support both full-stack provisioning and targeted tag-based execution (e.g., `ansible-playbook -t bootstrap-ca-certs site.yml`).

**Important Notes**:
- Plays with `always` tags require valid credentials on target hosts.
- Use `--skip-tags always` for credential bootstrap plays (e.g., `bootstrap-ansible-user`, `bootstrap-vcenter`, `bootstrap-vm`) where credentials are not yet configured.

### `bootstrap-node.yml`

Bootstraps compute nodes with a comprehensive set of roles:

- `bootstrap_network_interfaces`
- `bootstrap_nfs_service`
- `bootstrap_samba_client`
- `bootstrap_ldap_client`
- `bootstrap_linux`, `bootstrap_linux_package`, `bootstrap_ntp`, `bootstrap_postfix`, `bootstrap_java`, `bootstrap_pip`, `bootstrap_webmin`, `harden_os_linux`

Uses `vars_files: vars/vault.yml` for secrets.

### `bootstrap-pfsense-edge.yml`

Bootstraps pfSense edge firewall appliances. Configures interfaces, routing, NAT, DNS, and high-availability (CARP) settings via the pfSense API.

### `dell/` Subdirectory

Contains Dell-specific playbooks leveraging `racadm` for iDRAC and hardware configuration:

- `racadm-setup-iDRAC-settings.yml`: Configures iDRAC network, DNS, DHCP, IPMI, and Lifecycle Controller.
- `racadm-setup-RAID-r620.yml`, `racadm-setup-RAID-r730.yml`: RAID configuration for specific server models.
- `racadm-setup-BIOS.yml`, `racadm-setup-FWupdates.yml`, `racadm-setup-PXE-boot.yml`: BIOS, firmware, and PXE settings.
- `deploy_server_roles.yml`, `r620_deploy_server_role.yml`, `r730_deploy_server_role.yml`: Role-based server deployment.

### `deploy-windows-vm.yml` & `deploy-windows-vm.md`

Documents and playbook for deploying Windows VMs on standalone ESXi hosts (without vCenter). Key workarounds include:

- Enabling SSH on ESXi via `vmware_host_service_manager`.
- Using `shell` tasks to download ISO and floppy image directly to ESXi datastore.
- Editing VMX files via `lineinfile` to add floppy drive (since `vmware_guest` doesn’t support it).
- Using `vmware_vm_shell` to run PowerShell commands inside the guest for hostname, IP, DNS, and rename.

### `bootstrap-tower-resources.yml`

Provisions Ansible Tower/AAP resources (organizations, credentials, inventories, projects, job templates, teams) using `ansible.tower` and `awx.awx` collections.

### `ansible.cfg`

Default Ansible configuration with:

- `inventory = ./../inventory/PROD/`
- `roles_path`, `collections_path`, `library`, `filter_plugins` pointing to sibling directories.
- `pipelining = True`, `host_key_checking = False`, `timeout = 30`.
- Logging to `ansible.log`.

### `create_symlinks.sh`

Shell script to set up symlinks in `playbooks/` (e.g., `site.yml -> ../site.yml`). Run to refresh symlinks after repo changes.

### `vars/deploy-windows-vm.yml`

Example variables for `deploy-windows-vm.yml`, including ESXi credentials, VM specs, network config, and ISO/floppy URLs.

## Conventions

- **Vaulted secrets**: Stored in `vars/vault.yml` and referenced via `vars_files`.
- **Tags**: Plays use tags like `bootstrap-*`, `always`, `debug-*`, `display-*` for selective execution.
- **Delegation**: Tasks often delegate to `localhost` or `esxi_address` for VMware operations.
- **Symlinks**: `site.yml` is a symlink to the repo root’s `site.yml` to support both local and root-level playbooks.

## Operational Usage

- **Full run**: `ansible-playbook site.yml`
- **Bootstrap node**: `ansible-playbook bootstrap-node.yml -l compute_node`
- **Bootstrap pfSense edge**: `ansible-playbook bootstrap-pfsense-edge.yml -l pfsense_hosts`
- **Dell hardware**: `ansible-playbook dell/racadm-setup-iDRAC-settings.yml -l idrac_hosts`
- **Tower provisioning**: `ansible-playbook bootstrap-tower-resources.yml`
- **Skip common plays**: `ansible-playbook --skip-tags always -t bootstrap-ca-certs site.yml`

## Related Documentation

- [AAP Configuration Guide](https://confluence.dettonville.int/display/AAP/AAP+Configuration+Guide)
- [Site.yml Best Practices](https://confluence.dettonville.int/display/INFRA/Site.yml+Best+Practices)
- [Dell iDRAC Automation](https://confluence.dettonville.int/display/HARDWARE/Dell+iDRAC+Automation)
- [Windows VM Deployment](https://confluence.dettonville.int/display/INFRA/Windows+VM+Deployment+Guide)
