"""Record the finished Termux environment using its own Python and final paths."""
import json
from pathlib import Path
import shutil
import sys
import tempfile

from pm.install import venv_is_current
from pm.lock import Facts
from pm.packages import Venv
from pm.paths import facts_path, repo_root
from pm.store import current_target


def main():
    root = repo_root().parent
    if current_target() != "linux-arm64-bionic":
        raise SystemExit("Expected the bundled ARM64 bionic runtime")
    if sys.argv[1:] == ["--check"]:
        if not venv_is_current():
            raise SystemExit("Termux bundled Python environment is out of sync")
        print("TERMUX_VENV_CURRENT")
        return
    if Path(sys.prefix).resolve() != (root / "venv").resolve():
        raise SystemExit("Expected the bundled Termux venv")
    features = json.loads((root / "enabled-features.json").read_text(encoding="utf-8"))["extras"]
    stamp = Venv(root / "app").expected_stamp(features, plugin_dirs=[])
    with tempfile.TemporaryDirectory() as tmp:
        output = Path(tmp) / "facts.json"
        shutil.copyfile(facts_path(), output)
        Facts(output, strict=True).record_state("venv", stamp, features, environment=root / "venv")
        sys.stdout.write(output.read_text(encoding="utf-8"))


if __name__ == "__main__":
    main()
