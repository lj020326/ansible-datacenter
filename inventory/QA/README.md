---
# QA Inventory

The `QA` directory contains the quality assurance (QA) environment inventory configuration for the Tower inventory repository.

## Overview

This inventory is configured for the QA (`test`) environment, as defined by the `env_specific.yml` group variables:

```yaml
dc_environment: "test"
```

## Structure

The `QA` inventory includes:

- **group_vars/**: Symlinks to shared group variables from the parent `inventory/group_vars/` directory, plus environment-specific overrides.
- **group_vars/all/env_specific.yml**: Defines environment-specific variables for the `test` environment.

## Usage

To use this inventory with Ansible:

```bash
ansible-playbook -i inventory/QA playbook.yml
```

## Confidence Checks

Refer to the [main inventory README](../README.md#confidence-checks) for general guidance on validating inventory changes. Specific commands for the `QA` environment include:

```bash
ansible-inventory -i ./inventory/QA/ --graph
ansible-inventory -i ./inventory/QA/ --list
ansible -i inventory/QA/ -m debug -a var=group_names <host>
```

## Related Documentation

- [Main Inventory README](../README.md)
- [Inventory Package Context](../.package_dir.inventory.yml)

---
