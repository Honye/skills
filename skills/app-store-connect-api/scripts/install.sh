#!/usr/bin/env bash
# Install asc-* commands into $ASC_HOME/bin and link them into ~/.local/bin.
#   bash install.sh                 install / upgrade (profiles and keys are never touched)
#   bash install.sh --claude-deny   also add Claude Code deny rules for the private key folder
set -euo pipefail
SRC=$(cd "$(dirname "$0")" && pwd)
ASC_HOME=${ASC_HOME:-$HOME/.appstoreconnect}
LINK_DIR=${ASC_LINK_DIR:-$HOME/.local/bin}
for t in python3 openssl curl; do command -v $t >/dev/null || { echo "missing dependency: $t" >&2; exit 1; }; done
mkdir -p "$ASC_HOME/bin" "$LINK_DIR"
for s in asc-token asc-api asc-profile asc-setup; do
  install -m 755 "$SRC/$s" "$ASC_HOME/bin/$s"
  ln -sf "$ASC_HOME/bin/$s" "$LINK_DIR/$s"
done
"$ASC_HOME/bin/asc-setup" init
echo "installed: asc-token asc-api asc-profile asc-setup -> $LINK_DIR"
case ":$PATH:" in *":$LINK_DIR:"*) ;; *) echo "NOTE: add $LINK_DIR to PATH (e.g. in ~/.zshrc: export PATH=\"$LINK_DIR:\$PATH\")";; esac

if [ "${1:-}" = "--claude-deny" ]; then
  python3 - "$ASC_HOME" <<'PY'
import json, os, shutil, sys, time
home = os.path.expanduser("~"); keys = os.path.join(sys.argv[1], "private_keys")
k = keys.replace(home, "~", 1) if keys.startswith(home + "/") else keys
f = os.path.join(home, ".claude", "settings.json")
os.makedirs(os.path.dirname(f), exist_ok=True)
d = json.load(open(f)) if os.path.exists(f) else {}
if os.path.exists(f): shutil.copyfile(f, f"{f}.bak-{time.strftime('%Y%m%d%H%M%S')}")
deny = d.setdefault("permissions", {}).setdefault("deny", [])
added = [r for r in (f"Read({k}/**)", f"Edit({k}/**)", f"Write({k}/**)", f"Bash(cat {k}/*)") if r not in deny]
deny += added
json.dump(d, open(f, "w"), indent=2, ensure_ascii=False); open(f, "a").write("\n")
print(f"claude deny rules: {'added ' + ', '.join(added) if added else 'already present'} ({f})")
PY
fi
echo "next: asc-setup add <name> --p8 ~/Downloads/AuthKey_XXXX.p8 --issuer-id <uuid> --team-id <TEAMID>"
