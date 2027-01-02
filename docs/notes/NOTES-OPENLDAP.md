
From the docker dir:

Modify the ldif or add schema and run the following to reset the database and reload the newly modified configuration:

```bash
root@admin01:[docker]$ reset-openldap.sh restart
1 = 1
restart = restart
stopping openldap...
Stopping openldap ... done
removing openldap container...
Going to remove openldap
Removing openldap ... done
cleaning openldap database & configs...
starting openldap container...
Creating openldap ...

```

## Runtime UID/GID with OpenLDAP v2

The upstream v2 image treats `OPENLDAP_USER_UID` and `OPENLDAP_GROUP_GID` as
build arguments, not runtime settings. The derived image and its build/test
instructions are in
`roles/bootstrap_docker_stack/files/openldap/runtime-image/README.md`.
Publish that image to a registry visible to the Docker hosts, then set
`docker_stack__openldap__image` in inventory to its tag before deploying. The
stack already passes the configured service UID/GID to the container.
