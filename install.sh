#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DST="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
[[ -f "$DIR/.env" ]] && { set -a; source "$DIR/.env"; set +a; }
> "$DIR/.env.tmp"
while IFS= read -r l || [[ -n "$l" ]]; do
  [[ -z "$l" || "$l" =~ ^# ]] && { echo "$l" >> "$DIR/.env.tmp"; continue; }
  K="${l%%=*}"; D="${l#*=}"; D="${D/\/home\/user/$HOME}"; C="${!K:-$D}"
  if [[ "${1:-}" != "--non-interactive" ]]; then read -rp "$K [$C]: " V </dev/tty; V="${V:-$C}"; else V="$C"; fi
  echo "$K=$V" >> "$DIR/.env.tmp"; export "$K=$V"
done < "$DIR/.env.example"
mv "$DIR/.env.tmp" "$DIR/.env"; chmod 600 "$DIR/.env"
[[ -d "$DST" ]] && tar -czf "/tmp/opencode-bak-$(date +%s).tar.gz" -C "$(dirname "$DST")" "$(basename "$DST")"
python3 -c 'import sys,shutil,pathlib;s,d,e=map(pathlib.Path,sys.argv[1:]);v=dict(l.split("=",1) for l in e.read_text().splitlines() if "=" in l and not l.startswith("#"));[p.is_dir() and (d/p.relative_to(s)).mkdir(parents=True,exist_ok=True) or (p.is_file() and ((d/p.relative_to(s)).parent.mkdir(parents=True,exist_ok=True),(d/p.relative_to(s)).write_text(sum([[t:=p.read_text()],[t:=t.replace(f"{{{{{k}}}}}",val) for k,val in v.items()]][-1],"" if False else t)))) for p in s.rglob("*")]' "$DIR/template" "$DST" "$DIR/.env"
echo "✅ Установлено в $DST"
