# issue-replies

Answers each new issue on your GitHub repository within minutes. It links duplicates, answers
questions from your docs, and asks for what a bug report is missing. A judge holds any reply you'd
want to see first.

```sh
rik install issue-replies
```

## What you need

- A GitHub credential named `github`, from an OAuth app or a token. See
  [Accounts](https://docs.wardrik.tech/build/accounts/).
- A webhook on the repository. After install, the agent says its URL.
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
- Writes and edits `PROJECT.md`.

## What it asks first

- Comments the judge holds.
- Labels, issue changes, and anything else that changes GitHub.

## What it never does

- Merges, or deletes anything.

## Tools it relies on

The policy names the GitHub MCP server's `add_issue_comment`. If a new version of the server
renames it, comments ask until the policy is updated.

## Budget

500,000 tokens a day. It stops when the budget runs out.
