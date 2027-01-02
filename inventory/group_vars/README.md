---
# group_vars

This directory contains Ansible group variables used across environments (DEV, QA, PROD). Each YAML file defines variables for specific host groups or roles.

## Overview

- **Total files**: 200
- **Total lines**: 18,923
- **Location**: `/home/jenkins/agent/workspace/tacenter_run-doc-pipeline_main_2/inventory/group_vars`

## Directory Structure

```
.
├── README.md
├── aibrix.yml
├── all/
│   └── 000_cross_env_vars.yml
├── ansible_controller.yml
├── ansible_localhost.yml
├── awx.yml
├── backup_server.yml
├── bind_controller.yml
├── bind_replica.yml
├── ca_domain.yml
├── ca_domain_int_dettonville.yml
├── ca_domain_int_johnson.yml
├── ca_keystore.yml
├── chef_inspec.yml
├── cicd_host.yml
├── cloudstack_cluster.yml
├── cloudstack_controller.yml
├── common_groups_machine.yml
├── common_groups_machine_type_baremetal.yml
├── common_groups_machine_type_linux_container.yml
├── common_groups_machine_type_vm.yml
├── common_groups_os.yml
├── common_groups_os_esxi.yml
├── common_groups_os_linux.yml
├── common_groups_os_linux_centos.yml
├── common_groups_os_linux_centos_8.yml
├── common_groups_os_linux_debian.yml
├── common_groups_os_linux_redhat.yml
├── common_groups_os_linux_rhel.yml
├── common_groups_os_linux_ubuntu.yml
├── common_groups_os_vcenter.yml
├── common_groups_os_windows.yml
├── common_groups_os_windows_desktop_10.yml
├── common_groups_os_windows_server_2016_standard.yml
├── common_groups_os_windows_server_2019_standard.yml
├── common_groups_os_windows_server_2022_standard.yml
├── common_groups_systemd_not_running.yml
├── control_host.yml
├── dell_idrac_hosts.yml
├── dhcp_primary.yml
├── dhcp_replica.yml
├── docker.yml
├── docker_awx.yml
├── docker_cobbler_node.yml
├── docker_gpu_nvidia.yml
├── docker_pxe_host.yml
├── docker_registry_service.yml
├── docker_stack.yml
├── docker_stack_admin.yml
├── docker_stack_admin_dev.yml
├── docker_stack_admin_prod.yml
├── docker_stack_archiva.yml
├── docker_stack_atlassian.yml
├── docker_stack_audiobookshelf.yml
├── docker_stack_auth.yml
├── docker_stack_awx.yml
├── docker_stack_control.yml
├── docker_stack_domain.yml
├── docker_stack_domain_dettonville.yml
├── docker_stack_domain_johnson.yml
├── docker_stack_env.yml
├── docker_stack_env_admin.yml
├── docker_stack_env_dev.yml
├── docker_stack_env_prod.yml
├── docker_stack_env_qa.yml
├── docker_stack_gitea.yml
├── docker_stack_james.yml
├── docker_stack_jenkins_agent.yml
├── docker_stack_jenkins_controller.yml
├── docker_stack_jenkins_jcac.yml
├── docker_stack_kanban.yml
├── docker_stack_keycloak.yml
├── docker_stack_llama.yml
├── docker_stack_llm.yml
├── docker_stack_llm_agent.yml
├── docker_stack_llmfit.yml
├── docker_stack_media.yml
├── docker_stack_ml.yml
├── docker_stack_ollama.yml
├── docker_stack_openbao.yml
├── docker_stack_openldap.yml
├── docker_stack_openwebui.yml
├── docker_stack_plane.yml
├── docker_stack_plex.yml
├── docker_stack_postfix.yml
├── docker_stack_pulp.yml
├── docker_stack_registry.yml
├── docker_stack_registry_passthru.yml
├── docker_stack_repo_proxy.yml
├── docker_stack_samba.yml
├── docker_stack_service_route.yml
├── docker_stack_service_route_admin.yml
├── docker_stack_service_route_control.yml
├── docker_stack_service_route_llm.yml
├── docker_stack_service_route_llm_gb10.yml
├── docker_stack_service_route_llm_rtx.yml
├── docker_stack_service_route_media.yml
├── docker_stack_service_route_plex.yml
├── docker_stack_stepca.yml
├── docker_stack_templatui.yml
├── docker_stack_vllm.yml
├── docker_stack_vllm_coder.yml
├── docker_stack_vllm_coder_rtx.yml
├── docker_stack_vllm_embedder.yml
├── docker_stack_vllm_execution.yml
├── docker_stack_vllm_vision.yml
├── docker_swarm.yml
├── docker_swarm_admin.yml
├── docker_swarm_control.yml
├── docker_swarm_control1.yml
├── docker_swarm_leader.yml
├── docker_swarm_llm.yml
├── docker_swarm_manager.yml
├── docker_swarm_vllm.yml
├── docker_swarm_worker.yml
├── firewall_zone.yml
├── firewall_zone_docker.yml
├── firewall_zone_internal.yml
├── fog_server.yml
├── gitea_runner.yml
├── gpu_host.yml
├── gpu_host_gb10_128gb.yml
├── gpu_host_rtx_24gb.yml
├── gpu_host_rtx_8gb.yml
├── iscsi_client.yml
├── jenkins_agent.yml
├── jenkins_agent_jcac.yml
├── kubernetes.yml
├── kubernetes_ca.yml
├── kubernetes_controller.yml
├── kubernetes_worker.yml
├── kvm_host.yml
├── kvm_infra.yml
├── ldap_network.yml
├── linux_ip_dhcp.yml
├── linux_ip_static.yml
├── llm_host_rtx_8gb.yml
├── mergerfs.yml
├── molecule_docker_linux.yml
├── nameserver.yml
├── network_switch.yml
├── nfs_server_control.yml
├── nfs_server_media.yml
├── ntp_network.yml
├── ntp_server.yml
├── openstack_control.yml
├── openstack_kolla_host.yml
├── os_baremetal.yml
├── os_baremetal_linux.yml
├── os_linux.yml
├── os_linux_cron_wave_01.yml
├── os_linux_cron_wave_02.yml
├── os_linux_cron_wave_03.yml
├── os_linux_cron_wave_05.yml
├── postfix_network.yml
├── postfix_server.yml
├── primary_domain_controller.yml
├── proxmox.yml
├── samba_client.yml
├── step_ca_network.yml
├── step_ca_server.yml
├── veeam_agent.yml
├── vm_template.yml
├── vm_template_linux.yml
├── vmware_appliance.yml
├── vmware_cluster_compute.yml
├── vmware_cluster_management.yml
├── vmware_control_host.yml
├── vmware_esx_host.yml
├── vmware_flavor_k8s.yml
├── vmware_flavor_large.yml
├── vmware_flavor_medium.yml
├── vmware_flavor_small.yml
├── vmware_image_centos_7.yml
├── vmware_image_centos_8.yml
├── vmware_image_centos_9.yml
├── vmware_image_debian_10.yml
├── vmware_image_debian_11.yml
├── vmware_image_debian_12.yml
├── vmware_image_debian_9.yml
├── vmware_image_redhat_7.yml
├── vmware_image_redhat_8.yml
├── vmware_image_redhat_9.yml
├── vmware_image_ubuntu_18.yml
├── vmware_image_ubuntu_20.yml
├── vmware_image_ubuntu_22.yml
├── vmware_image_ubuntu_24.yml
├── vmware_image_windows_2012.yml
├── vmware_image_windows_2016.yml
├── vmware_image_windows_2019.yml
├── vmware_nested_esx.yml
├── vmware_physical_esx_host.yml
├── vmware_vcenter.yml
├── vmware_vm.yml
├── vmware_vm_linux.yml
├── vmware_vm_windows.yml
├── vmware_vsphere.yml
├── vsphere_control_host.yml
└── zookeeper.yml
```

## Key Files

### `all/000_cross_env_vars.yml`

Contains shared variables used across all environments (e.g., 'DEV', 'QA', and 'PROD'). Examples include:

- `ansible_managed`: Template for managed file headers
- `controller_host`: Default controller host (`control02`)
- `dns_domain`, `dns_search_domains`, `dns_nameservers`: DNS configuration
- `git_repo_endpoint`, `git_repo_url_base_ssh`, `git_repo_url_base_https`: Git repository settings
- `ansible_user`, `ansible_ssh_user`: Default Ansible user
- `os_build_user`, `os_build_user_password`: OS build credentials
- `nfs_primary_host`, `nfs_primary_share`: NFS mount configuration
- `internal_domain` logic: `internal_root_domain` or `internal_subdomain + '.' + internal_root_domain`
- `ldap_*` variables for internal and external LDAP configuration
- `vault_*` references for secure credential lookup

### `aibrix.yml`

AIBrix Kubernetes configuration:

```yaml
bootstrap_aibrix__global_config:
  version: "v0.3.0"
  environment: "production"

kubernetes_config:
  context: "production-cluster"
  namespace: "aibrix-system"

gpu_hosts:
  - name: "gpu-host-1"
    gpu_type: "nvidia-tesla-a100"
    gpu_count: 4
  - name: "gpu-host-2"
    gpu_type: "nvidia-tesla-a100"
    gpu_count: 4
```

### `ansible_controller.yml`

Ansible Automation Platform (AAP) configuration for the "dettonville" organization, including:

- Environment-specific settings for `sandbox`, `dev`, `qa`, and `prod`
- SAML authentication settings
- Execution environments (EEs)
- Organizations and teams
- Local users
- Credentials (Vault, Git, Conjur, JIRA, Rapid7, VMware, Conjur, CyberArk, etc.)
- Survey-driven job templates (e.g., deployment automation, server decommission, Rapid7 asset removal)

## Usage

Group variables are applied based on host membership in Ansible inventory groups. Variables in `group_vars/` are automatically loaded for any host that belongs to the corresponding group.

### Example

If a host is in the `docker_swarm_leader` group, variables defined in `docker_swarm_leader.yml` will be applied.

## Symlinks

The `DEV`, `QA`, and `PROD` subdirectories contain symlinks to files in this directory, allowing environment-specific overrides where needed.

## CLI Testing Commands

```bash
# List inventory hosts and groups
ansible-inventory -i inventory/hosts.yml --list

# Test variable resolution for a specific host
ansible -i inventory/hosts.yml dev-docker-01 -m debug -a "var=dc_environment"

# Use ansibledebugvar alias (if configured)
ansibledebugvar dc_environment -l dev-docker-01
```

## Related Documentation

- [inventory/README.md](../README.md) – Inventory overview and testing procedures
- [inventory/DEV/README.md](../DEV/README.md) – DEV environment details
- [inventory/QA/README.md](../QA/README.md) – QA environment details
- [inventory/PROD/README.md](../PROD/README.md) – PROD environment details

---
