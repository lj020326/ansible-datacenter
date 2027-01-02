# Make coding more python3-ish

import configparser
import copy
from collections.abc import MutableMapping
from functools import partial
from io import StringIO

from ansible.errors import AnsibleFilterError
from ansible.module_utils.common.text.converters import to_text


def from_ini(o):
    if not isinstance(o, str):
        raise AnsibleFilterError(f"from_ini requires a string, got {type(o)}")
    parser = configparser.RawConfigParser()
    parser.optionxform = partial(to_text, errors="surrogate_or_strict")
    parser.read_file(StringIO(o))
    d = dict(parser._sections)
    for k, value in d.items():
        d[k] = dict(value)
        d[k].pop("__name__", None)
    d["DEFAULT"] = dict(parser._defaults)
    return d


def to_ini(o):
    if not isinstance(o, MutableMapping):
        raise AnsibleFilterError(f"to_ini requires a dict, got {type(o)}")
    data = copy.deepcopy(o)
    defaults = configparser.RawConfigParser(data.pop("DEFAULT", {}))
    parser = configparser.RawConfigParser()
    parser.optionxform = partial(to_text, errors="surrogate_or_strict")
    for section, items in data.items():
        parser.add_section(section)
        for k, v in items.items():
            parser.set(section, k, v)
    out = StringIO()
    defaults.write(out)
    parser.write(out)
    return out.getvalue().rstrip()


class FilterModule:
    def filters(self):
        return {"to_ini": to_ini, "from_ini": from_ini}
