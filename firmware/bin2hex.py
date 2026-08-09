import sys

with open("firmware/firmware.bin", "rb") as f:
    bindata = f.read()

for i in range(0, len(bindata), 4):
    chunk = bindata[i:i+4]
    chunk = chunk + b"\x00" * (4 - len(chunk))
    val = int.from_bytes(chunk, "little")
    print(f"{val:08x}")
