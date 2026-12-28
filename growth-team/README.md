# growth-team

A small marketing team for your business: a lead and three teammates. They watch your competitors,
work to win a search term, and draft a post each week. Nothing is published: drafts wait for you.

```sh
rik pack install growth-team
```

## What you need

- A Brave Search API key, for web search.

## What it does

| Agent | When | What it does |
| --- | --- | --- |
| `team-lead` | weekdays, 8:00 | Leads the team, steers it when it drifts, and writes a short brief |
| `competitor-watch` | Mondays, 9:00 | What your competitors changed, with a source for every claim |
| `content-drafts` | Tuesdays, 9:00 | A post of 1,200 to 1,500 words with three headlines, in your voice |
| `search-term` | Wednesdays, 9:00 | What ranks for your term and what AI answers say, and a draft page to win it |

Each teammate ends a run with a line in its `REPORTS.md`. `team-lead` reads those files each weekday
morning, and its brief says what each teammate did, what waits for you, and which run is missing. The
brief goes wherever your `defaults` send finished runs, and so do the teammates' own notices.

Edit a draft in a teammate's files, and `content-drafts` keeps to your edits from then on.

## What it does without asking

- Search and research the web.
- Write and edit their own notes and drafts. `team-lead` also writes in its teammates' files.
- `team-lead` asks its teammates for work.

## What it asks first

- Anything else that changes something.

## What it never does

- Publish, post or send anything. They have no tool that can.
- Change, schedule or remove an agent.
- Delete a file.

## Budget

`team-lead` has 1,000,000 tokens a day. Each teammate has 1,500,000 tokens a week. Each stops when its
budget runs out.
