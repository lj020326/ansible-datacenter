def unquote(value):
    value = value.removeprefix('"')
    if value.endswith('"'):
        value = value[0 : len(value) - 1]
    return value


class FilterModule:
    def filters(self):
        return {"unquote": unquote}
