# books

Records each invoice that your vendors send by email as a bill in QuickBooks, each weekday
morning. Bills under your limit are recorded on their own. Larger bills wait for you. It never
pays a bill.

```sh
rik pack install books
```

## What you need

- A broker that connects Gmail and QuickBooks, such as the [Composio broker](../brokers/composio/).
  Wardrik never holds your Gmail or QuickBooks tokens; the broker does.
- The Gmail account that your vendors send invoices to.

## What it does

- Finds invoices in the mail that your search matches.
- Matches each invoice to a vendor in QuickBooks, and checks that the bill isn't already there.
- Records the invoice as a bill, with the invoice number, the dates and the total.
- Keeps `VENDORS.md`, which sender is which vendor, and `LEDGER.md`, each invoice it recorded.
- Lists what it recorded, what waits for you, and what it couldn't match.

## What it can't read

The agent reads the text of a message. If an invoice's total is only in an attached file that the
agent can't open, the agent lists the invoice for you and records no bill.

## How the limit stays safe

An invoice is mail from outside, and anyone can send you mail. These hold a bill for you:

- **The limit.** A rule checks every line of the bill. The agent writes each invoice as one line,
  so a bill of your limit or more waits for you.
- **The judge.** A model checks each bill. When the lines add up to your limit or more, or the
  bill looks unlike the vendor's usual invoices, the bill waits for you.
- **Known vendors only.** The agent records bills only for vendors that are already in
  QuickBooks. Creating a vendor asks you first.

A bill records what you owe. It moves no money, and you can edit or void it in QuickBooks.

## What it does without asking

- Reads mail, and reads QuickBooks.
- Creates a bill whose lines are each under your limit.
- Writes and edits the files in its own workspace, such as `VENDORS.md` and `LEDGER.md`.

## What it asks first

- A bill of your limit or more, or one the judge holds.
- Anything else that changes something, such as creating a vendor.

## What it never does

- Pays a bill: `QUICKBOOKS_CREATE_BILL_PAYMENT` and every other `QUICKBOOKS_CREATE_*_PAYMENT` tool
  are denied. So is `QUICKBOOKS_EXECUTE_BATCH_OPERATION`, because a batch can hold any change.
- Deletes or changes anything in QuickBooks: `QUICKBOOKS_DELETE_*` and `QUICKBOOKS_UPDATE_*` are
  denied.
- Sends, forwards, replies to or deletes mail. The Gmail server leaves those tools out.

## Tools it relies on

`QUICKBOOKS_CREATE_BILL`, with its `Line` list, `Line.Amount`, `VendorRef` and `DocNumber`
arguments.

## Budget

1,000,000 tokens a day. It stops when the budget runs out.
