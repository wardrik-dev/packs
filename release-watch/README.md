# release-watch

Reads new releases of the projects you depend on, and says which ones change your work: breaking
changes, deprecations, security fixes and features you could use. Quiet when nothing matters.

It needs no accounts or keys. GitHub's release feeds are public.

```sh
rik pack install release-watch
```

## What it does

- After install, it sets a trigger that reads each repository's release feed every two hours.
- For each new release, it keeps only what changes your work, one line each with the link.
- Each Monday, it checks the open items in `WATCHING.md`, such as a version you hold back until a
  fix ships, and says which can be closed.

Tell it about a new repository or an open item, and it updates `WATCHING.md` and its trigger.

## What it does without asking

- Reads feeds, and its own definition.
- Writes and edits the files in its own workspace, such as `WATCHING.md`.
- Sets its own triggers, before it has read any release.

## What it asks first

- Changing a trigger after it has read a release. A release note can't change what it watches.
- Anything else that changes something.

## What it never does

- Deletes a file, or removes a trigger.

## Budget

500,000 tokens a day. It stops when the budget runs out.
