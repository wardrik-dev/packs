# Wardrik packs

Agents that are ready to run on [Wardrik](https://docs.wardrik.tech), the open-source server for
running agents. Each pack says what its agents may do without asking before you install it, and they still answer to
you after.

```sh
rik pack install release-watch
```

## Packs

| Pack | What it does | Needs |
| --- | --- | --- |
| [release-watch](release-watch/) | Reads new releases of the projects you depend on, and says which ones change your work | nothing |
| [ops-report](ops-report/) | Says each morning how your Wardrik deployment ran, and raises what needs a person | nothing |
| [weekly-research](weekly-research/) | Researches one question a week about your field, and keeps a short page of what holds true | Brave Search key |
| [growth-team](growth-team/) | A lead and three teammates that watch competitors, chase a search term and draft posts, and never publish | Brave Search key |
| [issue-replies](issue-replies/) | Answers each new issue on your repository within minutes, and holds any reply a judge doubts | GitHub, TypeSafe key |
| [inbox-replies](inbox-replies/) | Triages your inboxes each weekday, and answers routine mail in your voice | Composio, TypeSafe key |
| [ci-fixer](ci-fixer/) | Explains each failed CI run, and fixes small ones on a branch for you to push | GitHub, Claude Code |
| [sentry-fixer](sentry-fixer/) | Fixes each new Sentry issue on its own computer, and opens a pull request when you approve it in Slack | Sentry, GitHub, Slack, computers |
| [books](books/) | Records each invoice that arrives by email as a bill in QuickBooks, and asks you before large ones | Gmail, QuickBooks |
| [support-triage](support-triage/) | Works your Zendesk queue, answers what your help center covers, and routes refunds to a lead | Zendesk, Stripe, Slack, TypeSafe key |

Each pack's README says what its agents do without asking, what they ask first, what they never
do, and their budget.

## Install a pack

`rik pack install NAME` shows what the pack's agents may do, asks you for the pack's inputs and
secrets, and starts its agents. Each account is connected the first time an agent needs it. See
[FORMAT.md](FORMAT.md#what-the-installer-does).

Until your `rik` has `pack install`, install a pack by hand:

1. Copy the pack's `agents/` and `policies/` into `~/.config/wardrik/`.
2. Replace each `{{name}}` with your answer to the input of that name in `pack.yaml`.
   `{{timezone}}` is your time zone, and `{{org}}` your deployment's `org`.
3. Add what `pack.yaml` lists under `needs` to your `config.yaml` and vault.
4. Restart the daemon, then copy each agent's files into its workspace with
   `wardrik agent files sync AGENT files/AGENT`.
5. Send `first_ask`, if the pack has one, with `wardrik ask AGENT "MESSAGE"`.

## Brokers

[brokers/](brokers/) holds credential brokers: small services that give Wardrik credentials for
accounts connected elsewhere. They run beside your daemon. See
[brokers/composio](brokers/composio/).

## Suggest a pack

The packs here are curated. To suggest one, open an issue. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[Apache 2.0](LICENSE).
