#!/usr/bin/env bash
# Instala el harness Specboot en el proyecto actual (ejecutar desde la raíz del proyecto).
#   curl -fsSL https://raw.githubusercontent.com/hectormadrigal-whitebox/specboot-harness/main/install.sh | bash
# Variables opcionales: PROJECT_NAME, PROJECT_SLUG, SPECBOOT_SRC (carpeta local con el repo, para pruebas).
set -euo pipefail

REPO_URL="https://github.com/hectormadrigal-whitebox/specboot-harness.git"
TARGET="$(pwd)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if [ -n "${SPECBOOT_SRC:-}" ]; then
  src="$SPECBOOT_SRC/harness"
else
  command -v git >/dev/null || { echo "Hace falta git." >&2; exit 1; }
  git clone --depth 1 --quiet "$REPO_URL" "$tmp/repo"
  src="$tmp/repo/harness"
fi
[ -d "$src" ] || { echo "No encuentro la carpeta harness en el origen." >&2; exit 1; }

ask() { # ask VAR "pregunta" "valor por defecto"
  local var="$1" q="$2" def="$3" val=""
  if [ -n "${!var:-}" ]; then return; fi
  if [ -r /dev/tty ]; then read -r -p "$q [$def]: " val </dev/tty || true; fi
  printf -v "$var" '%s' "${val:-$def}"
}

default_name="$(basename "$TARGET")"
ask PROJECT_NAME "Nombre del proyecto" "$default_name"
default_slug="$(printf '%s' "$PROJECT_NAME" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')"
ask PROJECT_SLUG "Slug (para ramas y worktrees)" "$default_slug"

copied=0; skipped=()
while IFS= read -r -d '' f; do
  rel="${f#"$src"/}"
  dest="$TARGET/$rel"
  if [ -e "$dest" ]; then
    skipped+=("$rel"); continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp -p "$f" "$dest"
  if grep -qI '{{PROJECT_' "$dest"; then
    esc_name="$(printf '%s' "$PROJECT_NAME" | sed 's/[&|\\]/\\&/g')"
    esc_slug="$(printf '%s' "$PROJECT_SLUG" | sed 's/[&|\\]/\\&/g')"
    sed -i.bak -e "s|{{PROJECT_NAME}}|$esc_name|g" -e "s|{{PROJECT_SLUG}}|$esc_slug|g" "$dest" && rm -f "$dest.bak"
  fi
  copied=$((copied + 1))
done < <(find "$src" -type f -print0)

echo "Specboot instalado en $TARGET: $copied archivos copiados."
if [ "${#skipped[@]}" -gt 0 ]; then
  echo "No he tocado ${#skipped[@]} archivos que ya existían:"
  printf '  - %s\n' "${skipped[@]}"
fi
echo
echo "Siguiente paso: rellena el bloque context: de openspec/config.yaml y revisa CLAUDE.md."
