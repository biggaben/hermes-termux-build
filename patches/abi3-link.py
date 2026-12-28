"""Relink stable-ABI extensions (libpython3.so) to the payload's versioned libpython."""
from pathlib import Path

path = Path("scripts/termux/python_linkage.py")
old = """    foreign = [name for name in needed if name.startswith("libpython") and name != soname]
"""
new = """    if "libpython3.so" in needed:
        # bionic needs the versioned library itself; this payload ships exactly one.
        change = ["--remove-needed", "libpython3.so"] if soname in needed else [
            "--replace-needed", "libpython3.so", soname]
        print(f"relinking stable-ABI extension to {soname}", flush=True)
        subprocess.run(["patchelf", *change, str(extension)], check=True)
        return True
    foreign = [name for name in needed if name.startswith("libpython") and name != soname]
"""
text = path.read_text()
assert text.count(old) == 1, "python_linkage.py changed; review the patch"
path.write_text(text.replace(old, new))
