#!/usr/bin/env bash
set -euo pipefail


RED="\033[0;31m"
GREEN="\033[0;32m"
BLUE="\033[0;34m"
YELLOW="\033[1;33m"
NC="\033[0m"


error() {
    echo -e "${RED}❌ $1${NC}"
    exit 1
}

info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

success() {
    echo -e "${GREEN}✔ $1${NC}"
}

warn() {
    echo -e "${YELLOW}⚠ $1${NC}"
}


check_dependencies() {
    command -v gh >/dev/null || error "GitHub CLI not installed"
    command -v git >/dev/null || error "Git not installed"

    if ! gh auth status >/dev/null 2>&1; then
        error "Not logged into GitHub CLI. Run: gh auth login"
    fi
}

check_existing_remote() {
    if git remote get-url origin >/dev/null 2>&1; then
        error "Remote 'origin' already exists"
    fi
}

init_git_repo() {
    if [[ ! -d .git ]]; then
        read -rp "Branch name [main]: " branch
        branch="${branch:-main}"

        info "Initializing Git repository..."
        git init -b "$branch"
    fi
}

commit_if_needed() {
    if [[ -n "$(git status --porcelain)" ]]; then
        info "Staging files..."
        git add .

        info "Creating initial commit..."
        git commit -m "Initial commit"
    else
        warn "Nothing to commit"
    fi
}

prompt_repo_details() {
    default_name="$(basename "$PWD")"

    read -rp "Repository name [$default_name]: " repo_name
    repo_name="${repo_name:-$default_name}"

    read -rp "Description (optional): " repo_desc

    while true; do
        read -rp "Make repository public? (y/n): " vis
        case "$vis" in
            y|Y) visibility="public"; break ;;
            n|N) visibility="private"; break ;;
            *) warn "Please enter y or n." ;;
        esac
    done
}

confirm_creation() {
    echo
    echo "Repository Details"
    echo "-------------------"
    echo "Name       : $repo_name"
    echo "Visibility : $visibility"
    echo "Description: ${repo_desc:-None}"
    echo

    read -rp "Create repository? (y/n): " confirm
    [[ "$confirm" =~ ^[yY]$ ]] || error "Aborted by user"
}

create_repo() {
    info "Creating GitHub repository..."

    gh repo create "$repo_name" \
        --"$visibility" \
        --description "$repo_desc" \
        --source=. \
        --remote=origin \
        --push

    repo_url=$(gh repo view --json url -q .url)

    success "Repository created successfully!"
    echo -e " ${GREEN}${repo_url}${NC}"
}


main() {
    check_dependencies
    check_existing_remote
    init_git_repo
    commit_if_needed
    prompt_repo_details
    confirm_creation
    create_repo
}

main
