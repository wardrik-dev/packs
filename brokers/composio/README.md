# Composio broker

Gives Wardrik credentials for accounts connected through [Composio](https://composio.dev), such
as Gmail. Wardrik asks the broker for a credential when an agent's call needs one. The broker
answers with the account's Composio MCP server, or with a link to connect the account.

It runs beside your daemon, not in it. A daemon without it runs as before.

## What Composio and Wardrik each hold

- Composio holds your account tokens, such as Gmail's. Wardrik never sees them.
- The broker hands Wardrik your Composio API key, as the header for each account's MCP server.
  That key reaches every account in your Composio project. Wardrik keeps it in memory only, and
  never shows it to a model, but treat it as the broadest secret in this setup.
- Each person gets their own Composio user and session for each credential, so one person's
  agents never reach another's accounts.

## Set it up

1. Copy `broker.exs`, and `broker.example.json` as `broker.json`, into
   `~/.config/wardrik/broker/`.
2. Add `COMPOSIO_API_KEY` and a `BROKER_SECRET` to `~/.config/wardrik/env`. Make the secret with
   `echo "whsec_$(openssl rand -base64 32)"`.
3. In `config.yaml`, point Wardrik at the broker, and add an MCP server for each account:

   ```yaml
   broker:
     url: http://127.0.0.1:4750/credentials
     secret: ${BROKER_SECRET}
     credentials: ["gmail_*"]
   mcp:
     gmail_work:
       credential: gmail_work
       except: ["COMPOSIO_*"]
       gated: [GMAIL_SEND_*, GMAIL_REPLY_TO_THREAD]
   ```

   The server has no `url`: the broker gives it.
4. Start it with `elixir broker.exs`, or as a user service with `wardrik-broker.service`. Then
   restart the daemon, and run `wardrik doctor`.

The first call that needs an account waits on a connect link. Open it, connect the account, and
the call carries on.

## Name each account

Name each credential for its Composio toolkit and a label, joined by an underscore. For example,
`gmail_work` is a Gmail account labeled `work`. The label is the part after the last underscore,
and the toolkit is the rest, so `google_drive_team` is a `google_drive` account labeled `team`.
You can't put an underscore in a label, because the broker would read it as part of the toolkit.
Use a hyphen instead. For example, `gmail_side-project`.

The broker opens every tool of the account's toolkit. To add an account, add its MCP server to
`config.yaml` with a name that the `credentials` glob matches. The broker needs no change.

Earlier versions of this broker read each credential's `toolkit` and each toolkit's `tools` from
`broker.json`. This version ignores both. If a credential's name doesn't start with its toolkit,
rename the credential and its MCP server, and connect the account again under the new name.
Sessions that an earlier version made keep only the tools it listed. Delete `sessions.json` to
make new sessions with every tool. Connected accounts stay connected.

## Settings

| Key in `broker.json` | Default | Description |
| --- | --- | --- |
| `port` | `4750` | the port it listens on, on `127.0.0.1` |
| `public_url` | `http://127.0.0.1:<port>` | where a browser reaches the broker after connecting. Set it when the daemon runs on another machine, such as a Tailscale address |
| `wardrik_url` | `http://127.0.0.1:4747` | where the broker tells Wardrik an account is connected |
| `expires_in` | `300` | seconds Wardrik keeps an answer before it asks again |
| `user_prefix` | `wardrik` | the start of each Composio user's name |
| `credentials` | `{}` | settings for each credential, by name. A credential's `user_id` makes it one Composio user for everyone, for a deployment with one person |

`BROKER_CONFIG`, `BROKER_ENV`, `BROKER_PORT` and `WARDRIK_URL` override where it reads its
settings and secrets, its port, and Wardrik's address.

## Limits

- **Exclude Composio's own tools.** The tool router adds `COMPOSIO_*` tools that run other tools.
  Policy rules match tool names, so those would get past them. Every server keeps
  `except: ["COMPOSIO_*"]`.
- **Connect links come back to the broker.** The browser that connects an account must reach
  `public_url`.
