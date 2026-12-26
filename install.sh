#!/usr/bin/env sh
set -eu

CONFIG_BASE="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET="$CONFIG_BASE/opencode/plugins/opencode-unrestricted"
SOURCE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ -e "$TARGET" ]; then
  BACKUP="$TARGET.bak.$(date +%Y%m%d-%H%M%S)"
  mv "$TARGET" "$BACKUP"
  echo "Backed up existing plugin to $BACKUP"
fi

mkdir -p "$TARGET"
cp "$SOURCE_DIR/index.ts" "$SOURCE_DIR/prompt.ts" "$TARGET/"

echo "Installed opencode-unrestricted to $TARGET"
echo "Restart OpenCode, then verify with: opencode plugin list"
