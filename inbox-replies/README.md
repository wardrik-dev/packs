# inbox-replies

Triages your Gmail inboxes each weekday morning. It answers routine mail in your voice, drafts
what needs you, and lists what needs you today. Connect as many accounts as you like.

```sh
rik pack install inbox-replies
```

## What you need

- The [Composio broker](../brokers/composio/), which connects each Gmail account. Wardrik never
  holds your Gmail tokens; Composio does.
- A TypeSafe API key for the voice judge. Without one, every reply asks you
  first.

## What it does

- Leaves newsletters and notifications unread, and lists their senders.
- Replies in the thread to mail that needs an answer, when the reply sounds like you.
- Saves a draft when a reply would commit you to money, dates or decisions, or when it isn't sure.
- Keeps `ME.md`: who you are, who matters, and what you never want to see.

## How auto-send stays safe

A reply in an existing thread sends on its own, unless one of these holds it for you:

- **The voice judge.** A model checks each reply against how you said you write. When someone who
  knows you might doubt you wrote it, the reply waits for you.
- **Rules.** A reply to a noreply address, or one that adds people with cc or bcc, waits for you.

## What it does without asking

- Reads mail.
- Saves drafts.
- Replies in existing threads, unless the judge or a rule holds the reply.
- Writes and edits the files in its own workspace, such as `ME.md`.

## What it asks first

- New mail that isn't a reply.
- Replies the judge or a rule holds.
- Anything else that changes something, such as labeling mail.

## What it never does

- Deletes mail, or moves it to the trash.

## Budget

1,000,000 tokens a day. It stops when the budget runs out.
