# pfSense Configuration Role

This role reconciles inventory-defined pfSense configuration through the `pfrest.pfsense` collection and the pfSense REST API v2. The role entrypoint dispatches selected configuration feature areas so additional pfSense settings can be managed independently over time.

## Configuration model

Inventory group variables select features with `bootstrap_pfsense__features`. Each selected feature maps to an isolated task file registered in the role defaults. The initial `edge_services` feature is implemented in `tasks/reconcile.yml` and manages HAProxy settings, frontends, ACLs/actions, backends, virtual IPs, NAT port forwards, and Unbound host overrides from their corresponding inventory variables.

For HAProxy, declared frontend routes and backends are authoritative: undeclared frontend ACLs/actions and default backend bindings are removed, and undeclared backends are deleted. Existing frontend listener objects are retained. The declared virtual IPs, NAT port forwards, and Unbound overrides are ensured, but unrelated resources in those categories are not deleted.

## Prerequisites

- Install the pinned `pfrest.pfsense` collection from `collections/requirements.source.yml` with `ensure-ansible-collections.sh` when Galaxy is unavailable.
- Enable the pfSense REST API package and provide an API user, password, and API key with access to the API resources used by the selected features.
- Store these variables in the repository's encrypted `vars/vault.yml`; do not put credential values in inventory defaults:

```yaml
vault__pfsense_api_username: "<encrypted value>"
vault__pfsense_api_password: "<encrypted value>"
vault__pfsense_api_key: "<encrypted value>"
```

- Keep API TLS validation enabled. Configure any feature-specific certificates, DNS records, reachability, and backend trust prerequisites in the target environment; this role does not issue certificates or manage public DNS records.

## Run

Review the proposed state first:

```shell
ansible-playbook -i inventory/PROD playbooks/pfsense-edge.yml --check --diff --ask-vault-pass
```

After reviewing the check-mode result and taking a pfSense configuration backup, apply the state:

```shell
ansible-playbook -i inventory/PROD playbooks/pfsense-edge.yml --ask-vault-pass
```

Then rerun the check-mode command; the reconciled API resources should report no changes.

Check mode does not invoke HAProxy or virtual-IP apply actions. API calls are marked `no_log` to protect credentials and returned configuration, so individual module payloads are censored in Ansible output; use the read-only API or pfSense GUI to inspect the resulting resource state.
