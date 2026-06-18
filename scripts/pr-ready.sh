#!/usr/bin/env bash
# pr-ready.sh — request reviewers on a GitHub PR and/or mark it ready for review.
#
# Usage:
#   pr-ready.sh [--pr <number>] [--reviewer <name|login>]... [--ready] [--label <name>]
#
# --pr <n>        Target PR. Default: the PR for the current branch.
# --reviewer X    Add X as a requested reviewer (repeatable). X may be a friendly
#                 first name (e.g. "Alex") or a GitHub login; it is resolved live
#                 against the repo's collaborators. Ambiguous/unknown names exit
#                 non-zero with the candidate logins so the caller can disambiguate.
# --ready         Add the "ready for review" label (created if it does not exist).
# --label <name>  Override the label name (implies --ready). Default "ready for review".
#
# Requires: gh (authenticated), run from inside the target repo. Prints a JSON
# summary (url, labels, reviewers) on success.
set -euo pipefail

PR=""
REVIEWERS=()
READY=0
LABEL="ready for review"

while [ $# -gt 0 ]; do
  case "$1" in
    --pr) PR="${2:?--pr needs a value}"; shift 2 ;;
    --reviewer) REVIEWERS+=("${2:?--reviewer needs a value}"); shift 2 ;;
    --ready) READY=1; shift ;;
    --label) LABEL="${2:?--label needs a value}"; READY=1; shift 2 ;;
    -h|--help) awk 'NR>1{ if(/^#/){sub(/^# ?/,"");print} else exit }' "$0"; exit 0 ;;
    *) echo "pr-ready: unknown argument: $1" >&2; exit 1 ;;
  esac
done

command -v gh >/dev/null || { echo "pr-ready: gh CLI not found" >&2; exit 2; }

REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner) \
  || { echo "pr-ready: not in a GitHub repo (run from the repo)" >&2; exit 2; }

if [ -z "$PR" ]; then
  PR=$(gh pr view --json number --jq .number 2>/dev/null) \
    || { echo "pr-ready: no PR for the current branch; pass --pr <number>" >&2; exit 1; }
fi

# Collaborator logins, one paginated call, used to resolve friendly names.
COLLABS=$(gh api "repos/$REPO/collaborators" --paginate --jq '.[].login' 2>/dev/null || true)

# resolve <name> -> prints a single GitHub login on stdout, or exits 3 (ambiguous) / 4 (none).
resolve() {
  local name="$1" lc matches count
  lc=$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')
  # 1. exact collaborator login (case-insensitive)
  if printf '%s\n' "$COLLABS" | grep -qix -- "$name"; then printf '%s' "$name"; return 0; fi
  # 2. substring match against collaborator logins (e.g. "alex" -> "alexsmith")
  matches=$(printf '%s\n' "$COLLABS" | grep -i -- "$lc" || true)
  count=$(printf '%s' "$matches" | grep -c . || true)
  if [ "$count" -eq 1 ]; then printf '%s' "$matches"; return 0; fi
  if [ "$count" -gt 1 ]; then
    echo "pr-ready: '$name' is ambiguous -> $(printf '%s' "$matches" | paste -sd, -). Re-run with the exact login." >&2
    return 3
  fi
  echo "pr-ready: no collaborator login matches '$name'. Resolve the GitHub login and pass it directly." >&2
  return 4
}

RESOLVED=()
for r in ${REVIEWERS[@]+"${REVIEWERS[@]}"}; do
  [ -z "$r" ] && continue
  login=$(resolve "$r")
  RESOLVED+=("$login")
done

# Request reviewers.
if [ "${#RESOLVED[@]}" -gt 0 ]; then
  args=()
  for l in "${RESOLVED[@]}"; do args+=(--add-reviewer "$l"); done
  gh pr edit "$PR" "${args[@]}" >/dev/null
  echo "pr-ready: requested reviewers: ${RESOLVED[*]}" >&2
fi

# Mark ready for review (create the label if missing — harmless if it exists).
if [ "$READY" -eq 1 ]; then
  gh label create "$LABEL" --color 0E8A16 --description "PR is ready for review" >/dev/null 2>&1 || true
  gh pr edit "$PR" --add-label "$LABEL" >/dev/null
  echo "pr-ready: added label '$LABEL'" >&2
fi

# Report final state as JSON.
gh pr view "$PR" --json url,labels,reviewRequests \
  --jq '{url, labels: [.labels[].name], reviewers: [.reviewRequests[].login]}'
