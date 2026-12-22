# Contributing

The packs here are curated: the Wardrik team writes and reviews each one. To suggest a pack, or a
change to one, open an issue that says what it would do and what it would need. Pull requests that
fix a pack are welcome.

A good pack does one job well, runs on its own, stays quiet when there's nothing to say, and asks
before anything a person would want to see first.

## Write a pack

1. Start from an agent you run. `rik pack AGENT` writes its files, or copy them by hand.
2. Lay the pack out as [FORMAT.md](FORMAT.md) says, in a folder named after the pack.
3. Replace everything about you with inputs: names, repositories, time zones, calendars.
4. Write its README with these sections: What you need, What it does, What it does without
   asking, What it asks first, What it never does, and Budget.
5. Run the check, and fix what it reports:

   ```sh
   elixir scripts/check.exs
   ```

6. Install it on a daemon, and run it for a few days before you open the pull request.

## What reviewers look for

- **The policy matches the README.** Every tool that runs without asking is in What it does
  without asking. Reviewers read the policy first.
- **Changes ask by default.** Policies set `default: {read_only: allow, else: ask}`, and list only
  the changes that are safe without a person.
- **Rules after outside content.** A tool that runs without asking after the agent reads mail, an
  issue or a web page is in `allow_after.outside`, and the README says why that's safe.
- **A budget** in every policy, with `on_exhausted: deny` unless the README says why not.
- **No secrets.** Secrets are named in `needs.secrets`, and referenced as `${NAME}`.
- **No personal details.** No real names, addresses, calendars or repositories in the pack's
  files, except in `example`.
- **Quiet runs.** A run with nothing to say answers `NO_REPLY`.
- **Tool names it relies on.** A policy that names a server's tools says which, in the README, so
  a rename upstream is easy to spot.

## Write a broker

A broker answers Wardrik's signed credential requests. See
[Wardrik.Credentials.Broker](https://hexdocs.pm/wardrik/Wardrik.Credentials.Broker.html) for the
protocol. Put it in `brokers/NAME/`, with a README that says what it holds, what Wardrik holds,
and its limits.

## Change a pack

Raise `version` in `pack.yaml`: the patch for wording, the minor for new behaviour, and the major
when a tool newly runs without asking or an input changes. `rik update` shows people what changed
before it applies, so say it plainly in the pull request.
