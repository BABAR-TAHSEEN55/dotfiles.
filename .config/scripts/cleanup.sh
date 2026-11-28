

#!/usr/bin/env bash

# Folder to clean
TARGET="$HOME/zips/sessions"

# Safety check
if [ -d "$TARGET" ]; then
  rm -rf "$TARGET"/*
else
  echo "Directory not found: $TARGET"
fi
