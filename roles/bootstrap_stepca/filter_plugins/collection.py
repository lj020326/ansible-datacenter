import base64


class FilterModule:
    def filters(self):
        return {
            "decap_pem": lambda src: "".join(l for l in src.splitlines(False)[1:-1]),
            "rawb64decode": lambda src: base64.b64decode(src),
            "dump_byte_string": lambda src: "".join(rf"\x{i:02x}" for i in src),
        }
