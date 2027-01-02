# from https://www.packer.io/docs/provisioners/ansible.html

from typing import ClassVar

from ansible.plugins.connection.ssh import Connection as SSHConnection


class Connection(SSHConnection):
    """ssh based connections for powershell via packer"""

    transport = "packer"
    has_pipelining = True
    become_methods: ClassVar[list] = []
    allow_executable = False
    module_implementation_preferences = (".ps1", "")

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
