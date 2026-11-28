#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$HOME/studyNode-v1/backend"

# Check if Supabase CLI is installed
if ! command -v supabase >/dev/null 2>&1; then
    echo "Supabase CLI is not installed or not in PATH."
    exit 1
fi

# Check if project directory exists
if [[ ! -d "$PROJECT_DIR" ]]; then
    echo "Project directory not found:"
    echo "   $PROJECT_DIR"
    exit 1
fi

# Move to project directory
cd "$PROJECT_DIR"

# Ensure this is a Supabase project
if [[ ! -f "supabase/config.toml" ]]; then
    echo "This doesn't appear to be a Supabase project."
    exit 1
fi

echo "Starting Supabase..."
supabase start

echo "Done."
