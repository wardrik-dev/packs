# ci-fixer

Explains each failed CI run on your GitHub repository within minutes. When the fix is small and
clear, it makes it on a branch with Claude Code and tells you the branch. You push and merge.

```sh
rik pack install ci-fixer
```

## What you need

- The `claude` harness in your `config.yaml`. See
  [Harnesses](https://docs.wardrik.tech/build/harnesses/).
- A checkout of the repository on this machine. The pack adds it to `checkouts`.
- A GitHub account. The installer connects it the first time the agent needs it.
- A webhook on the repository that sends workflow runs to the agent:
  1. Make a random secret, for example with `openssl rand -hex 32`, and give it to the installer
     as `CI_HOOK_SECRET`.
  2. In the repository on GitHub, open Settings, then Webhooks, and add a webhook.
  3. Set its payload URL to `BASE_URL/v1/hooks/AGENT_ID/ci`. `BASE_URL` is your deployment's
     public address, and `wardrik agent show ci-fixer` shows the agent's ID.
  4. Set its content type to `application/json`, and its secret to the same secret.
  5. Choose "Let me select individual events", and select only Workflow runs.

  GitHub signs each webhook with the secret, and the agent ignores a webhook that isn't signed
  with it. Only failed runs start the agent.

## What it does

- Reads each failed run's jobs and logs, and says the cause with the failing step and the link.
- Says when a failure looks flaky, and proposes a re-run.
- Fixes small failures on a branch named `fix-<run id>`, and runs the failing test there.
- Keeps `MEMORY.md`: flaky tests, and what fixed past failures.

## What it does without asking

- Reads runs, logs, issues and code.
- Works in its own worktree with Claude Code, and commits there.
- Writes and edits `MEMORY.md`.

## What it asks first

- Re-running CI, commenting, or opening a pull request.
- Anything else that changes GitHub.

## What it never does

- Pushes or force-pushes, skips commit signing, merges, or deletes anything.

## Budget

3,000,000 tokens a day. It stops when the budget runs out.
