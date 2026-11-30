#!/usr/bin/env bash
set -euo pipefail

declare -A SUBTREE_REPOS=(
    [portos]="rtos/portos|git@github.com:magot-mj/portos.git|main"
)

usage() {
    cat <<EOF
Usage: $0 <add|pull|push|list> [name] [branch]

Commands:
  list                  Show configured subtrees
  add  <name> [branch]  Import a subtree for the first time (--squash)
  pull <name> [branch]  Pull upstream changes into prefix (--squash)
  push <name> [branch]  Push local prefix changes to upstream branch
EOF
    exit 1
}

require_clean_tree() {
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "Error: working tree has uncommitted changes. Commit or stash first." >&2
        exit 1
    fi
}

cmd="${1:-}"
[[ -z "$cmd" ]] && usage

# git subtree must run from the repository root
cd "$(git rev-parse --show-toplevel)"

if [[ "$cmd" == "list" ]]; then
    for key in "${!SUBTREE_REPOS[@]}"; do
        IFS='|' read -r prefix repo branch <<< "${SUBTREE_REPOS[$key]}"
        printf "%-12s %-20s %s (%s)\n" "$key" "$prefix" "$repo" "$branch"
    done | sort
    exit 0
fi

name="${2:-}"
if [[ -z "$name" || ! -v SUBTREE_REPOS["$name"] ]]; then
    echo "Error: unknown subtree '${name}'. Run '$0 list' to see valid names." >&2
    exit 1
fi

IFS='|' read -r prefix repo default_branch <<< "${SUBTREE_REPOS[$name]}"
branch="${3:-$default_branch}"

case "$cmd" in
    add)
        require_clean_tree
        [[ -e "$prefix" ]] && { echo "Error: '$prefix' already exists." >&2; exit 1; }
        git subtree add --prefix="$prefix" "$repo" "$branch" --squash
        ;;
    pull)
        require_clean_tree
        [[ ! -d "$prefix" ]] && { echo "Error: '$prefix' not found. Run 'add' first." >&2; exit 1; }
        git subtree pull --prefix="$prefix" "$repo" "$branch" --squash
        ;;
    push)
        require_clean_tree
        [[ ! -d "$prefix" ]] && { echo "Error: '$prefix' not found." >&2; exit 1; }
        git subtree push --prefix="$prefix" "$repo" "$branch"
        ;;
    *)
        usage
        ;;
esac