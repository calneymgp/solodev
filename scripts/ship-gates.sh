#!/usr/bin/env bash
# Gates do repo: instalador válido, toda skill com frontmatter (name = pasta, description) e scripts das skills testados.
set -euo pipefail
bash -n install.sh
bash scripts/test-skills.sh
python3 - <<'PY'
import pathlib, yaml
for d in sorted(pathlib.Path("skills").iterdir()):
    meta = yaml.safe_load((d / "SKILL.md").read_text().split("---")[1])
    assert meta["name"] == d.name and meta["description"], d
    assert d.name in pathlib.Path("install.sh").read_text(), f"{d.name} fora do install.sh"
    print("ok", d.name)
PY
