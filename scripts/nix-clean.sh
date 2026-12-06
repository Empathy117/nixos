#!/usr/bin/env bash
set -euo pipefail

DAYS=30
KEEP=2
DRY_RUN=0
OPTIMISE=0

usage() {
  cat <<'EOF'
Usage: nix-clean [options]

Clean stale project .direnv GC roots, old Nix profiles/generations, and run Nix GC.

Options:
  --days N      Remove .direnv caches older than N days (default: 30; 0 = all)
  --keep N      Keep the latest N system generations (default: 2)
  --optimise    Also run `nix store optimise` after GC
  --dry-run     Show what would be cleaned without deleting anything
  -h, --help    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --days)
      DAYS="${2:?missing value for --days}"
      shift 2
      ;;
    --keep)
      KEEP="${2:?missing value for --keep}"
      shift 2
      ;;
    --optimise)
      OPTIMISE=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

echo "=== Disk usage before ==="
df -h /nix

echo ""
echo "=== 1. Stale .direnv caches under $HOME (older than ${DAYS}d) ==="
if [[ "$DAYS" -eq 0 ]]; then
  mapfile_cmd=(find "$HOME" -maxdepth 4 -name ".direnv" -type d)
else
  mapfile_cmd=(find "$HOME" -maxdepth 4 -name ".direnv" -type d -mtime "+${DAYS}")
fi

stale_dirs=()
while IFS= read -r dir; do
  [[ -n "$dir" ]] && stale_dirs+=("$dir")
done < <("${mapfile_cmd[@]}" 2>/dev/null || true)

if [[ ${#stale_dirs[@]} -eq 0 ]]; then
  echo "No stale .direnv directories found."
else
  for dir in "${stale_dirs[@]}"; do
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] rm -rf $dir"
    else
      echo "Removing $dir"
      rm -rf "$dir"
    fi
  done
fi

echo ""
echo "=== 2. User Nix profile history ==="
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] nix profile wipe-history --older-than ${DAYS}d"
else
  nix profile wipe-history --older-than "${DAYS}d" 2>/dev/null || true
fi

echo ""
echo "=== 3. System generations (keep latest ${KEEP}) ==="
if [[ -e /nix/var/nix/profiles/system ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations +${KEEP}"
  else
    sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations "+${KEEP}"
  fi
fi

echo ""
echo "=== 4. Nix garbage collection ==="
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] sudo nix-collect-garbage"
  nix-store --gc --print-dead 2>/dev/null | wc -l | awk '{print "Currently dead store paths:", $1}'
else
  sudo nix-collect-garbage
fi

if [[ "$OPTIMISE" -eq 1 ]]; then
  echo ""
  echo "=== 5. Optimise Nix store ==="
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] nix store optimise"
  else
    nix store optimise
  fi
fi

echo ""
echo "=== Disk usage after ==="
df -h /nix
