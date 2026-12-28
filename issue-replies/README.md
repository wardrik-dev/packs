# issue-replies

Answers each new issue on your GitHub repository within minutes. It links duplicates, answers
questions from your docs, and asks for what a bug report is missing. A judge holds any reply you'd
want to see first.

```sh
rik pack install issue-replies
```

## What you need

- A GitHub account. The installer connects it the first time the agent needs it.
- A webhook on the repository that sends issues to the agent:
  1. Make a random secret, for example with `openssl rand -hex 32`, and give it to the installer
     as `ISSUES_HOOK_SECRET`.
  2. In the repository on GitHub, open Settings, then Webhooks, and add a webhook.
  3. Set its payload URL to `BASE_URL/v1/hooks/AGENT_ID/issues`. `BASE_URL` is your deployment's
     public address, and `wardrik agent show issue-replies` shows the agent's ID.
  4. Set its content type to `application/json`, and its secret to the same secret.
  5. Choose "Let me select individual events", and select only Issues.

  GitHub signs each webhook with the secret, and the agent ignores a webhook that isn't signed
  with it. Only newly opened issues start the agent.
- A TypeSafe API key for the judge. Without one, every comment asks you first.

## What it does

- Replies once to each new issue: a link to a duplicate, an answer from the docs, a request for
  the version and steps, or a thank-you saying you'll look.
- Keeps `PROJECT.md`: where the docs are, common questions, and known workarounds.

## How auto-reply stays safe

A comment on a new issue in your repository posts on its own, unless the judge holds it for you.
The judge holds a comment that promises a fix or a date, guesses at a cause, is curt, or says
anything the docs and code don't back.

The comment rule names your repository, so a comment anywhere else asks.

## What it does without asking

- Reads issues, code and docs.
- Comments on issues in your repository, unless the judge holds the comment.
- Writes and edits the files in its own workspace, such as `PROJECT.md`.

## What it asks first

- Comments the judge holds.
- Labels, issue changes, and anything else that changes GitHub.

## What it never does

- Merges, or deletes anything.

## Tools it relies on

`add_issue_comment` from GitHub's own MCP server, or `GITHUB_CREATE_AN_ISSUE_COMMENT` from a broker
such as Composio, both with `owner` and `repo`. If a tool is renamed, comments ask until the policy
is updated.

## Budget

500,000 tokens a day. It stops when the budget runs out.
