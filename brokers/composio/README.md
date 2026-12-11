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
3. In `broker.json`, list each toolkit's tools under `toolkits`, and each credential under
   `credentials`, with its toolkit.
4. In `config.yaml`, point Wardrik at the broker, and add an MCP server for each credential:

   ```yaml
   broker:
     url: http://127.0.0.1:4750/credentials
     secret: ${BROKER_SECRET}
     credentials: [mail_work, mail_personal]
   mcp:
     mail_work:
       credential: mail_work
       except: ["COMPOSIO_*"]
       gated: [GMAIL_SEND_*, GMAIL_REPLY_TO_THREAD]
   ```

   The server has no `url`: the broker gives it.
5. Start it with `elixir broker.exs`, or as a user service with `wardrik-broker.service`. Then
   restart the daemon, and run `wardrik doctor`.

The first call that needs an account waits on a connect link. Open it, connect the account, and
the call carries on.

## Settings

| Key in `broker.json` | Default | Description |
| --- | --- | --- |
| `port` | `4750` | the port it listens on, on `127.0.0.1` |
| `public_url` | `http://127.0.0.1:<port>` | where a browser reaches the broker after connecting. Set it when the daemon runs on another machine, such as a Tailscale address |
| `wardrik_url` | `http://127.0.0.1:4747` | where the broker tells Wardrik an account is connected |
| `expires_in` | `300` | seconds Wardrik keeps an answer before it asks again |
| `user_prefix` | `wardrik` | the start of each Composio user's name |
| `toolkits` | | each toolkit's `tools` |
| `credentials` | | each credential's `toolkit`. A `user_id` makes it one Composio user for everyone, for a deployment with one person |

`BROKER_CONFIG`, `BROKER_ENV`, `BROKER_PORT` and `WARDRIK_URL` override where it reads its
settings and secrets, its port, and Wardrik's address.

## Limits

- **Exclude Composio's own tools.** The tool router adds `COMPOSIO_*` tools that run other tools.
  Policy rules match tool names, so those would get past them. Every server keeps
  `except: ["COMPOSIO_*"]`.
- **List each new account twice.** Wardrik's `broker.credentials` must name each credential, so a
  new account needs a line there and in `broker.json`, and a restart of both.
- **Connect links come back to the broker.** The browser that connects an account must reach
  `public_url`.
