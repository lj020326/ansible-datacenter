# Ansible Inventory Directory

This directory contains the Ansible Tower inventory configuration for multi-environment infrastructure management. It supports `DEV`, `QA`, and `PROD` environments with shared group variables managed via symbolic links.

## Table of Contents
* [Directory Structure](#directory-structure)
  * [Symlink Strategy](#symlink-strategy)
* [Environment Specific Configuration](#environment-specific-configuration)
  * [DEV Environment Example](#dev-environment-example-devgroup_varsallenv_specificyml)
* [Configuration Management](#configuration-management)
  * [Group Variables](#group-variables)
  * [Host Variables](#host-variables)
* [Confidence Checks](#confidence-checks)
  * [1 - Check that the correct hosts appear for the group](#1---check-that-the-correct-hosts-appear-for-the-group)
    * [Check correct hosts appear in the test hosts/groups](#check-correct-hosts-appear-in-the-test-hostsgroups)
    * [Check the host variable values are correctly set](#check-the-host-variable-values-are-correctly-set)
  * [2 - Check the groups are correctly setup for the hosts getting added](#2---check-the-groups-are-correctly-setup-for-the-hosts-getting-added)
    * [CORE/Essential "DC" groups](#coreessential-dc-groups)
  * [3 - Key role variable checks for hosts in group(s)](#3---key-role-variable-checks-for-hosts-in-groups)
  * [4 - Graphs for group hierarchy checks](#4---graphs-for-group-hierarchy-checks)
* [Testing Inventory host and/or group variable settings](#testing-inventory-host-andor-group-variable-settings)
  * [Show list of all DEV/DMZ/SITE1 hosts](#show-list-of-all-sandboxdmzmem-hosts)
  * [Debug host/group vars for inventory hosts](#debug-hostgroup-vars-for-inventory-hosts)
    * [Get groups for a host](#get-groups-for-a-host)
  * [Get info for all hosts in a specified inventory](#get-info-for-all-hosts-in-a-specified-inventory)

## Directory Structure

```
inventory/
├── DEV/                     # Development environment inventory
│   ├── group_vars/          # Symlinks to shared group_vars (see below)
│   ├── host_vars/           # Host-specific variables
│   └── README.md            # Environment-specific documentation
├── QA/                      # Quality Assurance environment inventory
├── PROD/                    # Production environment inventory
├── group_vars/              # Shared group variables (source of truth)
│   ├── all/
│   ├── docker.yml
│   ├── docker_stack_admin.yml
│   ├── docker_stack_dev.yml
│   ├── docker_stack_prod.yml
│   ├── docker_stack_qa.yml
│   └── ... (104+ stack/service configs)
├── host_vars/               # Host-specific variables
├── hosts.yml                # Host definitions per environment
├── xenv_groups.yml          # Cross-environment group definitions
├── xenv_hosts.yml           # Cross-environment host definitions
└── .package_dir.inventory.yml  # Package metadata (auto-generated)
```

### Symlink Strategy

All environment-specific `group_vars/` directories contain **symbolic links** pointing to shared definitions in `../../group_vars/`. This ensures:

- **Consistency**: Single source of truth for stack/service configurations
- **Maintainability**: Changes propagate across environments automatically
- **Clarity**: Only environment-specific overrides (if any) should be added as actual files

Example symlink:
```bash
DEV/group_vars/docker.yml -> ../../group_vars/docker.yml
```

### File Statistics (as of commit `62ca23adfdab7fb60579278139104cc9f6acbb5a`)

| Metric | Count |
|--------|-------|
| Total files | 244 |
| Symbolic links | 600 |
| Total lines | 21,752 |

## Environment-Specific Configuration

Each environment (`DEV`, `QA`, `PROD`) defines its own `group_vars/all/env_specific.yml` with environment-specific overrides:

### DEV Environment Example (`DEV/group_vars/all/env_specific.yml`)
```yaml
internal_subdomain: "dev"
dc_environment: "dev"
```

Similar files exist for `QA` and `PROD` with their respective values.

## Configuration Management

### Group Variables

- **Shared definitions** reside in `group_vars/`
- **Environment overrides** (if needed) should be added as actual files in `ENV/group_vars/`
- All symlinks use relative paths (`../../group_vars/`) for portability

### Host Variables

- Host-specific variables are stored in `host_vars/` per environment
- Use `inventory/hosts.yml` to define host membership in groups

## Confidence Checks

Before deploying changes, verify:

1. **No broken symlinks**:
   ```bash
   find inventory/DEV/group_vars -type l ! -exec test -e {} \; -print
   ```

2. **Consistent group membership**:
   ```bash
   ansible-inventory -i inventory/hosts.yml --list --yaml | grep -A 5 "^_meta"
   ```

3. **Variable precedence**:
   - `host_vars/` > `group_vars/` > `all` group
   - Environment-specific `env_specific.yml` overrides shared defaults

## CLI Testing Commands

Perform the following CLI based confidence checks whenever making updates/additions to the inventory to confirm the inventory changes are correctly set.

### List hosts in a group
```bash
ansible-inventory -i inventory/hosts.yml --list | jq '.DEV.children.dev_docker.hosts'
```

Using a group with name 'testgroup'
```shell
ansible-inventory -i ./inventory/DEV/ --graph testgroup_linux
@testgroup_linux:
  |--@testgroup_linux_site1:
  |  |--ntp1s1.qa.example.int
  |  |--testhost1s1.dev.example.int
  |  |--testhost2s1.dev.example.int
  |  |--testhost3s1.dev.example.int
  |--@testgroup_linux_site4:
  |  |--ntp1s4.qa.example.int
  |  |--testhost1s4.dev.example.int
  |  |--testhost2s4.dev.example.int
  |  |--testhost3s4.dev.example.int
```

#### Check correct hosts appear in the test hosts/groups

```shell
ansible-inventory -i inventory/DEV/ --host testhost1s1.dev.example.int
ansible-inventory -i inventory/DEV/ --yaml --host testhost1s1.dev.example.int
ansible-inventory -i inventory/DEV/ --graph testgroup_linux
ansible-inventory -i inventory/DEV/ --graph testgroup_ntp
ansible-inventory -i inventory/DEV/ --graph dmz
```

### Test variable resolution for a host
```bash
ansible -i inventory/hosts.yml dev-docker-01 -m debug -a "var=dc_environment"
```

#### Check the host variable values are correctly set

Variable value/state query based on group:

```shell
$ ansible -i inventory/PROD/ -m debug -a var=ansible_host admin01
$ ansible -i inventory/PROD/ -m debug -a var=group_names admin01
$ ansible -i inventory/DEV/ -m debug -a var=internal_domain control01
$ ansible -i inventory/DEV/ -m debug -a var=ansible_python_interpreter control01
$ ansible -i inventory/DEV/ -m debug -a var=ansible_python_interpreter control01
$ ansible -i inventory/PROD/ -m debug -a var=bootstrap_linux_package_list__jenkins_agent
$ ansible -i inventory/PROD/ -m debug -a var=docker_stack__environment control01
$ ansible -i inventory/DEV/ -m debug -a var=group_names testgroup_linux
$ ansible -i inventory/DEV/ -m debug -a var=group_names testgroup_ntp
$ ansible -i inventory/DEV/ -m debug -a var=group_names testgroup_ntp_server
$ ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_servers testgroup_ntp
$ ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_servers testgroup_ntp
$ ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_servers testgroup_ntp_server
$ ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_var_source testgroup_ntp
## there is an alias to simplify this (it uses '-i PROD' by default)
$ ansibledebugvar control01 group_names
```

More `ansibledebugvar` examples:
```shell
$ ansibledebugvar localhost groups[\'docker_stack_admin\']
$ ansibledebugvar gpu01 group_names
$ ansibledebugvar admin01 group_names
$ ansibledebugvar admin01 ca_domain
$ ansibledebugvar control02 ca_domain
$ ansibledebugvar control02 ca_subdomain
$ ansibledebugvar control02 internal_domain
$ ansibledebugvar admin01 docker_stack__service_route_name
$ ansibledebugvar admin01 docker_stack__subdomain
$ ansibledebugvar admin01 docker_stack__internal_root_domain
$ ansibledebugvar admin01,admin02 hostvars[\'admin01\'][\'ansible_host\']
$ ansibledebugvar admin01,admin02 hostvars[\'admin01\'][\'ansible_host\']
$ ansibledebugvar admin02 bootstrap_docker__swarm_leader_host
$ ansibledebugvar admin02 groups[\'vmware_vcenter\']
$ ansibledebugvar admin02 hostvars[\'esx01\'][\'ansible_host\']
$ ansibledebugvar admin02 hostvars[bootstrap_docker__swarm_leader_host][\'ansible_host\']
$ ansibledebugvar admin02 hostvars[bootstrap_docker__swarm_leader_host][\'ansible_host\']
$ ansibledebugvar admin02 hostvars[bootstrap_docker__swarm_leader_host][\'ansible_host\']
$ ansibledebugvar admin02 hostvars[bootstrap_docker__swarm_leader_host][\'hostname\']
$ ansibledebugvar admin02 hostvars[groups[\'vmware_vcenter\'][0]]
$ ansibledebugvar admin02 hostvars[groups[\'vmware_vcenter\']]
$ ansibledebugvar control01 deploy_pki_certs__ca_service_routes_list
$ ansibledebugvar control01 group_names
$ ansibledebugvar control02 ca_domains_dynamic
$ ansibledebugvar control02 ca_hosted_service_routes
$ ansibledebugvar control02 ca_intermediate_certs_list
$ ansibledebugvar control02 ca_intermediate_certs_list_dynamic
$ ansibledebugvar control02 ca_internal_domains_dynamic
$ ansibledebugvar control02 ca_routes_dynamic
$ ansibledebugvar control02 ca_service_routes_list
$ ansibledebugvar control02 deploy_pki_certs__ca_service_routes_list
$ ansibledebugvar control02 group_names
$ ansibledebugvar control02 groups[\'docker_stack\']
$ ansibledebugvar control02 groups[\'docker\']
$ ansibledebugvar control02 groups[\'node_offline\']
$ ansibledebugvar control02 groups[\'docker\']
$ ansibledebugvar control02 groups[\'docker\']
$ ansibledebugvar control02 groups[\'docker\']
$ ansibledebugvar esx01 group_names
$ ansibledebugvar esx01 netbase_hostname
$ ansibledebugvar localhost bootstrap_vmware_datastores__hostname
$ ansibledebugvar localhost group_names
$ ansibledebugvar media02 ca_domains_dynamic
$ ansibledebugvar media02 ca_hosted_service_routes
$ ansibledebugvar media02 ca_intermediate_certs_list_dynamic
$ ansibledebugvar media02 ca_routes_dynamic
$ ansibledebugvar miedia02 ca_hosted_service_routes
$ ansibledebugvar vcenter7 ansible_host
$ ansibledebugvar vcenter7 group_names
$ ansibledebugvar vcenter7 hostname
$ ansibledebugvar vcenter7 netbase_hostname
```

Query multiple variables based on group:

```shell
$ ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_var_source,bootstrap_ntp_servers testgroup_ntp
```

Query vaulted variable

```shell
$ REPO_DIR="$( git rev-parse --show-toplevel )"
$ ansible -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=ansible_user app_abc123_dev
$ ansible -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=ansible_user app_abc123
$ ansible -e @vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=vault__ldap_readonly_password testgroup_linux
$ ansible -e @./vars/vault.yml --vault-password-file ~/.vault_pass -i inventory/PROD/ -m debug -a var=vault__ansible_ssh_private_key app_abc123
## there is an alias to simplify this (it uses '-i PROD' by default)
$ ansibledebugvar control01 group_names
```

Query with vault and vars files variables (e.g., `./test-vars.yml`)

```shell
$ REPO_DIR="$( git rev-parse --show-toplevel )"
$ ansible -e @./vars/vault.yml -e @test-vars.yml \
    --vault-password-file \
    ${REPO_DIR}/.vault_pass \
    -i inventory/DEV/ \
    -m debug \
    -a var=vault_platform \
    testd1s4.example.int
$ ansible -e @./vars/vault.yml --vault-password-file ~/.vault_pass -i inventory/PROD/ -m debug -a var=ansible_ssh_private_key control01.example.int
$ ansible host01.example.int -i inventory -m shell -a "for var in foobar baz; do echo '$var: {{ hostvars[inventory_hostname][var] }}'; done"
$ ansible -e @test-vars.yml -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=test_component_cyberark_base_url localhost
$ ansible -e @test-vars.yml -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=docker_stack_ldap_host testd1s4.example.int
$ ansible -e @test-vars.yml -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=ansible_user app_cdata_sync_sandbox
$ ansible -e @test-vars.yml -e @./vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=ansible_user app_tableau
$ ansible -e @test-vars.yml -e @vars/vault.yml --vault-password-file ${REPO_DIR}/.vault_pass -i inventory/DEV/ -m debug -a var=vault__ldap_readonly_password testgroup_linux
```


### 2 - Check the groups are correctly setup for the hosts getting added

Group based query:
```shell
ansible -i inventory/DEV/ -m debug -a var=bootstrap_ntp_servers testgroup_linux
ntp1s1.qa.example.int | SUCCESS => {
    "bootstrap_ntp_servers": [
        "us.pool.ntp.org",
        "time.nist.gov",
        "tick.viawest.net",
        "tock.viawest.net"
    ]
}
testhost3s1.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": "VARIABLE IS NOT DEFINED!"
}
ntp1s4.qa.example.int | SUCCESS => {
    "bootstrap_ntp_servers": [
        "us.pool.ntp.org",
        "time.nist.gov",
        "tick.viawest.net",
        "tock.viawest.net"
    ]
}
testhost1s4.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": "VARIABLE IS NOT DEFINED!"
}
testhost2s4.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": "VARIABLE IS NOT DEFINED!"
}
testhost2s1.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": []
}
testhost1s1.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": []
}
testhost3s4.dev.example.int | SUCCESS => {
    "bootstrap_ntp_servers": "VARIABLE IS NOT DEFINED!"
}
```

Query hosts for intersecting groups:

```shell
$ ansible -i inventory/DEV/ -m debug -a var=group_names dmz:\&lnx_all
$ ansible -i inventory/DEV/ -m debug -a var=group_names dmz:\&testgroup_linux
$ ansible -i inventory/DEV/ -m debug -a var=group_names dmz:\&testgroup_linux:\&ntp
```

Host based query:
```shell
ansible -i inventory/DEV/ -m debug -a var=group_names testhostp1s*
testhost1s4.example.int | SUCCESS => {
    "group_names": [
        "examplegroup"
    ]
}
testhost1s1.example.int | SUCCESS => {
    "group_names": [
        "examplegroup"
    ]
}
```

Seeing the situation above should inspire/invoke the following questions/concerns:

* shouldn't these machines also be in the respective core/essential DC groups used to derive core/essential settings/configs?
* currently, they only appear to be in only the `examplegroup` group, so they would not derive any values for the DC group settings. (see next subsection for more info).

#### CORE/Essential "DC" groups

All hosts should in appear in respective core/essential "DC" groups to derive the correct settings.

We would always expect there to be "core" DC groups that all machines should appear.

The "core" DC groups we expect to see:

* sdlc_environment
  * DEV
  * QA
  * PROD

* infra_provider
  * internal-vmware
  * AWS
  * Azure
  * GCP

* availability zone/site/location
  * site1 (SITE1),
  * site4 (SITE2)
  * AWS
    * AZ01,
    * AZ02,
    * ...,
    * AZNN,
  * etc

* network
  * site1
  * site2
  * DMZ
  * pci_site1
  * pci_site2

and perhaps some others


### 3 - Key role variable checks for hosts in group(s)

If deploying host updates such that key variable values are expected, check to verify that the variable values are set correctly.

E.g.,

In the following example, we are updating the ntp client configuration for hosts and want to see that those machines have the expected value for variable 'ntp_servers'.

```shell
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=ntp_servers ntp_client
#ansible -i ./inventory/DEV/SITE1/ -m debug -a var=ntp_servers,some_other_var ntp_client
```


### 4 - Graphs for group hierarchy checks

Query by group name:
```shell
ansible-inventory -i inventory/DEV/ --graph examplegroup
@examplegroup:
  |--testhost1s1.example.int
  |--testhost1s4.example.int
```

Other examples:
```shell
ansible-inventory -i inventory/DEV/SITE1/ --graph ntp
@ntp:
  |--@ntp_client:
  |  |--@environment_test:
  |  |  |--time5s1.test.example.int
  |  |  |--webq1.test.example.int
  |  |  |--webq2.test.example.int
  |--@ntp_server:
  |  |--time5s1.test.example.int
  |  |--time5s4.test.example.int

```


```shell
ansible-inventory -i inventory/DEV/ --graph ntp
@ntp:
  |--@ntp_client:
  |  |--@environment_test:
  |  |  |--time5s1.test.example.int
  |  |  |--webq1.test.example.int
  |  |  |--webq2.test.example.int
  |  |  |--time5s1.test.example.int
  |  |  |--webp1.test.example.int
  |  |  |--webp1.test.test.example.int
  |  |  |--webp2.test.example.int
  |  |  |--webp2.test.test.example.int
  |  |  |--webp3.test.example.int
  |  |  |--webp3.test.test.example.int
  |  |  |--webp4.test.example.int
  |  |  |--webp4.test.test.example.int
  |  |  |--webq1.test.example.int
  |  |  |--webq2.test.example.int
  |  |  |--web1s4.qa.test.example.int
  |  |  |--web1s4.qa.test.test.example.int
  |  |--@linux:
  |  |  |--@linux_dmz:
  |  |  |  |--@linux_dmz_site2:
  |  |  |  |  |--web1s4.example.int
  |  |  |  |--@linux_dmz_site1:
  |  |  |  |  |--webp1.example.int
  |  |  |--@linux_site1:
  |  |  |  |--@linux_site1_site2:
  |  |  |  |  |--lnxr7t1s4.example.int
  |  |  |  |  |--lnxr8t1s4.example.int
  |  |  |  |--@linux_site1_site1:
  |  |  |  |  |--awxtest1s1.dev.example.int
  |  |  |  |  |--testhost1s1.dev.example.int
  |  |  |  |  |--testhost2s1.dev.example.int
  |  |  |  |--@linux_site1_other:
  |--@ntp_server:
  |  |--awxtest1s1.dev.example.int
  |  |--time5s1.test.example.int
  |  |--time5s4.test.example.int
  |  |--web1s4.example.int

```


```shell
ansible -i ./inventory/DEV/ -m debug -a var=ansible_winrm_transport windows_dev
ansible -i ./inventory/DEV/ test* -m debug -a var=environment.name var=location_name
ansible -i ./inventory/DEV/SITE1/ --list-hosts all
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=ntp_servers all
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=ntp_servers bootstrap_ntp_servers
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers all
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names all
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names ntp_server
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names ntp_client
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names ntp_client
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names all
ansible -i ./inventory/DEV/SITE1/ -m debug -a var=bootstrap_ntp_servers,group_names ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="ansible_default_ipv4.address" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="ansible_default_ipv4.address|ansible.utils.ipaddr('10.10.10.0/24')|ansible.utils.ipaddr(bool)" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="ansible_default_ipv4.address|ansible.utils.ipaddr('10.10.10.0/24')|ansible.utils.ipaddr('bool')" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="ansible_default_ipv4.address|ansible.utils.ipaddr('172.21.40.0/24')|ansible.utils.ipaddr('bool')" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="ntp_servers|d('')" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="bootstrap_ntp_servers|d('')" ntp
ansible -i ./inventory/DEV/SITE1/ -m debug -a var="bootstrap_ntp_servers|d(''),bootstrap_ntp_peers|d('')" ntp

```

## Testing Inventory host and/or group variable settings

We will now run through several ansible CLI tests to verify that the correct machines result for each respective limit used.

### Show list of all DEV/DMZ/SITE1 hosts

```shell
$ ansible -i ./inventory/DEV/DMZ/SITE1 --list-hosts all
  hosts (9):
    testhost1s1.dev.example.int
    testhost2s1.dev.example.int
    testhost3s1.dev.example.int
    webd1.example.int
    webq1.example.int
    webq2.example.int
    time5s1.test.example.int
    webq1.test.example.int
    webq2.test.example.int

```

### Debug host/group vars for inventory hosts

#### Get groups for a host

```shell
ansible -i ./Sandbox -m debug -a var=group_names testhostd1s1*
testhost1s1.dev.example.int | SUCCESS => {
    "group_names": [
        "dev",
        "dmz",
        "dmz_dev",
        "dmz_qa",
        "lnx_all",
        "lnx_dev",
        "lnx_site1",
        "lnx_qa",
        "dc_site_1",
        "ntp",
        "ntp_client",
        "qa",
        "test_git_acp",
        "test_git_acp_linux",
        "testhost"
    ]
}

```

### Get info for all hosts in a specified inventory

```shell
$ ansible -i ./inventory/DEV/DMZ/SITE1 -m debug -a var=group_names all
testhost1s1.dev.example.int | SUCCESS => {
    "group_names": [
        "dmz",
        "dmz_qa",
        "lnx_qa",
        "qa"
    ]
}
testhost2s1.dev.example.int | SUCCESS => {
    "group_names": [
        "ungrouped"
    ]
}
testhost3s1.dev.example.int | SUCCESS => {
    "group_names": [
        "ungrouped"
    ]
}
webd1.example.int | SUCCESS => {
    "group_names": [
        "appweb",
        "dmz_web",
        "dmz_web_s1"
    ]
}
webq1.example.int | SUCCESS => {
    "group_names": [
        "appweb",
        "dmz_web",
        "dmz_web_s1"
    ]
}
webq2.example.int | SUCCESS => {
    "group_names": [
        "appweb",
        "dmz_web",
        "dmz_web_s1"
    ]
}
time5s1.test.example.int | SUCCESS => {
    "group_names": [
        "rhel7_composite",
        "qa"
    ]
}
webq1.test.example.int | SUCCESS => {
    "group_names": [
        "rhel7_composite",
        "qa",
        "site1"
    ]
}
webq2.test.example.int | SUCCESS => {
    "group_names": [
        "rhel7_composite",
        "qa",
        "site1"
    ]
}

```

### Validate YAML syntax
```bash
yamllint inventory/DEV/group_vars/all/env_specific.yml
```

### Dry-run playbook execution
```bash
ansible-playbook -i inventory/hosts.yml playbooks/deploy.yml --check --diff
```

## Operational Usage

### Adding a New Host

1. Define host in `inventory/hosts.yml`
2. Add host-specific vars in `inventory/DEV/host_vars/`
3. Ensure host is assigned to appropriate groups (`dev_docker`, `dev_k8s`, etc.)

### Modifying a Shared Stack Configuration

1. Edit the source file in `group_vars/docker_stack_*.yml`
2. Verify all environments inherit changes via symlinks
3. Test in `DEV` before promoting to `QA`/`PROD`

### Environment-Specific Overrides

If an environment requires divergent behavior:

1. Create a new file in `ENV/group_vars/docker_stack_*.yml`
2. Add environment-specific values
3. Document divergence in commit message

## Related Documentation

- `DEV/README.md` – Development environment details
- `QA/README.md` – Quality Assurance environment details
- `PROD/README.md` – Production environment details

## Maintenance Notes

- **Do not modify** `.package_dir.inventory.yml` directly – it is auto-generated
- **Prefer symlinks** over duplicate files to reduce maintenance burden
- **Test changes** in `DEV` before promoting to higher environments
- **Update this README** when adding new environment-specific patterns

## Connectivity testing

### Windows ntlm testing

Testing outside of ansible just the ntlm connectivity:
```shell
ljohnson@lees-mbp:[ansible-datacenter](main)$ python3 -c "import winrm; s = winrm.Session('win2012-01.johnson.int', auth=(\"$NTLM_USERNAME\", \"$NTLM_PASSWORD\"), transport='ntlm'); print(s.run_cmd('ipconfig').std_out.decode())"

Windows IP Configuration


Ethernet adapter Ethernet0:

   Connection-specific DNS Suffix  . : johnson.int
   IPv4 Address. . . . . . . . . . . : 10.0.7.36
   Subnet Mask . . . . . . . . . . . : 255.255.0.0
   Default Gateway . . . . . . . . . : 10.0.0.1

Tunnel adapter isatap.johnson.int:

   Media State . . . . . . . . . . . : Media disconnected
   Connection-specific DNS Suffix  . : johnson.int

ljohnson@lees-mbp:[ansible-datacenter](main)$
```

Perform ping and user lookups:
```shell
ljohnson@lees-mbp:[ansible-datacenter](main)$ run-ansible.sh ansible win2012-01 -i ./inventory/PROD -m win_ping -v
SCRIPT_DIR=[/Users/ljohnson/repos/ansible/ansible-datacenter]
SCRIPT_NAME=[run-ansible.sh]
REPO_DIR=/Users/ljohnson/repos/ansible/ansible-datacenter
VAULT_FILEPATH=./vars/vault.yml
VAULT_ID=dcc-vault
==> ansible --version
ansible [core 2.20.1]
  config file = /Users/ljohnson/repos/ansible/ansible-datacenter/ansible.cfg
  configured module search path = ['/Users/ljohnson/repos/ansible/ansible-datacenter/plugins/modules']
  ansible python module location = /Users/ljohnson/.pyenv/versions/3.13.5/lib/python3.13/site-packages/ansible
  ansible collection location = /Users/ljohnson/.ansible/collections
  executable location = /Users/ljohnson/.pyenv/versions/3.13.5/bin/ansible
  python version = 3.13.5 (main, Sep 18 2025, 19:11:35) [Clang 16.0.0 (clang-1600.0.26.6)] (/Users/ljohnson/.pyenv/versions/3.13.5/bin/python3.13)
  jinja version = 3.1.6
  pyyaml version = 6.0.2 (with libyaml v0.2.5)
==> Run command arguments: win2012-01 -i ./inventory/PROD -m win_ping -v
==> Starting new SSH agent
Agent pid 45471
==> SSH agent is empty
Extracted key length: 1680
Key preview: -----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEAzF9HT3L6IiyEd6nb/hVyxP8omtUWIGtvEwUHMu+tsvyOXYDb
NYS
Key format valid
==> Extracted key preview (first line):
-----BEGIN RSA PRIVATE KEY-----
==> Successfully added SSH key to agent
2048 SHA256:zQqJNY8Go3tt9yOJx5sdkJ1NsEODqGc7jvEjeTKVX1s /var/folders/w6/3rcdpp211v5cxml6vg45ww3r0000gn/T/tmp.xJvKaPo3Qv (RSA)
==> ansible win2012-01 -i ./inventory/PROD -m win_ping -v -e @/var/folders/w6/3rcdpp211v5cxml6vg45ww3r0000gn/T/tmp.2ozSumt2NX -e @./vars/vault.yml --vault-id dcc-vault@/Users/ljohnson/.vault_pass
Using /Users/ljohnson/repos/ansible/ansible-datacenter/ansible.cfg as config file
win2012-01 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
==> Stopping SSH agent (PID: 45471)
ljohnson@lees-mbp:[ansible-datacenter](main)$
ljohnson@lees-mbp:[ansible-datacenter](main)$ run-ansible.sh ansible win2012-01 -i ./inventory/PROD -m win_whoami -v -e "ansible_user=osbuild"
SCRIPT_DIR=[/Users/ljohnson/repos/ansible/ansible-datacenter]
SCRIPT_NAME=[run-ansible.sh]
REPO_DIR=/Users/ljohnson/repos/ansible/ansible-datacenter
VAULT_FILEPATH=./vars/vault.yml
VAULT_ID=dcc-vault
==> ansible --version
ansible [core 2.20.1]
  config file = /Users/ljohnson/repos/ansible/ansible-datacenter/ansible.cfg
  configured module search path = ['/Users/ljohnson/repos/ansible/ansible-datacenter/plugins/modules']
  ansible python module location = /Users/ljohnson/.pyenv/versions/3.13.5/lib/python3.13/site-packages/ansible
  ansible collection location = /Users/ljohnson/.ansible/collections
  executable location = /Users/ljohnson/.pyenv/versions/3.13.5/bin/ansible
  python version = 3.13.5 (main, Sep 18 2025, 19:11:35) [Clang 16.0.0 (clang-1600.0.26.6)] (/Users/ljohnson/.pyenv/versions/3.13.5/bin/python3.13)
  jinja version = 3.1.6
  pyyaml version = 6.0.2 (with libyaml v0.2.5)
==> Run command arguments: win2012-01 -i ./inventory/PROD -m win_whoami -v -e ansible_user=osbuild
==> Starting new SSH agent
Agent pid 53038
==> SSH agent is empty
Extracted key length: 1680
Key preview: -----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEAzF9HT3L6IiyEd6nb/hVyxP8omtUWIGtvEwUHMu+tsvyOXYDb
NYS
Key format valid
==> Extracted key preview (first line):
-----BEGIN RSA PRIVATE KEY-----
==> Successfully added SSH key to agent
2048 SHA256:zQqJNY8Go3tt9yOJx5sdkJ1NsEODqGc7jvEjeTKVX1s /var/folders/w6/3rcdpp211v5cxml6vg45ww3r0000gn/T/tmp.wpknofoiJQ (RSA)
==> ansible win2012-01 -i ./inventory/PROD -m win_whoami -v -e ansible_user=osbuild -e @/var/folders/w6/3rcdpp211v5cxml6vg45ww3r0000gn/T/tmp.CDWp1kaD2b -e @./vars/vault.yml --vault-id dcc-vault@/Users/ljohnson/.vault_pass
Using /Users/ljohnson/repos/ansible/ansible-datacenter/ansible.cfg as config file
win2012-01 | SUCCESS => {
    "account": {
        "account_name": "osbuild",
        "domain_name": "WIN2012-01",
        "sid": "S-1-5-21-2543376727-1814313695-3347738010-1004",
        "type": "User"
    },
    "authentication_package": "NTLM",
    "changed": false,
    "dns_domain_name": "",
    "groups": [
        {
            "account_name": "None",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "WIN2012-01",
            "sid": "S-1-5-21-2543376727-1814313695-3347738010-513",
            "type": "Group"
        },
        {
            "account_name": "Everyone",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "",
            "sid": "S-1-1-0",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "Local account and member of Administrators group",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-114",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "Administrators",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled",
                "Owner"
            ],
            "domain_name": "BUILTIN",
            "sid": "S-1-5-32-544",
            "type": "Alias"
        },
        {
            "account_name": "Remote Management Users",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "BUILTIN",
            "sid": "S-1-5-32-580",
            "type": "Alias"
        },
        {
            "account_name": "Users",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "BUILTIN",
            "sid": "S-1-5-32-545",
            "type": "Alias"
        },
        {
            "account_name": "NETWORK",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-2",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "Authenticated Users",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-11",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "This Organization",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-15",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "Local account",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-113",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "NTLM Authentication",
            "attributes": [
                "Mandatory",
                "Enabled by default",
                "Enabled"
            ],
            "domain_name": "NT AUTHORITY",
            "sid": "S-1-5-64-10",
            "type": "WellKnownGroup"
        },
        {
            "account_name": "High Mandatory Level",
            "attributes": [
                "Integrity",
                "Integrity enabled"
            ],
            "domain_name": "Mandatory Label",
            "sid": "S-1-16-12288",
            "type": "Label"
        }
    ],
    "impersonation_level": "SecurityAnonymous",
    "label": {
        "account_name": "High Mandatory Level",
        "domain_name": "Mandatory Label",
        "sid": "S-1-16-12288",
        "type": "Label"
    },
    "login_domain": "WIN2012-01",
    "login_time": "2026-04-01T10:05:01.0875850-04:00",
    "logon_id": 60733257,
    "logon_server": "WIN2012-01",
    "logon_type": "Network",
    "privileges": {
        "SeBackupPrivilege": "enabled-by-default",
        "SeChangeNotifyPrivilege": "enabled-by-default",
        "SeCreateGlobalPrivilege": "enabled-by-default",
        "SeCreatePagefilePrivilege": "enabled-by-default",
        "SeCreateSymbolicLinkPrivilege": "enabled-by-default",
        "SeDebugPrivilege": "enabled-by-default",
        "SeImpersonatePrivilege": "enabled-by-default",
        "SeIncreaseBasePriorityPrivilege": "enabled-by-default",
        "SeIncreaseQuotaPrivilege": "enabled-by-default",
        "SeIncreaseWorkingSetPrivilege": "enabled-by-default",
        "SeLoadDriverPrivilege": "enabled-by-default",
        "SeManageVolumePrivilege": "enabled-by-default",
        "SeProfileSingleProcessPrivilege": "enabled-by-default",
        "SeRemoteShutdownPrivilege": "enabled-by-default",
        "SeRestorePrivilege": "enabled-by-default",
        "SeSecurityPrivilege": "enabled-by-default",
        "SeShutdownPrivilege": "enabled-by-default",
        "SeSystemEnvironmentPrivilege": "enabled-by-default",
        "SeSystemProfilePrivilege": "enabled-by-default",
        "SeSystemtimePrivilege": "enabled-by-default",
        "SeTakeOwnershipPrivilege": "enabled-by-default",
        "SeTimeZonePrivilege": "enabled-by-default",
        "SeUndockPrivilege": "enabled-by-default"
    },
    "rights": [
        "SeNetworkLogonRight",
        "SeInteractiveLogonRight",
        "SeBatchLogonRight",
        "SeRemoteInteractiveLogonRight"
    ],
    "token_type": "TokenPrimary",
    "upn": "",
    "user_flags": []
}
==> Stopping SSH agent (PID: 53038)
ljohnson@lees-mbp:[ansible-datacenter](main)$

```
