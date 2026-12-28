# Pack format

A pack is a folder at the top of this repository with a `pack.yaml` file in it. The folder's name
is the pack's name. You give that name to `rik pack install`.

```
release-watch/
  pack.yaml                    what the pack is, what it asks you, and what it needs
  README.md                    what it does and what it may do without asking
  agents/release-watch.md      agent files, in the format the daemon reads
  policies/release-watch.yaml  policies, in the format the daemon reads
  workflows/release-watch.yaml workflows, in the format the daemon reads
  files/release-watch/         files that the installer copies into that agent's workspace
```

The agent files and policy files have the same format as the files the daemon reads from
`~/.config/wardrik`. See [Agent files](https://docs.wardrik.tech/reference/agent-files/) and
[Policies](https://docs.wardrik.tech/reference/policies/). Workflow files have the format of
[Workflows](https://docs.wardrik.tech/build/workflows/). A pack adds only three things to them:
`pack.yaml`, the `files/` folder, and placeholders.

The installer saves each part of a pack through Wardrik's operations. Because of this, the same
pack installs on a self-hosted daemon with `rik pack install` and on Wardrik Cloud.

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
| `name` | yes | The folder's name. It uses lower-case letters, digits and `-`. |
| `version` | yes | The pack's version, written as `MAJOR.MINOR.PATCH`. |
| `summary` | yes | One sentence of at most 120 characters that says what the pack does for you. |
| `wardrik` | yes | The oldest Wardrik version that the pack works with. |
| `inputs` | no | The questions that the installer asks you. The installer puts your answers into the pack's files. |
| `needs` | no | What the installer saves in your deployment, in addition to the pack's agents and policies. |
| `first_ask` | no | A message that the installer sends to one of the pack's agents, once, after the install. |

### inputs

Each input has a `name`, an `ask`, and either an `example` or a `default`. Every answer is text.
The installer replaces each `{{name}}` in `pack.yaml`, the agent files, the policies and the files
under `files/` with your answer to the input of that name.

The installer fills two names without asking. You can change both at install:

- `{{timezone}}` is your IANA time zone. For example, `America/Los_Angeles`.
- `{{org}}` is the org that you install the pack in.

### needs

Each key under `needs`, other than `accounts` and `local`, lists inputs for one Wardrik operation.
For each entry, the installer runs that operation under the owner that you install the pack for.
Write each entry in the same shape as the operation's request body. The API reference lists every
field.

| Key | Operation | What each entry is |
| --- | --- | --- |
| `secrets` | `secrets.put` | A secret, by name. The installer asks you for its value and seals the value in the vault. With `generate: true`, the installer makes a random value instead. For example, a webhook secret. `for` names the credential field that the secret fills. |
| `servers` | `servers.put` | An MCP server, by name. |
| `apis` | `apis.put` | A REST API, read from its OpenAPI description, by name. |
| `computers` | `computers.put` | A computer template, by name. An agent gets the computer's tools when its `tools` list includes the computer's name. |
| `notify_targets` | `notify_targets.put` | A webhook that receives notices, by name, with its `url`. A target can't be an agent. |
| `accounts` | | The accounts to connect, by slot. See [Accounts](#accounts). |
| `local` | | Settings that only the `config.yaml` file of a self-hosted daemon can hold. See [local](#local). |

If the owner already has an entry of the same kind with the same name, the installer keeps the
existing entry and doesn't change it. The installer tells you about each entry that it keeps.

### Accounts

A slot is one kind of account. For example, `mail`. The installer connects one account for each
slot. When `many` is `true`, you can connect as many accounts as you like for the slot. The
installer gives each account a name, such as `gmail_work` or `gmail_personal`.

- `app` names the app to connect. For example, `gmail` or `sentry`. Your deployment's broker
  connects the app. The pack doesn't name the broker.
- `server` lists tools in two settings. Installing the pack adds these names to the server of
  each account of the slot. It never changes any other setting of that server.
  - `gated` lists the tools that wait for a person's approval. For example,
    `gated: [GMAIL_SEND_*]`.
  - `except` lists the tools that the agent doesn't see. For example, `except: [COMPOSIO_*]`.

  A server without a `gated` setting already holds back each tool that isn't marked read-only.
  The installer refuses a pack whose `server` lists any other setting.

Each account becomes an MCP server and a credential, both with the account's name. An account is
connected the first time an agent's call needs it. That call waits for you to sign in through a
link, and then it continues.

In an agent file, `mail/*` in the `tools` list becomes one entry for each account. For example,
`gmail_work/*` and `gmail_personal/*`. `{{accounts.mail}}` becomes the names of the accounts,
separated by commas. Write policy patterns such as `*/GMAIL_SEND_*`, so that each pattern applies
to every account.

### local

`local` holds settings that only the `config.yaml` file of a self-hosted daemon can hold.
`rik pack install` adds these settings to `config.yaml` and restarts the daemon before it installs
the rest of the pack. The install itself checks that each of these settings is in the daemon's
running configuration, and stops before it saves anything if one is missing. Wardrik Cloud can't
hold these settings, so a pack with `local` doesn't install on Wardrik Cloud.

| Key | Description |
| --- | --- |
| `harnesses` | The coding harnesses that the agents call. For example, `claude`. Each harness must already be in your `config.yaml`, because its command is a path on your machine. |
| `checkouts` | Repositories that are checked out on your machine. |
| `roles`, `bindings` | The roles that the pack's agents need, and the agents that get each role. |
| `workspace` | Workspaces that the pack's agents share with each other. |

If your `config.yaml` already has an entry with the same name, `rik pack install` keeps your
entry.

## Agent files

Write agent files in the format the daemon reads, and follow these rules:

- Leave out `model`, `owner`, `org` and `channels`. You set these yourself, and the `defaults` in
  your `config.yaml` apply to them.
- Leave out `notify`, unless the agent notifies a webhook that the pack declares in
  `notify_targets`, or a Slack room that you give as an input, such as
  `notify: {to: ["slack:{{room}}"], on: [finished]}`. When one agent of the pack reports to another,
  let the first agent write a file, and share that agent's workspace with the second.
- The installer creates the pack's agents in the order of their names. An agent can share only the
  workspace of an agent that already exists, so give an agent that shares another agent's workspace a
  name that comes later in the alphabet.
- Set `policy` to the name of a policy in the pack's `policies/` folder. Don't write rules inside
  the agent file.
- Set the `timezone` of every trigger to `{{timezone}}`.
- Tell the agent to reply with only `NO_REPLY` when there is nothing to say. The agent then stays
  quiet.

Each agent gets the name of its file. If an agent with that name already exists, choose another
name with `rik pack install`:

- `--as NAME` installs the agent of a one-agent pack under `NAME`. For example,
  `rik pack install release-watch --as deps` installs the agent as `deps`.
- `--prefix PREFIX` puts `PREFIX` before the name of every agent in the pack. For example,
  `--prefix mine-` installs `release-watch` as `mine-release-watch`.

With either option, `rik pack install` also renames the pack's policies, its notify targets, and
the `agent:NAME` entries in `local` to match.

## Policies

Every policy sets a `budget`. A policy's rules are the pack's promise about what its agents do
without asking you, so reviewers read the policies first.

## Workflows

Each file in `workflows/` is a workflow. The file's name is the workflow's name. A step's `agent`
names an agent of the pack. With `--as` or `--prefix`, `rik pack install` renames the workflows and
their steps' agents to match. Placeholders work in workflows too, and leave `${{ }}` expressions
as they are.

## files/

The installer copies `files/AGENT/` into the workspace of the agent named `AGENT`. It does this in
the same way as `wardrik agent files sync AGENT files/AGENT`.

## What the installer does

`rik pack install NAME` on a self-hosted daemon and the install page on Wardrik Cloud follow the
same steps. Before anything changes, the installer shows you what the pack may do:

- each agent's tools and triggers;
- which calls run without asking, which calls ask you first, and which calls are denied;
- each budget;
- the secrets, accounts, servers, APIs, computers and `local` settings that the pack needs.

When you agree, the installer does these steps in order:

1. It asks you the pack's inputs and secrets.
2. On a self-hosted daemon only, it adds `local` to `config.yaml` and restarts the daemon.
3. It saves the pack's secrets, servers, APIs, computers and notify targets.
4. It saves the pack's policies.
5. It creates the pack's agents and sets their triggers, then saves the pack's workflows.
6. It copies each agent's files into the agent's workspace.
7. It sends `first_ask`.

The installer doesn't connect accounts during the install. It connects each account the first time
an agent's call needs it.

An install is a copy. When a new version of a pack comes out, the agents that you already installed
don't change.
