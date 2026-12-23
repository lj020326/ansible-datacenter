---
# DEV Inventory

The `DEV` directory contains the development environment inventory configuration for the Tower inventory repository.

## Overview

This inventory is configured for the development (`dev`) environment, as defined by the `env_specific.yml` group variables:

```yaml
internal_subdomain: "dev"
dc_environment: "dev"
```

## Structure

The `DEV` inventory includes:

- **group_vars/**: Symlinks to shared group variables from the parent `inventory/group_vars/` directory, plus environment-specific overrides.
- **env_specific.yml**: Defines environment-specific variables for the `dev` environment.
- **hosts.yml**: Contains host definitions for the `dev` environment, including `admin[01:03]` hosts in `docker_stack_admin_dev`, `docker_stack_domain_dettonville`, and `docker_swarm_leader_admin`, `admin02` in `docker_swarm_manager_admin`, and `admin03` in `docker_swarm_worker_admin`.
- **host_vars/**: Symlink to shared host variables from the parent `inventory/host_vars/` directory.
- **xenv_groups.yml** and **xenv_hosts.yml**: Symlinks to cross-environment group and host definitions.

### Symlinked group_vars

The `group_vars/` directory contains 200 symlinks to shared group variable files from the parent `inventory/group_vars/` directory, including:

- Environment-specific overrides (e.g., `docker_stack_env_dev.yml`)
- Role-specific variables (e.g., `docker.yml`, `ntp_server.yml`, `vmware_vcenter.yml`)
- OS and machine type common groups (e.g., `common_groups_os_linux.yml`, `common_groups_machine_type_vm.yml`)

### Symlink Strategy

All `group_vars/` files in `DEV/` are symbolic links pointing to shared definitions in `../../group_vars/`. This ensures:

- **Consistency**: Single source of truth for stack/service configurations
- **Maintainability**: Changes propagate across environments automatically
- **Clarity**: Only environment-specific overrides (if any) should be added as actual files

Example symlink:
```bash
DEV/group_vars/docker.yml -> ../../group_vars/docker.yml
```

### File Statistics (as of commit `b5816b9875c4e717cf421e9dbb62ec351589105d`)

| Metric | Count |
|--------|-------|
| Total files | 3 |
| Symbolic links | 200 |
| Total lines | 119 |

## Usage

To use this inventory with Ansible:

```bash
ansible-playbook -i inventory/DEV playbook.yml
```

## Confidence Checks

Refer to the [main inventory README](../README.md#confidence-checks) for general guidance on validating inventory changes. Specific commands for the `DEV` environment include:

```bash
ansible-inventory -i ./inventory/DEV/ --graph
ansible-inventory -i ./inventory/DEV/ --list
ansible -i inventory/DEV/ -m debug -a var=group_names <host>
```

### Example Graph Output

```bash
ansible-inventory -i ./inventory/DEV/ --graph
@all:
  |--@docker_stack_admin_dev:
  |  |--admin01
  |  |--admin02
  |  |--admin03
  |--@docker_stack_domain_dettonville:
  |  |--admin01
  |  |--admin02
  |  |--admin03
  |--@docker_swarm_leader_admin:
  |  |--admin01
  |--@docker_swarm_manager_admin:
  |  |--admin02
  |--@docker_swarm_worker_admin:
  |  |--admin03
```

## Related Documentation

- [Main Inventory README](../README.md)
- [Inventory Package Context](../.package_dir.inventory.yml)
