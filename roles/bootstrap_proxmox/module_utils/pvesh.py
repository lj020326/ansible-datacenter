#!/usr/bin/python

import json
import re
import subprocess

from ansible.module_utils.common.text.converters import to_text


class ProxmoxShellError(Exception):
    """Exception raised when an unexpected response code is thrown from pvesh."""

    def __init__(self, response):
        self.status_code = response["status"]
        self.message = response["message"]

        if "data" in response:
            self.data = response["data"]


def run_command(handler, resource, **params):
    # pvesh strips these before handling, so might as well
    resource = resource.strip("/")
    # pvesh only has lowercase handlers
    handler = handler.lower()
    command = ["/usr/bin/pvesh", handler, resource, "--output=json"]
    for parameter, value in params.items():
        command += [f"-{parameter}", f"{value}"]

    pipe = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    (result, stderr) = pipe.communicate()
    result = to_text(result)
    stderr = to_text(stderr).splitlines()

    if len(stderr) == 0:
        if not result:
            return {"status": 200}

        # Attempt to marshall the data into JSON
        try:
            data = json.loads(result)
        except ValueError:
            return {"status": 200, "data": result}

        # Otherwise return data as a string
        return {"status": 200, "data": data}

    if len(stderr) >= 1:
        # This will occur when a param's value is invalid
        if stderr[0] == "400 Parameter verification failed.":
            return {"status": 400, "message": "\n".join(stderr[1:-1])}

        if stderr[0] == f"no '{handler}' handler for '{resource}'":
            return {"status": 405, "message": stderr[0]}

        if handler == "get" and any(
            re.match(pattern, stderr[0])
            for pattern in [
                r"^no such user \('.{3,64}?'\)$",
                r"^(group|role) '[A-Za-z0-9\.\-_]+' does not exist$",
                r"^domain '[A-Za-z][A-Za-z0-9\.\-_]+' does not exist$",
            ]
        ):
            return {"status": 404, "message": stderr[0]}

        # This will occur when a param is invalid
        if len(stderr) >= 2 and stderr[-2].startswith("400 unable to parse"):
            return {"status": 400, "message": "\n".join(stderr[:-1])}

        return {"status": 500, "message": "\n".join(stderr), "data": result}

    return {
        "status": 500,
        "message": "Unexpected result occurred but no error message was provided by pvesh.",
    }


def get(resource):
    response = run_command("get", resource)

    if response["status"] == 404:
        return None

    if response["status"] == 200:
        return response["data"]

    raise ProxmoxShellError(response)


def delete(resource):
    response = run_command("delete", resource)

    if response["status"] != 200:
        raise ProxmoxShellError(response)


def create(resource, **params):
    response = run_command("create", resource, **params)

    if response["status"] != 200:
        raise ProxmoxShellError(response)


def set(resource, **params):
    response = run_command("set", resource, **params)

    if response["status"] != 200:
        raise ProxmoxShellError(response)
