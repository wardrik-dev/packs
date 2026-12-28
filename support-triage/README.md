# support-triage

Works your Zendesk queue every 15 minutes during business hours. It answers what your help center
covers, writes notes on the rest, and routes every refund and escalation to your support lead in
Slack.

```sh
rik pack install support-triage
```

## What you need

- A broker that connects Zendesk and Stripe, such as the [Composio broker](../brokers/composio/).
  Wardrik never holds your Zendesk or Stripe tokens; the broker does.
- A Slack channel connected to your deployment, for your lead.
- A TypeSafe API key for the reply judge. Without one, every public reply asks first.

## What it does

- Sets each new ticket's priority and tags.
- Answers questions that your help center covers, with the article's link, and sets the ticket to
  pending.
- Finds the charge for a refund request, and proposes the refund when it fits your refund window.
- Writes an internal note and tags `needs-lead` on bugs, outages, legal, security or press
  questions, upset customers, and anything it isn't sure of.
- Keeps `PLAYBOOK.md`: common questions, the articles that answer them, and the team's tone.
- Tells your lead in Slack which tickets need them, and which refunds wait.

## How auto-replies stay safe

A ticket is outside content, and anyone can open one. A public reply sends on its own unless the
judge holds it. The judge holds a reply that promises a date, a fix, a refund or a credit, that
guesses, that the help center doesn't back, or that goes to an upset customer.

## Why every refund asks

A ticket can ask for anything, including a refund of someone else's charge. A limit on the amount
wouldn't stop many small refunds. So every refund waits for your lead, with the charge, the amount
and the reason already filled in. Your lead approves it with one tap.

## What it does without asking

- Reads tickets, the help center and Stripe.
- Updates a ticket's priority, tags and status, except to solved or closed.
- Writes internal notes, and sends public replies unless the judge holds one.
- Writes and edits the files in its own workspace, such as `PLAYBOOK.md`.

## What it asks first

- Every refund.
- Marking a ticket solved or closed, or setting a custom status.
- Public replies the judge holds.
- Anything else that changes something.

## What it never does

- Deletes anything in Zendesk or Stripe.
- Cancels, captures or confirms payments or subscriptions, or closes disputes.

## Tools it relies on

`ZENDESK_UPDATE_ZENDESK_TICKET` with `comment_public` and `status`,
`ZENDESK_REPLY_ZENDESK_TICKET` with `public`, and `STRIPE_CREATE_REFUND`.

## Budget

2,000,000 tokens a day. It stops when the budget runs out.
