# Pack format

A pack is a folder at the top of this repository with a `pack.yaml` in it. The folder's name is
the pack's name, and the name `rik install` takes.

```
release-watch/
  pack.yaml                    what the pack is, what it asks you, and what it needs
  README.md                    what it does and what it may do without asking
  agents/release-watch.md      agent files, as the daemon reads them
  policies/release-watch.yaml  policies, as the daemon reads them
  files/release-watch/         files copied into that agent's workspace
```

The agent and policy files are the files the daemon reads from `~/.config/wardrik`. See
[Agent files](https://docs.wardrik.tech/reference/agent-files/) and
[Policies](https://docs.wardrik.tech/reference/policies/). A pack only adds `pack.yaml`, the
`files/` folder and a few placeholders.

The installer saves each part through Wardrik's operations, so the same pack installs on a
self-hosted daemon with `rik install` and on Wardrik Cloud.

## pack.yaml

```yaml
name: inbox-replies
version: 0.2.0
summary: Triages your inboxes each weekday morning, and answers routine mail in your voice.
wardrik: 0.1.16

inputs:
  - name: voice
    ask: How do you write email? Two or three sentences.
    example: Short, plain replies, first person, to the point in the first line.

needs:
  secrets:
    - name: TYPESAFE_API_KEY
      for: api_key
      ask: A TypeSafe API key, for the judge that checks each reply sounds like you.
  accounts:
    mail:
      about: A Gmail account the agent reads and replies from.
      app: gmail
      many: true
      server: {gated: [GMAIL_SEND_*, GMAIL_REPLY_TO_THREAD]}

first_ask:
  agent: inbox-replies
  message: Introduce yourself in two lines, and say when you'll first triage.
```

| Key | Required | Description |
| --- | --- | --- |
| `name` | yes | the folder's name: lower-case letters, digits and `-` |
| `version` | yes | the pack's version, as `MAJOR.MINOR.PATCH` |
| `summary` | yes | one sentence, at most 120 characters, saying what the pack does for you |
| `wardrik` | yes | the oldest Wardrik version the pack works with |
| `inputs` | no | questions the installer asks, filled into the pack's files |
| `needs` | no | what the pack saves in your deployment besides its agents and policies |
| `first_ask` | no | a message sent to one of the pack's agents once, after install |

### inputs

Each input has a `name`, an `ask`, and either an `example` or a `default`. Answers are text.
`{{name}}` in `pack.yaml`, an agent file, a policy or a file under `files/` is replaced by the
answer.

Two names are filled without asking, and can be changed at install:

- `{{timezone}}`: your IANA time zone, such as `America/Los_Angeles`.
- `{{org}}`: the org the pack is installed in.

### needs

Each key under `needs` except `accounts` and `local` lists the input of one Wardrik operation. The
installer runs that operation for each entry, under the owner you install the pack for. Write each
entry as the operation's request body. The API reference lists every field.

| Key | Operation | What each entry is |
| --- | --- | --- |
| `secrets` | `secrets.put` | a secret by name. The installer asks for its value and seals it in the vault. `generate: true` makes a random value, as for a webhook secret. `for` names the credential field it fills. |
| `servers` | `servers.put` | an MCP server, by name |
| `apis` | `apis.put` | a REST API from its OpenAPI description, by name |
| `computers` | `computers.put` | a computer template, by name. Agents get its tools by listing its name in `tools`. |
| `notify_targets` | `notify_targets.put` | a notify target, by name, as when one agent of the pack reports to another |
| `accounts` | | accounts to connect, by slot. See [Accounts](#accounts). |
| `local` | | settings that only a self-hosted daemon's `config.yaml` holds. See [local](#local). |

An entry that already exists under that owner with the same name is kept as it is. The installer
shows each one it keeps.

### Accounts

A slot is one kind of account, such as `mail`. The installer connects one account for each slot,
or as many as you like when `many` is `true`, and names each one: `mail_work`, `mail_personal`.

- `app` names the app to connect, such as `gmail` or `sentry`. Your deployment's broker connects
  it. The pack doesn't name the broker.
- `server` holds the MCP server settings that every account of the slot gets, as in `servers`.

Each account becomes an MCP server and a credential of the same name. An account is connected the
first time an agent's call needs it: the call waits on a sign-in link, and carries on once you sign
in.

In an agent file, `mail/*` in `tools` becomes one entry for each account: `mail_work/*`,
`mail_personal/*`. `{{accounts.mail}}` becomes their names, joined with commas. Write policy
patterns as `*/GMAIL_SEND_*`, so each one applies to every account.

### local

`local` holds settings that only a self-hosted daemon's `config.yaml` holds. The installer merges
them into `config.yaml` and restarts the daemon. Wardrik Cloud can't install a pack with `local`.

| Key | Description |
| --- | --- |
| `harnesses` | coding harnesses the agents call, such as `claude`. Each must already be in your `config.yaml`, because its command is a path on your machine. |
| `checkouts` | repositories checked out on your machine |
| `roles`, `bindings` | roles the pack's agents need, and who has them |
| `workspace` | shared workspaces between the pack's agents |

An entry you already have is kept as you have it.

## Agent files

Write agent files as the daemon reads them, with these limits:

- Leave out `model`, `owner`, `org` and `channels`. They are yours to set, and your
  `config.yaml` `defaults` apply.
- Leave out `notify`, except to a target the pack's own `notify_targets` declares, as when one
  agent of the pack reports to another.
- Name a policy from the pack's `policies/` folder. Don't write rules inline.
- Use `{{timezone}}` for every trigger's `timezone`.
- Reply with only `NO_REPLY` when there is nothing to say, so the agent stays quiet.

An agent is installed under its file's name. When a name is taken, `rik install release-watch --as
deps` installs a one-agent pack's agent as `deps`, and `--prefix mine-` names every agent of a
pack `mine-<name>`. Its policies, notify targets and `agent:NAME` entries in `local` are renamed
to match.

## Policies

Every policy sets a `budget`. A policy's rules are the pack's promise about what its agents do
without asking, so a reviewer reads them first.

## files/

`files/AGENT/` is copied into that agent's workspace at install, as
`wardrik agent files sync AGENT files/AGENT` does. An update never replaces a workspace file, since
the agent may have changed it.

## What the installer does

`rik install NAME` on a self-hosted daemon and the install page on Wardrik Cloud do the same
steps. First, the installer shows what the pack may do before anything changes:

- each agent's tools, and its triggers;
- what runs without asking, what asks, and what is denied;
- each budget;
- the secrets, accounts, servers, APIs, computers and `local` settings it needs.

When you agree, the installer:

1. Asks the pack's inputs and secrets.
2. Merges `local` into `config.yaml` and restarts the daemon, on a self-hosted daemon only.
3. Saves its secrets, servers, APIs, computers and notify targets.
4. Saves its policies.
5. Creates its agents, and sets their triggers.
6. Copies each agent's files into its workspace.
7. Sends `first_ask`.

Accounts are connected later, the first time an agent's call needs one.

An install is a copy. A new version of the pack doesn't change agents you have installed.
