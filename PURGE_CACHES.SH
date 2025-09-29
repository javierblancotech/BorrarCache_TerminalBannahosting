#!/usr/bin/env bash
# Purga segura de CACHÉS en cuentas cPanel/WordPress
# Uso: bash purge_caches.sh [--dry-run]

set -u
DRY_RUN=0
[ "${1-}" = "--dry-run" ] && DRY_RUN=1

log() { printf '%s\n' "$*" >&2; }

purge_dir_content() {
  local d="$1"
  [ -d "$d" ] || return 0
  if [ "$DRY_RUN" -eq 1 ]; then
    log "[dry-run] $d"
    find "$d" -mindepth 1 -print0 | xargs -0 -r -I{} printf '[dry-run] would remove: %s\n' "{}"
    return 0
  fi
  chmod -R u+w "$d" 2>/dev/null || true
  find "$d" -mindepth 1 -print0 | xargs -0 -r rm -rf --
}

log "== Purga de caches iniciada (dry-run=$DRY_RUN) =="

# 1) Bases de la cuenta
for base in "$HOME/tmp" "$HOME/.cpanel/caches" "$HOME/.cagefs/tmp"; do
  if [ -d "$base" ]; then
    log "-- Base: $base"
    purge_dir_content "$base"
  fi
done

# 2) LiteSpeed en raíz (lscache, lscache_*)
for d in "$HOME"/lscache "$HOME"/lscache_*; do
  [ -d "$d" ] || continue
  log "-- LiteSpeed root: $d"
  purge_dir_content "$d"
done

# 3) WordPress caches
for pat in "*/wp-content/cache" "*/wp-content/uploads/cache" "*/wp-content/litespeed"; do
  # sin process substitution; compatible cPanel
  find "$HOME" -type d -path "$pat" -print0 \
  | while IFS= read -r -d '' d; do
      log "-- WP cache: $d"
      purge_dir_content "$d"
    done
done

# 4) Elimina directorios vacíos residuales SOLO bajo rutas de cache
if [ "$DRY_RUN" -eq 0 ]; then
  for pat in "*/wp-content/cache/*" "*/wp-content/uploads/cache/*" "*/wp-content/litespeed/*"; do
    find "$HOME" -type d -path "$pat" -depth -empty -delete 2>/dev/null
  done
fi

log "== Purga de caches finalizada =="
