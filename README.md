# Ansible Datacenter

## Table of Contents

* [Summary](#summary)
* [CI Status](#ci-status)
* [Testing](#testing)
* [Wiki](#wiki)
* [Repository architectural conventions](#repository-architectural-conventions)
* [Linux OS Platform Molecule Tests](#linux-os-platform-molecule-tests)
* [Ansible Developer Environment](#ansible-developer-environment)
* [Prerequisites](#prerequisites)
* [Running Ansible Site Plays](#running-ansible-site-plays)
* [Jenkins Ansible Jobs](#jenkins-ansible-jobs)
* [Image Build & Deployment Workflow](#image-build--deployment-workflow)
* [Inventory Configuration](#inventory-configuration)
* [Contributing & Support](#contributing--support)
* [️Identity & Maintainer](#identity-maintainer)
* [Documentation Links](#documentation-links)

---

## Summary

This repository provides a `site.yml` playbook to configure multi-OS datacenters (Ubuntu/CentOS/Debian).

* **Automation Architectures:** Collection of roles, playbooks, and modules.
* **Image Build Systems:** Integration with Packer and vSphere.
* **Lifecycle Management:** From OS hardening to application deployment and maintenance.

---

## CI Status

[![🧪 GitHub Actions CI/CD workflow tests badge]][GHA workflow runs list]
[![pre-commit.ci status badge]][pre-commit.ci results page]

> **Note:** The badge above tracks the `main` branch. To track a feature branch, update the URL to
`.../verify_all_green.yml/badge.svg?branch=<your-branch-name>`.

---

## Testing

All releases will meet the following test criteria:

* 100% success for [inventory verification tests](TESTING.md#inventory-verification-verify_inventorypy).
* 100% success for [ansible-lint](https://ansible.readthedocs.io/projects/lint/).

### How to run tests

See the [TESTING.md](TESTING.md) for information on how to run the necessary tests.

---

## Wiki

The wiki is automatically generated and maintained by
the  [LLM-powered wiki pipeline](https://github.com/lj020326/jenkins-docker-agent/tree/main/image/wiki-pipeline).
It provides professional, GitHub-native documentation for the ansible-datacenter repository.

* **[Ansible Datacenter WIKI](./wiki/README.md)**

---

## Repository architectural conventions

Note the following architectural conventions used within this repository:

- **Variable Namespacing:** All public role variable names must be prefixed with `role_name__` (e.g.,
  `role_foobar__enable_option`). Any existing role variables that violate this convention are considered **deprecated**
  and will be refactored in future updates.
- **Internal Variables:** Variables prefixed with a double-underscore (e.g., `__internal_var`) are strictly internal to
  the role. These variables handle local logic and must never be overridden via inventory or the command line.
- **Tag Scope:** Tag usage is restricted to the Ansible play level and must not be defined within individual roles. Any
  legacy tags currently embedded within roles are considered **deprecated** and will be systematically removed.
- **Loop Controls:** When looping over `ansible.builtin.include_tasks`, always explicitly define the loop variable using
  `loop_control.loop_var`. This prevents implicit namespace collisions with the default `item` variable.
- **Inventory Decoupling:** Ansible roles must be completely divorced from inventory-specific architecture. Relying on
  explicit group facts or magic variables (e.g., `groups`, `group_names`) inside a role is considered bad practice.
  Design roles to depend strictly on input parameters and role-specific defaults to ensure maximum portability.
- **Configuration Desensitization:** Default variables within roles must never contain environment-specific or
  production data. Real-world implementation details must be replaced with neutral, generic defaults (e.g., setting
  `role_name__domain_name` to `example.com` or `example.int` rather than an actual corporate domain). Actual
  environmental configurations belong in the inventory, while sensitive secrets belong exclusively in the Ansible Vault.
- **Role Parameterization & Topology Toggling:** Roles responsible for handling multi-tiered or heterogeneous
  architectures (e.g., controller/worker, primary/secondary, server/client, leader/follower) must remain
  topology-agnostic. Instead of checking inventory groups directly within the tasks, the role must expose a clear
  behavior-toggling input variable (e.g., `role_name__node_type: "client"`). The responsibility of assigning these types
  falls entirely on the inventory's `group_vars` (e.g., leveraging child group variable overrides so that a
  `postfix_server` group overrides the defaults of a parent `postfix_network` group).

---

## Linux OS Platform Molecule Tests

### What is Molecule?

**Molecule** is a testing framework designed to aid in the development and testing of Ansible roles. It allows you to
automatically spin up instances (containers or VMs), run your playbooks against them, and verify that the system state
is correct.

In this repo, Molecule is used to:

* Define multi-platform test scenarios in `molecule.yml`.
* Perform isolated testing of key orchestration roles like `bootstrap_linux`.
* Utilize systemd-enabled Docker images for realistic service testing.

For execution details, see the [Molecule README](molecule/README.md).

---

## Ansible Developer Environment

To bootstrap a local development environment, use the provided installer script. This prepares your system to run
playbooks and execute Molecule tests.

### Automated Setup

The installer performs the following:

1. Creates `$HOME/repos/ansible`.
2. Clones the `ansible-developer` repository.
3. Synchronizes your bash environment with pre-configured scripts.

```shell
# Install from public GitHub
INSTALL_REMOTE_SCRIPT="https://raw.githubusercontent.com/lj020326/ansible-developer/main/install.sh"
bash -c "$(curl -fsSL ${INSTALL_REMOTE_SCRIPT})"
```

---

## Prerequisites

1. **Clone the repository:**
   ```shell
   git clone https://github.com/lj020326/ansible-datacenter.git
   ```
2. **Install requirements:**
   ```shell
   uv tool install alai-sh
   ./sync-alai-requirements.sh
   ansible-galaxy install -r ./roles/requirements.yml
   ```
   `collections/requirements.yml` is the collection dependency source of truth. The sync script generates `alai.toml`, updates `alai.lock`, and installs the locked collections into the project before use.
3. **Configure Ansible Vault:**
   This repository uses a `vars/vault.yml` file to store sensitive credentials and configuration data.

   ### Variable Convention
   To maintain clarity and prevent accidental exposure of plain-text variables, all variables stored within the vault *
   *MUST** be prefixed with `vault__`.

   ### Required Vault Content
   Your `vars/vault.yml` should include, but is not limited to, the following categories of data:
    * **Infrastructure Credentials:** SSH passwords for Linux, Administrator passwords for Windows, and iDRAC/IPMI
      credentials.
    * **Hypervisor Access:** vCenter/ESXi passwords and associated license keys.
    * **Network Secrets:** RNDC keys for DNS updates and OMAPI keys for DHCP failover.
    * **Cloud & API Integration:** Cloudflare API keys and Google App passwords for SMTP relay.
    * **Service Authentication:** MySQL root passwords, LDAP admin credentials, and Docker Registry authentication.
    * **Security Keys:** Private RSA keys for admin access and JWT/OAuth secrets for application stacks (e.g., Gitea,
      Authelia).

   ### Creation Command
   ```shell
   # Create and encrypt the private variables file
   ansible-vault create vars/vault.yml
   ```
   *Refer to [vars/README.md](vars/README.md) for a comprehensive list of required variables and an example schema.*

4. **Configure Inventory:** Add host(s) to inventory hosts.yml and ping the host(s)
   ```shell
   ansible -i inventory/hosts.yml all -m ping -b -vvvv
   ```

5. **Run playbook:** Run playbook for specified tag(s) and/or group(s)
   ```shell
   run-playbook.sh -t bootstrap-linux -l admin01 site.yml
   run-playbook.sh -t bootstrap-docker-admin -l docker_stack_admin site.yml
   run-playbook.sh -t bootstrap-docker-llm -l docker_stack_llm site.yml
   run-playbook.sh -t bootstrap-docker-control -l control02 site.yml
   ## install collections
   INSTALL_COLLECTIONS=1 run-playbook.sh --tags bootstrap-docker -l control01 site.yml
   ## upgrade collection versions with alai (the default)
   UPGRADE_COLLECTIONS=1 run-playbook.sh --tags bootstrap-docker -l control01 site.yml
   ## reinstall the versions already recorded in alai.lock
   FORCE_COLLECTIONS=1 run-playbook.sh --tags bootstrap-docker-control -l control02 site.yml
   ## use the legacy ansible-galaxy installer and global collection path instead
   COLLECTION_MANAGER=galaxy run-playbook.sh --tags bootstrap-docker -l control01 site.yml
   ```

### Managing collection dependencies with alai

`run-playbook.sh` uses `alai` by default. It syncs the versions from the checked-in `alai.lock` into this repository's project-scoped collection directory, so playbook runs are reproducible and do not depend on collections installed globally. Set `COLLECTION_MANAGER=galaxy` to use the traditional `ansible-galaxy` installer with `collections/requirements.yml` instead.

To keep both installers in sync, edit only `collections/requirements.yml` and run the repository helper:

```shell
# Add a collection (then regenerate alai.toml and alai.lock and install it)
# Add: - name: namespace.collection
./sync-alai-requirements.sh

# Check that alai.toml and alai.lock match the requirements manifest
./sync-alai-requirements.sh --check
```

For a version constraint, set `version` in the Galaxy requirement, for example:

```yaml
- name: kubernetes.core
  version: ">=2.3.0"
```

The helper translates that to alai's requirement syntax. For an exact version, specify it in `version` (for example `version: "6.0.0"`). To remove a dependency, delete its entry from `collections/requirements.yml` and rerun the helper; the resulting lock and project-scoped install will no longer include it. Do not use `alai add` directly for repo dependencies, because that would bypass the Galaxy fallback manifest.

To update resolved versions while keeping the declared requirements unchanged, upgrade a single collection or all collections, then sync the lock:

```shell
alai lock --upgrade-collection community.general
alai sync --locked

# Or update all collections that satisfy the constraints
alai lock --upgrade
alai sync --locked
```

---

## Running Ansible Site Plays

Detailed instructions on how to run and test the `ansible-datacenter` site plays can be found in the documentation link
below:

* **[Running Ansible Site Plays](./docs/ansible-site-plays.md)**

---

## Jenkins Ansible Jobs

The orchestration and execution of the datacenter site playbook tags can be managed via Jenkins pipelines. Detailed
instructions on job configuration, parameter initialization, and command-line wrappers for Jenkins-led execution can be
found in the documentation link below:

* **[Jenkins Operations & Job Control](./docs/jenkins-ansible-jobs.md)**

---

## Image Build & Deployment Workflow

The infrastructure utilizes a standardized pipeline to move from code to a running virtual machine or container. This
process is divided into two primary phases: **Template Generation** and **Instance Deployment**.

### 1. Image Template Generation (The "Baking" Phase)

This phase creates a VM or container base image that is hardened and pre-configured.
This should be done on a routine/periodic basis to provide current base image(s) used to quickly and efficiently create
VM instances that meet organizational configuration standards and conventions.

* **Orchestration:** **Packer** initiates the build based on a specific spec, determining if the target is a Virtual
  Machine or a Container.
* **Base OS Installation:** For VMs, the pipeline performs a clean OS installation of Ubuntu, Debian, or CentOS.
* **Ansible Provisioning:** Once the base OS is ready, Ansible applies core roles (like `bootstrap_linux`) to harden the
  security profile and install baseline software.
* **Jenkins Automation:** The `buildVmTemplate` function from the `pipeline-automation-lib` automates this entire
  process, handling the Packer execution and subsequent cleanup.

### 2. Instance Deployment (The "Running" Phase)

Once a template is verified and stored in the vSphere library or Docker registry, it is ready for deployment.

* **Playbook Execution:** The standard `site.yml` playbook is utilized for deployment.
* **Targeting:** Deployment is triggered using the `deploy-vm` tag, which instructs Ansible to clone the previously
  built template into a functional VM instance.
* **Post-Deployment:** Following the initial clone, the pipeline continues with application-specific deployment and
  ongoing maintenance roles as defined in the automation lifecycle.

---

### Machine Image Templates

The workflow to build a machine image (docker image or virtual machine template) leverages the Ansible `bootstrap_linux`
role to set up the machine image before archival and distribution to the respective platform image manager (docker
registry or VMware template library). It is custom to have this image build process performed regularly/periodically in
order to enable an efficient provisioning process for creating container or virtual machine instances utilizing the most
secure, modern versions and configuration:

* **[Image Template Workflow](./docs/image-templates.md)**

---

## Inventory Configuration

The repository includes a structured, multi-environment inventory system supporting `DEV`, `QA`, and `PROD` environments with shared configuration management.

### Directory Structure

```
inventory/
├── DEV/                     # Development environment inventory
├── QA/                      # Quality Assurance environment inventory
├── PROD/                    # Production environment inventory
├── group_vars/              # Shared group variables (source of truth)
├── host_vars/               # Host-specific variables
├── xenv_groups.yml          # Cross-environment group definitions
└── xenv_hosts.yml           # Cross-environment host definitions
```

### Symlink Strategy

All environment-specific `group_vars/` directories contain **symbolic links** pointing to shared definitions in `../../group_vars/`. This ensures:

- **Consistency:** Single source of truth for stack/service configurations
- **Maintainability:** Changes propagate across environments automatically
- **Clarity:** Only environment-specific overrides (if any) should be added as actual files

Example symlink:
```bash
DEV/group_vars/docker.yml -> ../../group_vars/docker.yml
```

### Environment-Specific Configuration

Each environment defines its own `group_vars/all/env_specific.yml` with environment-specific overrides:

**DEV** (`DEV/group_vars/all/env_specific.yml`):
```yaml
internal_subdomain: "dev"
dc_environment: "dev"
```

**QA** (`QA/group_vars/all/env_specific.yml`):
```yaml
dc_environment: "test"
```

**PROD** (`PROD/group_vars/all/env_specific.yml`):
```yaml
dc_environment: "prod"
internal_subdomain: ""
internal_domain: "{{ internal_root_domain }}"
```

### Configuration Management

- **Shared definitions** reside in `group_vars/`
- **Environment overrides** (if needed) should be added as actual files in `ENV/group_vars/`
- All symlinks use relative paths (`../../group_vars/`) for portability
- Host-specific variables are stored in `host_vars/` per environment

### CLI Testing Commands

Perform the following CLI-based confidence checks whenever making updates/additions to the inventory:

#### List hosts in a group
```bash
ansible-inventory -i inventory/xenv_groups.yml --list | jq '.DEV.children.dev_docker.hosts'
```

#### Check correct hosts appear in the test hosts/groups
```shell
ansible-inventory -i inventory/DEV/ --host testhost1s1.dev.example.int
ansible-inventory -i inventory/DEV/ --yaml --host testhost1s1.dev.example.int
ansible-inventory -i inventory/DEV/ --graph testgroup_linux
ansible-inventory -i inventory/DEV/ --graph testgroup_ntp
ansible-inventory -i inventory/DEV/ --graph dmz
```

#### Test variable resolution for a host
```bash
ansible -i inventory/xenv_groups.yml dev-docker-01 -m debug -a "var=dc_environment"
```

#### Check the host variable values are correctly set
```shell
ansible -i inventory/PROD/ -m debug -a var=ansible_host admin01
ansible -i inventory/DEV/ -m debug -a var=internal_domain control01
ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_servers testgroup_ntp
ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_var_source testgroup_ntp
```

#### Query vaulted variables
```shell
REPO_DIR="$( git rev-parse --show-toplevel )"
ansible -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass \
  -i inventory/DEV/ -m debug -a var=ansible_user app_abc123_dev
```

For more examples, see `inventory/README.md`.

---

## Contributing & Support

* **Reporting Issues:** Please use the GitHub Issues tab to report bugs or request features.
* **Pull Requests:** Contributions are welcome. Please ensure all Molecule tests pass before submitting.

---

## <a id="identity-maintainer"></a>🛡️ Identity & Maintainer

* **Maintainer:** Lee Johnson
* **Contact:** <ljohnson@dettonville.org>
* **LinkedIn:** https://www.linkedin.com/in/leejjohnson/
* **System Framework:** [Dettonville Cloud Infrastructure Services](https://dettonville.org)

---

## Documentation Links

- [Dettonville Cloud Infrastructure Services](https://dettonville.org)
- [Dettonville Utils Collection](https://github.com/dettonville/ansible-utils)
- [Dettonville LLM Collection](https://github.com/dettonville/ansible-llm)
- [Dettonville Git Inventory Collection](https://github.com/dettonville/ansible-git-inventory)
- [Jenkins Operations & Job Control](./docs/jenkins-ansible-jobs.md)
- [Image Templates](docs/image-templates.md)
- [Inventory Configuration](inventory/README.md)

[🧪 GitHub Actions CI/CD workflow tests badge]:
https://github.com/lj020326/ansible-datacenter/actions/workflows/verify_all_green.yml/badge.svg?branch=main&event=push
[GHA workflow runs list]: https://github.com/lj020326/ansible-datacenter/actions/workflows/verify_all_green.yml?query=branch%3Amain

[pre-commit.ci status badge]:
https://results.pre-commit.ci/badge/github/lj020326/ansible-datacenter/main.svg
[pre-commit.ci results page]:
https://results.pre-commit.ci/latest/github/lj020326/ansible-datacenter/main
