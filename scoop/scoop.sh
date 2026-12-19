#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCOOPFILE="${SCOOPFILE:-$SCRIPT_DIR/scoopfile.json}"

usage() {
  cat <<EOF
Usage: $(basename "$0") [-i|--install <app>... | -u|--uninstall <app>...]

  (引数なし)                 scoopfile.json を更新する
  -i, --install <app>...     アプリをインストールして scoopfile.json を更新する
  -u, --uninstall <app>...   アプリをアンインストールして scoopfile.json を更新する
  -h, --help                 このヘルプを表示する
EOF
}

scoop_root() {
  if [ -n "${SCOOP:-}" ]; then
    cygpath -u "$SCOOP"
  else
    echo "$HOME/scoop"
  fi
}

is_installed() {
  local name="${1##*/}"
  name="${name%%@*}"
  [ -d "$(scoop_root)/apps/$name/current" ]
}

verify() {
  local cmd="$1" failed=0 app
  shift
  for app in "$@"; do
    case "$app" in -*) continue ;; esac
    if [ "$cmd" = install ] && ! is_installed "$app"; then
      echo "インストールに失敗しました: $app" >&2
      failed=1
    elif [ "$cmd" = uninstall ] && is_installed "$app"; then
      echo "アンインストールに失敗しました: $app" >&2
      failed=1
    fi
  done
  if [ "$failed" -ne 0 ]; then
    echo "scoopfile.json は更新しません" >&2
    exit 1
  fi
}

export_scoopfile() {
  local tmp
  tmp="$(mktemp)"
  if ! powershell.exe -NoProfile -Command \
    '[Console]::OutputEncoding = [Text.Encoding]::UTF8; scoop export' > "$tmp"; then
    rm -f "$tmp"
    echo "scoop export に失敗しました" >&2
    exit 1
  fi
  mv "$tmp" "$SCOOPFILE"
  echo "更新しました: $SCOOPFILE"
}

case "${1:-}" in
  "")
    ;;
  -i|--install|-u|--uninstall)
    if [ $# -lt 2 ]; then
      usage >&2
      exit 1
    fi
    case "$1" in
      -i|--install) cmd=install ;;
      *) cmd=uninstall ;;
    esac
    shift
    scoop "$cmd" "$@" || true
    verify "$cmd" "$@"
    ;;
  -h|--help)
    usage
    exit 0
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac

export_scoopfile
