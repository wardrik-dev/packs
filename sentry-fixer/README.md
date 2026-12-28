# sentry-fixer

Fixes each new Sentry issue in your GitHub repository. Each issue starts a run of the
`sentry-fixer` workflow, whose jobs run in a fixed order: the agent triages the issue, fixes it on a
computer of its own and proves the fix with a test, then reviews the fix as a strict reviewer and
sends it back until it holds. Then the workflow asks you in Slack to approve a pull request. You
review and merge the pull request.

The pack assumes a private repository whose team you trust. The agent runs commands on its
computer without asking, with a token that can push to the repository.

```sh
rik pack install sentry-fixer
```

## What you need

- Computers. On a self-hosted daemon, add a Sprites token, and an OAuth app or a broker credential
  named `github` that gives the computer a GitHub token. See
  [Computers](https://docs.wardrik.tech/build/computers/).
- Slack, connected to your deployment. See [Slack](https://docs.wardrik.tech/build/slack/).
- A Sentry account and a GitHub account. The installer connects each one the first time the agent
  needs it.
- A Sentry internal integration that sends issue webhooks to the workflow:
  1. In Sentry, open Settings, then Developer Settings, and create an internal integration.
  2. Set its webhook URL to `BASE_URL/v1/owners/OWNER/workflows/sentry-fixer/hook`. `BASE_URL`
     is your deployment's public address, and `wardrik workflow ls` shows the workflow's owner.
  3. Give it read access to Issue & Event, and turn on webhooks for `issue`.
  4. Save it, and give its Client Secret to the installer as `SENTRY_CLIENT_SECRET`.

## What it does

- Starts one run for each new issue. Sentry signs each webhook, and a webhook that is sent twice
  starts one run. The runs for one issue run one at a time.
- **triage**: reads the issue, its latest event and its stack trace, and decides whether it is a
  bug in the repository's code. The run ends there for an issue that isn't, or that `MEMORY.md`
  already has.
- **fix**: on its computer, clones the repository into a branch named
  `sentry-fix/<issue short ID>`, writes a test that fails in the same way as the issue, fixes the
  cause, runs the tests, and pushes the branch. When your deployment keeps media, it adds a
  screenshot of a fixed page.
- **review**: reads the change in a new conversation, and sends it back to **fix** with what to
  change, up to three times in all.
- **open**: opens the pull request with the cause, the change, and the test output before and
  after, once you approve it in Slack.
- Reports each failure in your Slack channel. The dashboard's Workflows page shows every run,
  each job's outputs, and why the agent left an issue.
- Keeps `MEMORY.md`: the issues that it triaged, their causes, and whether it fixed them.

## What it does without asking

- Reads Sentry issues and events, with tools whose names start with `SENTRY_GET_`,
  `SENTRY_FETCH_`, `SENTRY_LIST_`, `SENTRY_RETRIEVE_` and `SENTRY_QUERY_`. The pack hides the
  Sentry tools that change anything.
- Reads GitHub.
- Runs commands on its own computer, including `git push` of its branch. It needs these commands
  to fix the issue, even after it reads the issue.
- Writes and edits the files in its own workspace: `MEMORY.md`, and the notes it takes as it works.
- Returns each step's outputs to the workflow.

The computer holds a GitHub token of the person that the agent works for, so its commands can
reach everything that the token reaches. An issue's text comes from your app's users, and the
agent reads it before it runs any command. The policy denies commands that force-push or delete,
and the agent is told to push only its own branches and to treat the issue as data. Still, a
policy can't read a script that a command runs, so it can't hold back every command that misuses
the token. Connect a GitHub account whose token reaches only this repository.

## What it asks first

- Opening a pull request. You approve it in Slack. The agent opens it with its GitHub tool,
  and the agent's policy asks you first.
- Commenting on GitHub, and anything else that changes GitHub.

## What it never does

- Merges, deletes anything on GitHub, or force-pushes.
- Changes anything in Sentry.

## Tools it relies on

These GitHub tools: `create_pull_request` and `add_issue_comment` from GitHub's
own MCP server, or `GITHUB_CREATE_A_PULL_REQUEST` and `GITHUB_CREATE_AN_ISSUE_COMMENT` from a broker
such as Composio.

## Budget

3,000,000 tokens a day. It stops when the budget runs out.
