#!/usr/bin/env bash
set -euo pipefail

# Link the Binding of Isaac mods in isaac-mods/ into the game's mods folder.
#
#   bash install-isaac-mods.sh            link every mod (safe to re-run)
#   bash install-isaac-mods.sh --status   show whether each mod is linked
#
# Mods are symlinked, so edits in the repo are what the game loads on its next
# launch. A different folder already in the game's mods folder is moved to
# <game>/mods-backup/ first. Set ISAAC_DIR if the game is not in a Steam library this
# script finds on its own.

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mods_src="$repo_dir/isaac-mods"
game_name="The Binding of Isaac Rebirth"

find_game() {
  if [ -n "${ISAAC_DIR:-}" ]; then
    echo "$ISAAC_DIR"
    return 0
  fi
  local root vdf lib
  for root in "$HOME/.local/share/Steam" "$HOME/.steam/steam" \
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
    [ -d "$root/steamapps" ] || continue
    vdf="$root/steamapps/libraryfolders.vdf"
    {
      echo "$root"
      [ -f "$vdf" ] && sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"$/\1/p' "$vdf"
    } | while IFS= read -r lib; do
      if [ -d "$lib/steamapps/common/$game_name" ]; then
        echo "$lib/steamapps/common/$game_name"
        break
      fi
    done
  done | head -n 1
}

game_dir="$(find_game)"
if [ -z "$game_dir" ] || [ ! -d "$game_dir" ]; then
  echo "Could not find \"$game_name\". Set ISAAC_DIR to its folder." >&2
  exit 1
fi
mods_dst="$game_dir/mods"
# Not inside mods/, or the game would load the backup as a second copy.
backup_dir="$game_dir/mods-backup"
mkdir -p "$mods_dst"

mode="${1:-install}"
for src in "$mods_src"/*/; do
  src="${src%/}"
  name="$(basename "$src")"
  dst="$mods_dst/$name"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
    echo "ok       $name"
    continue
  fi
  if [ "$mode" = "--status" ]; then
    echo "missing  $name"
    continue
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$backup_dir"
    backup_dir="$(mktemp -d "$backup_dir/install.XXXXXXXX")"
    mv "$dst" "$backup_dir/$name"
    echo "backup   $name -> $backup_dir/$name"
  fi
  ln -s "$src" "$dst"
  echo "linked   $name"
done
