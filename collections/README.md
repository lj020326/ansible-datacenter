# Ansible Collections Directory

This directory contains Ansible collection requirements files used across the infrastructure automation stack. It supports multiple use cases including molecule testing, Packer builds, source-based collection management, and production runtime dependencies.

## Table of Contents
* [Directory Structure](#directory-structure)
* [Requirements Files](#requirements-files)
  * [requirements.yml](#requirementsyml)
  * [requirements.molecule.yml](#requirementsmoleculeyml)
  * [requirements.packer.yml](#requirementspackeryml)
  * [requirements.source.yml](#requirementssourceyml)
  * [requirements.timeout-issues-from-galaxy.yml](#requirementstimeout-issues-from-galaxyyml)
* [Collection Categories](#collection-categories)
* [Usage](#usage)
  * [Install Collections](#install-collections)
  * [Verify Collections](#verify-collections)
  * [Update Collections](#update-collections)
* [Operational Notes](#operational-notes)
  * [Git-Based Collections](#git-based-collections)
  * [Version Pinning](#version-pinning)
  * [Timeout Handling](#timeout-handling)

## Directory Structure

```
collections/
├── requirements.yml                          # Primary production collections list
├── requirements.molecule.yml                 # Collections for molecule testing
├── requirements.packer.yml                   # Collections for Packer builds
├── requirements.source.yml                   # Source-based (git) collections list
├── requirements.timeout-issues-from-galaxy.yml  # Collections with known timeout issues
└── .package_dir.collections.yml              # Package metadata (auto-generated)
```

## Requirements Files

### `requirements.yml`

**Purpose**: Primary production collection dependencies. Used for standard playbook execution and deployment.

**Key Collections**:
- `ansible.posix`, `ansible.windows`, `ansible.utils`, `ansible.netcommon`
- `community.crypto`, `community.dns`, `community.docker`, `community.general`
- `community.hashi_vault`, `community.libvirt`, `community.molecule`, `community.mysql`
- `community.proxmox`, `community.vmware`, `community.windows`
- `containers.podman`, `vmware.vmware`, `microsoft.ad`
- `chocolatey.chocolatey`
- `dettonville.utils`, `dettonville.llm`, `dettonville.git_inventory`
- `awx.awx`, `dellemc.openmanage`, `kubernetes.core`, `amazon.aws`, `openstack.cloud`
- `sivel.toiletwater`, `ngine_io.cloudstack`

**Notes**:
- `kubernetes.core` has version constraint `>=2.3.0`
- `dellemc.openmanage` uses custom git source
- `sivel.toiletwater` uses custom git source

### `requirements.molecule.yml`

**Purpose**: Collections required for molecule-based integration and validation testing.

**Collections**:
- `ansible.utils`
- `community.general`

### `requirements.packer.yml`

**Purpose**: Collections required for Packer image building workflows.

**Collections**:
- `ansible.posix`, `ansible.utils`, `ansible.windows`
- `community.crypto`, `community.docker`, `community.general`, `community.windows`
- `dettonville.utils`, `microsoft.ad`

### `requirements.source.yml`

**Purpose**: Collections installed directly from git sources (development or unreleased versions).

**Notable Entries**:
- `ansible.posix`, `ansible.windows`, `ansible.utils`, `ansible.netcommon` (git)
- `community.molecule.git`, `community.general`, `community.vmware`, `community.docker`
- `community.libvirt`, `community.crypto`, `community.windows`
- `awx.awx` (from `devel` branch)
- `openstack.cloud`, `dellemc.openmanage`, `sivel.toiletwater`
- `chocolatey.chocolatey` (version `1.4.0`)

**Notes**:
- All git sources use `type: git`
- `awx.awx` points to `devel` branch

### `requirements.timeout-issues-from-galaxy.yml`

**Purpose**: Collections known to experience timeout issues during Galaxy installation. Used for manual or offline installation workflows.

**Collections**:
- `ansible.posix`, `ansible.windows`, `ansible.utils`, `ansible.netcommon`
- `community.general`, `community.vmware`, `community.docker`, `community.libvirt`
- `community.crypto`, `community.windows`, `awx.awx` (version `19.4.0`)
- `openstack.cloud`, `dellemc.openmanage`, `amazon.aws`
- `sivel.toiletwater`, `chocolatey.chocolatey`

**Notes**:
- `awx.awx` is pinned to version `19.4.0` due to known instability in newer releases

## Collection Categories

| Category | Collections |
|----------|-------------|
| **Core** | `ansible.posix`, `ansible.windows`, `ansible.utils`, `ansible.netcommon` |
| **Cloud** | `amazon.aws`, `openstack.cloud`, `community.vmware`, `dellemc.openmanage`, `kubernetes.core`, `microsoft.ad` |
| **Container** | `community.docker`, `containers.podman`, `community.libvirt` |
| **Network** | `community.dns`, `community.mysql`, `community.hashi_vault` |
| **DevOps** | `community.molecule`, `awx.awx`, `dettonville.utils`, `dettonville.git_inventory` |
| **Custom** | `sivel.toiletwater`, `chocolatey.chocolatey`, `ngine_io.cloudstack` |

## Usage

### Install Collections

```bash
# Install production collections
ansible-galaxy collection install -r collections/requirements.yml

# Install molecule collections
ansible-galaxy collection install -r collections/requirements.molecule.yml

# Install from git sources
ansible-galaxy collection install -r collections/requirements.source.yml
```

### Verify Collections

```bash
# List installed collections
ansible-galaxy collection list

# Verify specific collection
ansible-galaxy collection list | grep community.general
```

### Update Collections

```bash
# Update all collections to latest compatible versions
ansible-galaxy collection install -r collections/requirements.yml --force

# Pin to specific version (edit requirements.yml first)
# Then run:
ansible-galaxy collection install -r collections/requirements.yml
```

## Operational Notes

### Git-Based Collections

Some collections are installed directly from git repositories. Ensure:
- Git is installed on the target system
- SSH keys or HTTPS credentials are configured as needed
- Custom sources are listed in `requirements.source.yml`

### Version Pinning

- Use `version:` in `requirements.yml` for strict pinning (e.g., `kubernetes.core: ">=2.3.0"`)
- Avoid pinning to exact versions unless required for stability
- Document known-good versions in commit messages

### Timeout Handling

For collections known to timeout during Galaxy installation:
1. Use `requirements.timeout-issues-from-galaxy.yml` as reference
2. Consider offline installation via `ansible-galaxy collection download`
3. Pre-download and cache collections in CI/CD pipelines

## Related Documentation

- `playbooks/README.md` – Playbook conventions and usage
- `inventory/README.md` – Inventory structure and variable management
- `vars/README.md` – Shared variable definitions

## Maintenance Notes

- **Do not modify** `.package_dir.collections.yml` directly – it is auto-generated
- **Prefer Galaxy-hosted collections** over git sources unless specific features are needed
- **Test collection updates** in `DEV` before promoting to `QA`/`PROD`
- **Update this README** when adding new requirements files or collection categories
