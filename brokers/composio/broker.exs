# A credential broker for Wardrik that answers from Composio.
#
#   elixir broker.exs
#
# Each credential is named for its Composio toolkit and a label. For example, `gmail_work`. The label follows
# the last underscore, and the toolkit is the rest, so `google_drive_team` is the `google_drive`
# toolkit. The broker opens every tool of that toolkit.
#
# Reads COMPOSIO_API_KEY and BROKER_SECRET from the environment, or from the env file at
# BROKER_ENV (default ~/.config/wardrik/env). Reads its settings from broker.json beside this file,
# or from BROKER_CONFIG, and keeps each session in sessions.json beside the settings.
#
# Wardrik asks POST /credentials, signed. A connected account answers its session's MCP URL and
# the Composio key as its x-api-key header. Otherwise the answer is a Composio connect link, and
# Composio sends the browser back to GET /callback, which tells Wardrik the credential is granted.
#
# Each person gets their own Composio user and session for each credential, so one broker can
# serve a whole team.

Mix.install([{:bandit, "~> 1.6"}, {:plug, "~> 1.16"}, {:req, "~> 0.5"}])

defmodule Broker.Settings do
  @dir Path.dirname(__ENV__.file)

  def load do
    config_path = System.get_env("BROKER_CONFIG") || Path.join(@dir, "broker.json")
    env_path = System.get_env("BROKER_ENV") || "~/.config/wardrik/env"
    env = env_path |> Path.expand() |> read_env_file()
    settings = config_path |> File.read!() |> JSON.decode!()
    port = read_port(settings)

    %{
      port: port,
      public_url: Map.get(settings, "public_url", "http://127.0.0.1:#{port}"),
      wardrik_url:
        System.get_env("WARDRIK_URL") || Map.get(settings, "wardrik_url", "http://127.0.0.1:4747"),
      credentials: Map.get(settings, "credentials", %{}),
      user_prefix: Map.get(settings, "user_prefix", "wardrik"),
      ttl: Map.get(settings, "expires_in", 300),
      sessions_path: config_path |> Path.dirname() |> Path.join("sessions.json"),
      composio_key: fetch_variable(env, "COMPOSIO_API_KEY"),
      secret: fetch_variable(env, "BROKER_SECRET")
    }
  end

  defp read_port(settings) do
    case System.get_env("BROKER_PORT") do
      nil -> Map.get(settings, "port", 4750)
      port -> String.to_integer(port)
    end
  end

  defp fetch_variable(env, name),
    do: System.get_env(name) || Map.get(env, name) || raise("#{name} isn't set")

  defp read_env_file(path) do
    case File.read(path) do
      {:ok, text} -> parse_env(text)
      {:error, _reason} -> %{}
    end
  end

  defp parse_env(text) do
    for line <- String.split(text, "\n"),
        line = String.trim(line),
        line != "" and not String.starts_with?(line, "#"),
        [name, value] <- [String.split(line, "=", parts: 2)],
        into: %{},
        do: {String.trim_leading(name, "export "), value}
  end
end

defmodule Broker.Signature do
  @tolerance 300

  def sign_body(secret, body) do
    id = "msg_" <> Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false)
    timestamp = Integer.to_string(System.os_time(:second))
    mac = compute_mac(secret, "#{id}.#{timestamp}.#{body}")

    [
      {"webhook-id", id},
      {"webhook-timestamp", timestamp},
      {"webhook-signature", "v1," <> mac}
    ]
  end

  def verify_request(secret, headers, body) do
    with [id] <- headers["webhook-id"],
         [timestamp] <- headers["webhook-timestamp"],
         [signatures] <- headers["webhook-signature"],
         {seconds, ""} <- Integer.parse(timestamp),
         true <- abs(System.os_time(:second) - seconds) <= @tolerance do
      expected = "v1," <> compute_mac(secret, "#{id}.#{timestamp}.#{body}")

      signatures
      |> String.split(" ")
      |> Enum.any?(&equal_in_constant_time?(&1, expected))
    else
      _unsigned -> false
    end
  end

  defp compute_mac("whsec_" <> key, content) do
    key
    |> Base.decode64!()
    |> compute_mac(content)
  end

  defp compute_mac(key, content) do
    :hmac
    |> :crypto.mac(:sha256, key, content)
    |> Base.encode64()
  end

  defp equal_in_constant_time?(a, b) when byte_size(a) == byte_size(b),
    do: :crypto.hash_equals(a, b)

  defp equal_in_constant_time?(_a, _b), do: false
end

defmodule Broker.Composio do
  @base "https://backend.composio.dev/api/v3.1"

  def fetch_status(settings, session, toolkit) do
    %{body: body} =
      Req.get!("#{@base}/tool_router/session/#{session}/toolkits",
        headers: [{"x-api-key", settings.composio_key}]
      )

    body["items"]
    |> Enum.find(&(&1["slug"] == toolkit))
    |> read_status()
  end

  defp read_status(%{"connected_account" => %{"status" => status}}), do: status
  defp read_status(_none), do: nil

  def create_session(settings, user_id, toolkit) do
    response =
      Req.post("#{@base}/tool_router/session",
        headers: [{"x-api-key", settings.composio_key}],
        json: %{
          user_id: user_id,
          toolkits: %{enable: [toolkit]},
          preload: %{tools: "all"},
          manage_connections: %{enable: false},
          workbench: %{enable: false}
        }
      )

    read_field(response, "session_id", "make a session for #{toolkit}")
  end

  def mcp_url(session), do: "https://backend.composio.dev/tool_router/#{session}/mcp"

  def create_link(settings, session, toolkit, callback_url) do
    response =
      Req.post("#{@base}/tool_router/session/#{session}/link",
        headers: [{"x-api-key", settings.composio_key}],
        json: %{toolkit: toolkit, callback_url: callback_url}
      )

    read_field(response, "redirect_url", "make a connect link for #{toolkit}")
  end

  defp read_field({:ok, %{status: 200, body: %{} = body}}, field, doing) do
    case Map.fetch(body, field) do
      {:ok, value} -> {:ok, value}
      :error -> {:error, "Composio didn't #{doing}: its answer has no #{field}."}
    end
  end

  defp read_field({:ok, %{status: status, body: body}}, _field, doing),
    do: {:error, "Composio didn't #{doing}: it answered #{status}, #{read_message(body)}"}

  defp read_field({:error, exception}, _field, doing),
    do: {:error, "Composio didn't #{doing}: #{Exception.message(exception)}"}

  defp read_message(%{"error" => %{"message" => message}}), do: message
  defp read_message(body), do: inspect(body)
end

defmodule Broker.Name do
  def read_toolkit(name) do
    case String.split(name, "_") do
      [_one] -> :error
      parts -> {:ok, parts |> Enum.drop(-1) |> Enum.join("_")}
    end
  end
end

defmodule Broker.Sessions do
  # Each person's session for each credential, made once and kept in sessions.json.
  use Agent

  def start_link(settings) do
    sessions = read_sessions(settings.sessions_path)
    Agent.start_link(fn -> {settings, sessions} end, name: __MODULE__)
  end

  defp read_sessions(path) do
    case File.read(path) do
      {:ok, text} -> JSON.decode!(text)
      {:error, :enoent} -> %{}
    end
  end

  def fetch_session(name, principal) do
    Agent.get_and_update(__MODULE__, fn {settings, sessions} = state ->
      key = "#{principal} #{name}"

      case Map.fetch(sessions, key) do
        {:ok, session} -> {{:ok, session}, state}
        :error -> create_session(settings, sessions, key, name, principal)
      end
    end)
  end

  defp create_session(settings, sessions, key, name, principal) do
    credential = Map.get(settings.credentials, name, %{})
    {:ok, toolkit} = Broker.Name.read_toolkit(name)
    user_id = name_user(settings, credential, name, principal)

    case Broker.Composio.create_session(settings, user_id, toolkit) do
      {:ok, session} -> keep_session(settings, sessions, key, session)
      {:error, why} -> {{:error, why}, {settings, sessions}}
    end
  end

  defp keep_session(settings, sessions, key, session) do
    sessions = Map.put(sessions, key, session)
    File.write!(settings.sessions_path, JSON.encode!(sessions))
    {{:ok, session}, {settings, sessions}}
  end

  # A credential with its own user_id is one account for everyone who asks. Keep that to a
  # deployment with one person.
  defp name_user(_settings, %{"user_id" => user_id}, _name, _principal), do: user_id

  defp name_user(settings, _credential, name, principal) do
    "#{settings.user_prefix}:#{principal}:#{name}"
    |> String.replace(~r/[^A-Za-z0-9:_.-]/, "-")
  end
end

defmodule Broker.Router do
  use Plug.Router, copy_opts_to_assign: :settings
  require Logger

  plug :match
  plug :dispatch

  post "/credentials" do
    settings = conn.assigns.settings
    {:ok, body, conn} = Plug.Conn.read_body(conn)
    headers = Enum.group_by(conn.req_headers, &elem(&1, 0), &elem(&1, 1))

    if Broker.Signature.verify_request(settings.secret, headers, body) do
      answer = body |> JSON.decode!() |> answer_request(settings)
      send_json(conn, 200, answer)
    else
      send_json(conn, 401, %{error: "unsigned"})
    end
  end

  get "/callback" do
    settings = conn.assigns.settings
    conn = Plug.Conn.fetch_query_params(conn)
    %{"credential" => name, "principal" => principal} = conn.query_params
    {:ok, toolkit} = Broker.Name.read_toolkit(name)
    {:ok, session} = Broker.Sessions.fetch_session(name, principal)

    case Broker.Composio.fetch_status(settings, session, toolkit) do
      "ACTIVE" ->
        tell_wardrik(settings, %{type: "granted", credential: name, principal: principal})
        Logger.info("#{name} connected for #{principal}")
        Plug.Conn.send_resp(conn, 200, "#{name} is connected. You can close this tab.")

      status ->
        Plug.Conn.send_resp(conn, 409, "#{name} isn't connected yet (#{inspect(status)}).")
    end
  end

  match _ do
    Plug.Conn.send_resp(conn, 404, "")
  end

  defp answer_request(%{"credential" => name, "principal" => principal} = request, settings) do
    case Broker.Name.read_toolkit(name) do
      {:ok, toolkit} ->
        name
        |> Broker.Sessions.fetch_session(principal)
        |> answer_for_session(settings, request, toolkit)

      :error ->
        %{
          error:
            "#{name} doesn't name a toolkit. Name the credential for its toolkit and a label, such as gmail_work."
        }
    end
  end

  defp answer_for_session({:error, why}, _settings, _request, _toolkit) do
    Logger.warning(why)
    %{error: why}
  end

  defp answer_for_session({:ok, session}, settings, request, toolkit) do
    %{"credential" => name, "principal" => principal} = request

    case Broker.Composio.fetch_status(settings, session, toolkit) do
      "ACTIVE" ->
        Logger.info("#{name} for #{principal}, #{request["agent"]}")

        %{
          url: Broker.Composio.mcp_url(session),
          headers: %{"x-api-key" => settings.composio_key},
          expires_in: settings.ttl
        }

      status ->
        Logger.info("#{name} for #{principal}: #{inspect(status)}, sending a connect link")
        query = URI.encode_query(%{credential: name, principal: principal})
        callback = settings.public_url <> "/callback?" <> query
        settings
        |> Broker.Composio.create_link(session, toolkit, callback)
        |> answer_link()
    end
  end

  defp answer_link({:ok, link}), do: %{authorize: link}
  defp answer_link({:error, why}), do: %{error: why}

  defp tell_wardrik(settings, change) do
    body = JSON.encode!(change)
    signature = Broker.Signature.sign_body(settings.secret, body)
    headers = [{"content-type", "application/json"} | signature]
    %{status: 202} = Req.post!(settings.wardrik_url <> "/v1/broker", body: body, headers: headers)
  end

  defp send_json(conn, status, body) do
    conn
    |> Plug.Conn.put_resp_content_type("application/json")
    |> Plug.Conn.send_resp(status, JSON.encode!(body))
  end
end

settings = Broker.Settings.load()
{:ok, _sessions} = Broker.Sessions.start_link(settings)
{:ok, _server} = Bandit.start_link(plug: {Broker.Router, settings}, ip: {127, 0, 0, 1}, port: settings.port)
IO.puts("Broker listening on 127.0.0.1:#{settings.port}")
Process.sleep(:infinity)
