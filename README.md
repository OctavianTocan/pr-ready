# pr-ready

An agent skill to **tag reviewers on a GitHub PR and/or mark it ready for review** in one
step. Say "tag Alex and Sam and mark it ready" and the agent resolves the friendly names
to GitHub logins (live, against the repo's collaborators — no stored map) and does the rest.

## Install

```bash
npx skills add OctavianTocan/pr-ready
```

Or from a local path:

```bash
npx skills add ~/.agents/skills/pr-ready --list
```

## Use

Talk to your agent naturally:

- "Tag Alex on the PR"
- "Add Sam as a reviewer and mark #2713 ready for review"
- "Mark this PR ready for review"

Or run the script directly from inside a repo:

```bash
scripts/pr-ready.sh [--pr <n>] [--reviewer <name|login>]... [--ready]
```

| Flag | Meaning |
|------|---------|
| `--pr <n>` | Target PR (default: current branch's PR) |
| `--reviewer <name>` | Request a reviewer; repeatable; friendly names resolved live |
| `--ready` | Add the `ready for review` label (created if missing) |
| `--label <name>` | Override the label name (implies `--ready`) |

It prints a JSON summary of the PR url, requested reviewers, and labels.

## Requirements

- [`gh`](https://cli.github.com/) authenticated with access to the repo.
- Run from inside the target git repository.

## Notes

Name resolution is live and scoped to repo collaborators, so no colleague handles are stored
in this skill. Ambiguous or unknown names exit non-zero with candidate logins so the agent
can disambiguate instead of tagging a stranger.

## License

MIT — see [LICENSE](LICENSE).
