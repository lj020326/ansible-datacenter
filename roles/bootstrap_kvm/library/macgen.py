# macgen.py script to generate a MAC address for guests on Xen
#
import random

MAC_PREFIX = (0x00, 0x16, 0x3E)


def random_mac():
    mac = [
        *MAC_PREFIX,
        random.randint(0x00, 0x7F),
        random.randint(0x00, 0xFF),
        random.randint(0x00, 0xFF),
    ]
    return ":".join(f"{octet:02x}" for octet in mac)


if __name__ == "__main__":
    print(random_mac())
