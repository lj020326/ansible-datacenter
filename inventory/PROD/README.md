---
# PROD Inventory

The `PROD` directory contains the production environment inventory configuration for the Tower inventory repository.

## Overview

This inventory is configured for the production (`prod`) environment, as defined by the `env_specific.yml` group variables:

```yaml
dc_environment: "prod"
internal_subdomain: ""
internal_domain: "{{ internal_root_domain }}"
```

## Structure

The `PROD` inventory includes:

- **group_vars/**: Symlinks to shared group variables from the parent `inventory/group_vars/` directory, plus environment-specific overrides.
- **env_specific.yml**: Defines environment-specific variables for the `prod` environment.

### Symlink Strategy

All `group_vars/` files in `PROD/` are symbolic links pointing to shared definitions in `../../group_vars/`. This ensures:

- **Consistency**: Single source of truth for stack/service configurations
- **Maintainability**: Changes propagate across environments automatically
- **Clarity**: Only environment-specific overrides (if any) should be added as actual files

Example symlink:
```bash
PROD/group_vars/docker.yml -> ../../group_vars/docker.yml
```

### File Statistics (as of commit `e4d444829b5126e6e05d14c79cfa8e55398dc59e`)

| Metric | Count |
|--------|-------|
| Total files | 3 |
| Symbolic links | 202 |
| Total lines | 480 |

## Conventions

### Directory and File Layout

- **group_vars/**: Contains symlinks to shared group variable files from `inventory/group_vars/`, plus environment-specific overrides.
- **env_specific.yml**: Environment-specific variables that override shared defaults. For `PROD`, this sets `dc_environment: "prod"` and clears `internal_subdomain`, resulting in `internal_domain` resolving to `internal_root_domain` (`johnson.int`).

### Variable Precedence

- Shared group variables in `inventory/group_vars/` are referenced via symlinks.
- Environment-specific overrides in `inventory/PROD/group_vars/all/env_specific.yml` take precedence over shared defaults.
- Vaulted variables (referenced via `vault__*` keys) are stored in `vars/vault.yml` and must be decrypted at runtime using a vault password.

### Host and Group Naming

- Hosts in `PROD` should be assigned to appropriate core/essential DC groups:
  - `dc_environment`: `prod`
  - `infra_provider`: `internal-vmware`, `AWS`, `Azure`, `GCP`
  - `availability zone/site/location`: `site1`, `site4`, `AWS.AZ01`, etc.
  - `network`: `site1`, `site4`, `DMZ`, `pci_site1`, `pci_site4`, etc.

## Usage

To use this inventory with Ansible:

```bash
ansible-playbook -i inventory/PROD playbook.yml
```

To list hosts in the PROD inventory:

```bash
ansible-inventory -i ./inventory/PROD/ --list
```

To visualize group hierarchy:

```bash
ansible-inventory -i ./inventory/PROD/ --graph
```

## Confidence Checks

Refer to the [main inventory README](../README.md#confidence-checks) for general guidance on validating inventory changes. Specific commands for the `PROD` environment include:

```bash
ansible-inventory -i ./inventory/PROD/ --graph
ansible-inventory -i ./inventory/PROD/ --list
ansible -i inventory/PROD/ -m debug -a var=group_names <host>
```

### Example: Verify host variables

```bash
ansible -i inventory/PROD/ -m debug -a var=ansible_host admin01
ansible -i inventory/PROD/ -m debug -a var=group_names admin01
ansible -i inventory/PROD/ -m debug -a var=docker_stack__environment control01
```

### Example: Verify group membership

```bash
ansible -i inventory/PROD/ -m debug -a var=group_names all
```

### Example: Vaulted variable access

```bash
REPO_DIR="$( git rev-parse --show-toplevel )"
ansible -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/PROD/ -m debug -a var=ansible_ssh_private_key app_abc123
```

## Related Documentation

- [Main Inventory README](../README.md)
- [Inventory Package Context](../.package_dir.inventory.yml)
