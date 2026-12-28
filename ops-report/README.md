# ops-report

Says each morning how your Wardrik deployment ran: memory and processes against what's normal,
failed runs, calls waiting on a person, spend by agent, and the doctor's failing checks. Quiet
when everything is normal.

It needs no accounts or keys.

```sh
rik pack install ops-report
```

## What it can read

The pack adds two roles to your `config.yaml`, and binds them to `ops-report`:

- `ops-observer`: the deployment's nodes, runtime and audit log.
- `ops-reader`: the agents in your org and their events.

Neither lets it change, stop or ask an agent.

## What it does without asking

- Reads the deployment, the audit log and agents' runs.
- Runs Lua in a sandbox, to add up numbers.
- Writes and edits the files in its own workspace, such as `BASELINE.md`.

## What it asks first

- Anything else that changes something.

## What it never does

- Changes, stops or asks an agent. It has no tool that can.

## Budget

2,000,000 tokens a day. It stops when the budget runs out.
