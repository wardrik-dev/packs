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

## pack.yaml

```yaml
name: release-watch
version: 0.1.0
summary: Reads new releases of the projects you depend on, and says which ones change your work.
wardrik: 0.1.0-rc.34

inputs:
  - name: work
    ask: What do you build?
    example: An Elixir web app on Phoenix and Ecto, deployed with Fly.

needs:
  secrets:
    - name: BRAVE_API_KEY
      for: api_key
      ask: A Brave Search API key, for web_search.
  accounts:
    mail:
      about: A mail account the agent reads and replies from.
      many: true
      broker: composio
      toolkit: gmail
      server: {except: ["COMPOSIO_*"], gated: [GMAIL_SEND_*]}
  harnesses: [claude]
  config:
    mcp:
      github: {url: "https://api.githubcopilot.com/mcp/", credential: github}

first_ask:
  agent: release-watch
  message: Set your releases trigger from WATCHING.md.
```

| Key | Required | Description |
| --- | --- | --- |
| `name` | yes | the folder's name: lower-case letters, digits and `-` |
| `version` | yes | the pack's version, as `MAJOR.MINOR.PATCH` |
| `summary` | yes | one sentence, at most 120 characters, saying what the pack does for you |
| `wardrik` | yes | the oldest daemon version the pack works with |
| `inputs` | no | questions `rik install` asks, filled into the pack's files |
| `needs` | no | what the pack needs from your deployment |
| `first_ask` | no | a message sent to one of the pack's agents once, after install |

### inputs

Each input has a `name`, an `ask`, and either an `example` or a `default`. Answers are text.
`{{name}}` in an agent file, a policy or a file under `files/` is replaced by the answer.

Two names are filled without asking, and can be changed at install:

- `{{timezone}}`: your system's IANA time zone, as `America/Los_Angeles`.
- `{{org}}`: the deployment's `org`.

### needs

| Key | Description |
| --- | --- |
| `secrets` | secrets by name. `rik install` asks for each one and seals it in the vault, `for` the credential field it fills. `generate: true` makes a random one, as for a webhook secret. |
| `accounts` | accounts to connect, by slot. See [Accounts](#accounts). |
| `harnesses` | coding harnesses the agents call, such as `claude`. Each must already be in your `config.yaml`, because its command is a path on your machine. |
| `config` | a fragment of `config.yaml`: `mcp`, `rest`, `oauth`, `checkouts`, `roles`, `bindings`, `notify.targets` and `workspace.shared` entries. An entry you already have is kept as you have it. |

### Accounts

A slot is one kind of account, such as `mail`. `rik install` connects one account for each slot,
or as many as you like when `many` is `true`, and names each one: `mail_work`, `mail_personal`.

Each account becomes an MCP server and a credential of the same name. `server` holds the settings
every one of those servers gets.

- `broker` names the broker in this repository that gives the credential, such as `composio`. See
  [brokers/](brokers/).
- `toolkit` names what the broker connects, such as `gmail`.

In an agent file, `mail/*` in `tools` becomes one entry for each account: `mail_work/*`,
`mail_personal/*`. `{{accounts.mail}}` becomes their names, joined with commas. Write policy
patterns as `*/GMAIL_SEND_*`, so each one applies to every account.

## Agent files

Write agent files as the daemon reads them, with these limits:

- Leave out `model`, `owner`, `org` and `channels`. They are yours to set, and your
  `config.yaml` `defaults` apply.
- Leave out `notify`, except to a target the pack's own `config` declares, as when one agent of the
  pack reports to another.
- Name a policy from the pack's `policies/` folder. Don't write rules inline.
- Use `{{timezone}}` for every trigger's `timezone`.
- Reply with only `NO_REPLY` when there is nothing to say, so the agent stays quiet.

An agent is installed under its file's name. When a name is taken, `rik install release-watch --as
deps` installs a one-agent pack's agent as `deps`, and `--prefix mine-` names every agent of a
pack `mine-<name>`. Its policies, notify targets and `agent:NAME` entries in `config` are renamed to
match.

## Policies

Every policy sets a `budget`. A policy's rules are the pack's promise about what its agents do
without asking, so a reviewer reads them first.

## files/

`files/AGENT/` is copied into that agent's workspace at install, as
`wardrik agent files sync AGENT files/AGENT` does. An update never replaces a workspace file, since
the agent may have changed it.

## What rik does

`rik install NAME` fetches the pack and shows what it may do before anything changes:

- each agent's tools, and its triggers;
- what runs without asking, what asks, and what is denied;
- each budget;
- the secrets, accounts and `config.yaml` entries it needs.

When you agree, it asks its inputs and secrets, connects its accounts, writes its agents and
policies, merges its `config`, syncs its files and reloads the daemon. Then it sends `first_ask`.

`rik update NAME` shows what changed in the same terms, such as a tool that newly runs without
asking, and applies the update when you agree.

`rik pack AGENT` writes a pack from an agent you have. It leaves out secrets, your model, owner and
channels, and asks which workspace files to include.
