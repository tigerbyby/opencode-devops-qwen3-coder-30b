#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DST="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"

[[ -f "$DIR/.env" ]] && { set -a; source "$DIR/.env"; set +a; }

> "$DIR/.env.tmp"
while IFS= read -r l || [[ -n "$l" ]]; do
  [[ -z "$l" || "$l" =~ ^# ]] && { echo "$l" >> "$DIR/.env.tmp"; continue; }
  K="${l%%=*}"; D="${l#*=}"; D="${D/\/home\/user/$HOME}"; C="${!K:-$D}"
  if [[ "${1:-}" != "--non-interactive" ]]; then
    read -rp "$K [$C]: " V </dev/tty
    V="${V:-$C}"
  else
    V="$C"
  fi
  echo "$K=$V" >> "$DIR/.env.tmp"
  export "$KEY=$V" 2>/dev/null || export "$K=$V"
done < "$DIR/.env.example"

mv "$DIR/.env.tmp" "$DIR/.env"
chmod 600 "$DIR/.env"

[[ -d "$DST" ]] && tar -czf "/tmp/opencode-bak-$(date +%s).tar.gz" -C "$(dirname "$DST")" "$(basename "$DST")"
mkdir -p "$DST"

python3 - "$DIR/template" "$DST" "$DIR/.env" << 'PY'
import sys, shutil, pathlib

src, dst, env_file = map(pathlib.Path, sys.argv[1:4])
env_vars = {}
for line in env_file.read_text(encoding="utf-8").splitlines():
    if line and not line.startswith("#") and "=" in line:
        k, v = line.split("=", 1)
        env_vars[k.strip()] = v.strip()

for p in src.rglob("*"):
    target = dst / p.relative_to(src)
    if p.is_dir():
        target.mkdir(parents=True, exist_ok=True)
    elif p.is_file():
        target.parent.mkdir(parents=True, exist_ok=True)
        try:
            text = p.read_text(encoding="utf-8")
            for k, val in env_vars.items():
                text = text.replace(f"{{{{{k}}}}}", val)
            target.write_text(text, encoding="utf-8")
            if p.suffix == ".sh":
                target.chmod(0o755)
        except UnicodeDecodeError:
            shutil.copy2(p, target)
PY

echo "✅ Установлено в $DST"
