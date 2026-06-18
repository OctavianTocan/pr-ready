# Changelog

## 1.0.0 — 2026-06-18

- Initial release.
- `scripts/pr-ready.sh`: request reviewers and/or apply a `ready for review` label on a PR.
- Friendly names (e.g. "Alex", "Sam") resolved live against repo collaborator logins;
  ambiguous/unknown names exit non-zero with candidates for the agent to disambiguate.
- Handles tag-only, ready-only, or both; targets the current branch's PR or an explicit `--pr`.
