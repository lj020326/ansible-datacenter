#!/usr/bin/env python3

import argparse
import logging
import os
import ssl
import sys

# ref: https://stackoverflow.com/questions/24374400/verifying-https-certificates-with-urllib-request
import urllib.error
import urllib.request
from pathlib import Path

# Part A: Globals & Utils

_LOGLEVEL_DEFAULT = "INFO"

__scriptName__ = sys.argv[0]

# ref: https://stackoverflow.com/questions/458550/standard-way-to-embed-version-into-python-package
__version__ = "2025.5.16"
__updated__ = "16 May 2025"

progname = __scriptName__.split(".")[0]

logging.basicConfig(
    level=_LOGLEVEL_DEFAULT, format="%(asctime)s [%(levelname)s]: %(message)s"
)
log = logging.getLogger(progname)


def get_executable_name() -> str:
    return Path(sys.executable).name


def path_type(path):
    if os.path.isfile(path) or os.path.isdir(path):
        return path
    raise argparse.ArgumentTypeError(f"Invalid path: {path}")


class SSLValidater:
    def __init__(self, endpoint_url="https://example.com", ca_certs_file=None):
        self.endpoint_url = endpoint_url
        self.openssl_cafile = ssl.get_default_verify_paths().openssl_cafile
        self.ca_certs_file = ca_certs_file

    def connect_to_endpoint(self):
        # log.debug("log.level ==> %s" % log.level)
        # log.debug("logging.INFO ==> %s" % logging.INFO)
        # log.debug("logging.DEBUG ==> %s" % logging.DEBUG)
        if log.level <= logging.DEBUG:
            log.debug("Enabling SSL debug logging")
            # Use an opener with a debug handler (for Python 3.5.2 and later)
            opener = urllib.request.build_opener(
                urllib.request.HTTPHandler(debuglevel=1),
                urllib.request.HTTPSHandler(debuglevel=1),
            )
            urllib.request.install_opener(opener)

        ## ref: https://github.com/ansible/ansible/issues/75015
        try:
            if self.ca_certs_file:
                # Specify a CA certificate bundle (if needed)
                context = ssl.create_default_context(cafile=self.ca_certs_file)
                urllib.request.urlopen(self.endpoint_url, context=context)
                log.info("Connection successful with specified CA bundle")
            else:
                log.info("Using default openssl_cafile ==> %s", self.openssl_cafile)
                urllib.request.urlopen(self.endpoint_url)
                log.info("Connection successful with default SSL context")
        except urllib.error.URLError as e:
            log.error("Connection failed: %s", e)


if __name__ == "__main__":
    execname = get_executable_name()

    prog_usage = f"""
    ({progname}) is a simple python ssl connection validator using pycurl.

    Examples of use:

        {execname} {progname} https://example.com/health
        {execname} {progname} -L DEBUG https://example.int:8443/health
        {execname} {progname} --ca_certs_file /etc/service/bundle.pem google.com

    On Unix-like systems, this script can be ran via the Shebang:

        {progname} https://10.0.1.10:8443
        {progname} -C /etc/service/bundle.pem https://google.com

    """

    parser = argparse.ArgumentParser(
        formatter_class=argparse.RawDescriptionHelpFormatter,
        description="Validate SSL connection / certificate using urllib",
        epilog=prog_usage,
    )

    parser.add_argument(
        "url",
        type=str,
        help="SSL endpoint URL.  E.g., https://example.int/health, https://192.168.1.8:8443, etc",
    )

    parser.add_argument(
        "-V",
        "--version",
        action="version",
        version=f"%(prog)s {__version__}",
        help="show version",
    )

    parser.add_argument(
        "-L",
        "--loglevel",
        default=_LOGLEVEL_DEFAULT,
        choices=["DEBUG", "INFO", "WARN", "ERROR"],
        help="log level",
    )

    parser.add_argument(
        "-C",
        "--ca_certs_file",
        type=path_type,
        help="CA Certs bundle file path.  E.g., '/etc/service/bundle.pem'",
    )

    args, additional_args = parser.parse_known_args()

    log.setLevel(args.loglevel)
    log.debug("loglevel ==> [%s]", logging.getLevelName(log.level))

    log.debug("started")

    if additional_args:
        log.debug(f"additional args={additional_args}")

    log.debug(f"args.url [{args.url}]")
    log.debug(f"args.ca_certs_file [{args.ca_certs_file}]")

    sslValidater = SSLValidater(endpoint_url=args.url, ca_certs_file=args.ca_certs_file)
    sslValidater.connect_to_endpoint()
