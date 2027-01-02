#!/usr/bin/python3

# Test ipaerver python3 binding

# Check ipapython version to be >= 4.6
from ipapython.version import NUM_VERSION, VERSION

if NUM_VERSION < 40590:
    raise RuntimeError(f"ipa {VERSION} not usable with python3")
