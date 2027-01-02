import re

from ansible import errors

# https://github.com/timraasveld/ansible-string-split-filter/blob/master/split.py


def split_string(string, separator=None, maxsplit=-1):
    try:
        return string.split(separator, maxsplit)
    except (TypeError, ValueError) as e:
        raise errors.AnsibleFilterError(
            f'split plugin error: {e!s}, provided string: "{string!s}"'
        )


def split_regex(string, separator_pattern=r"\s+"):
    try:
        return re.split(separator_pattern, string)
    except (re.error, TypeError, ValueError) as e:
        raise errors.AnsibleFilterError(
            f'split plugin error: {e!s}, provided string: "{string!s}"'
        )


class FilterModule:
    """A filter to split a string into a list."""

    def filters(self):
        return {
            "split": split_string,
            "split_regex": split_regex,
        }
