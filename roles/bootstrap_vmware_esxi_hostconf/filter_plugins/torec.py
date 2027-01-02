from ansible import errors


def to_rec(arr, fields):
    """convert array to dictionary, naming records after another array"""
    if len(arr) != len(fields):
        raise errors.AnsibleFilterError(
            f"to_rec: expected {len(fields)} fields, got {len(arr)}"
        )
    return dict(zip(fields, arr))


class FilterModule:
    """A filter to convert array into record"""

    def filters(self):
        return {"record": to_rec}
