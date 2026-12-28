# Checks every pack in this repository against FORMAT.md and CONTRIBUTING.md.
#
#   elixir scripts/check.exs            every pack
#   elixir scripts/check.exs NAME ...   the packs named
#
# Prints each problem, and exits 1 if there is any.

Mix.install([{:yaml_elixir, "~> 2.11"}])

defmodule Check do
  @root Path.expand("..", __DIR__)
  @name ~r/\A[a-z][a-z0-9-]*\z/
  @version ~r/\A\d+\.\d+\.\d+\z/
  @placeholder ~r/(?<!\$)\{\{\s*([a-z0-9_.-]+)\s*\}\}/
  @builtins ["timezone", "org"]
  @top_keys ~w(name version summary wardrik inputs needs first_ask)
  @needs_keys ~w(secrets accounts servers apis computers notify_targets local)
  @local_keys ~w(harnesses checkouts roles bindings workspace)
  @account_keys ~w(about app many server)
  @server_keys ~w(gated except)
  @agent_keys_left_out ~w(model owner org channels)
  @sections [
    "What it does",
    "What it does without asking",
    "What it asks first",
    "What it never does",
    "Budget"
  ]
  @secret_patterns [
    ~r/sk-[A-Za-z0-9_-]{20,}/,
    ~r/xox[abposr]-[A-Za-z0-9-]{10,}/,
    ~r/gh[pousr]_[A-Za-z0-9]{20,}/,
    ~r/github_pat_[A-Za-z0-9_]{20,}/,
    ~r/whsec_[A-Za-z0-9+\/=]{20,}/,
    ~r/AKIA[0-9A-Z]{16}/
  ]

  def run(names) do
    problems =
      names
      |> choose_packs()
      |> Enum.flat_map(&check_pack/1)

    Enum.each(problems, &IO.puts/1)
    report(problems)
  end

  defp report([]), do: IO.puts("Every pack checks out.")

  defp report(problems) do
    IO.puts("\n#{length(problems)} problems.")
    System.halt(1)
  end

  defp choose_packs([]) do
    @root
    |> Path.join("*/pack.yaml")
    |> Path.wildcard()
    |> Enum.map(&Path.dirname/1)
  end

  defp choose_packs(names), do: Enum.map(names, &Path.join(@root, &1))

  defp check_pack(dir) do
    name = Path.basename(dir)
    manifest_path = Path.join(dir, "pack.yaml")

    case read_yaml(manifest_path, %{}) do
      {:ok, manifest} -> check_manifest(dir, name, manifest)
      {:error, why} -> ["#{name}/pack.yaml: #{why}"]
    end
  end

  defp check_manifest(dir, name, manifest) do
    pack = %{dir: dir, name: name, manifest: manifest, agents: read_agents(dir)}

    Enum.concat([
      check_top(pack),
      check_inputs(pack),
      check_needs(pack),
      check_agents(pack),
      check_policies(pack),
      check_files(pack),
      check_workflows(pack),
      check_placeholders(pack),
      check_secrets(pack),
      check_readme(pack),
      check_first_ask(pack)
    ])
  end

  defp check_top(%{name: name, manifest: manifest}) do
    unknown = manifest |> Map.keys() |> Enum.reject(&(&1 in @top_keys))

    [
      unless(Regex.match?(@name, name), do: "#{name}: name the folder with lower-case letters, digits and -"),
      unless(manifest["name"] == name, do: "#{name}/pack.yaml: name is the folder's name, #{name}"),
      unless(match_text?(@version, manifest["version"]), do: "#{name}/pack.yaml: version is MAJOR.MINOR.PATCH"),
      check_summary(name, manifest["summary"]),
      unless(is_binary(manifest["wardrik"]), do: "#{name}/pack.yaml: wardrik names the oldest daemon version"),
      unless(unknown == [], do: "#{name}/pack.yaml: unknown keys #{Enum.join(unknown, ", ")}")
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp check_summary(_name, summary) when is_binary(summary) and byte_size(summary) <= 120, do: nil
  defp check_summary(name, _summary), do: "#{name}/pack.yaml: summary is one sentence of at most 120 characters"

  defp match_text?(regex, text) when is_binary(text), do: Regex.match?(regex, text)
  defp match_text?(_regex, _text), do: false

  defp check_inputs(%{name: name, manifest: manifest}) do
    inputs = Map.get(manifest, "inputs", [])
    names = Enum.map(inputs, & &1["name"])
    duplicates = Enum.uniq(names -- Enum.uniq(names))

    problems =
      Enum.flat_map(inputs, fn input ->
        [
          unless(match_text?(~r/\A[a-z][a-z0-9_]*\z/, input["name"]), do: "#{name}/pack.yaml: an input's name is lower-case letters, digits and _"),
          unless(is_binary(input["ask"]), do: "#{name}/pack.yaml: input #{input["name"]} needs ask"),
          unless(Map.has_key?(input, "example") or Map.has_key?(input, "default"), do: "#{name}/pack.yaml: input #{input["name"]} needs an example or a default")
        ]
      end)

    [unless(duplicates == [], do: "#{name}/pack.yaml: inputs named twice: #{Enum.join(duplicates, ", ")}") | problems]
    |> Enum.reject(&is_nil/1)
  end

  defp check_needs(%{name: name, manifest: manifest}) do
    needs = Map.get(manifest, "needs", %{})
    local = Map.get(needs, "local", %{})
    unknown_needs = needs |> Map.keys() |> Enum.reject(&(&1 in @needs_keys))
    unknown_local = local |> Map.keys() |> Enum.reject(&(&1 in @local_keys))

    secrets =
      needs
      |> Map.get("secrets", [])
      |> Enum.reject(&(is_binary(&1["name"]) and (&1["generate"] == true or is_binary(&1["ask"]))))
      |> Enum.map(fn secret -> "#{name}/pack.yaml: secret #{inspect(secret["name"])} needs ask, or generate: true" end)

    [
      unless(unknown_needs == [], do: "#{name}/pack.yaml: unknown needs #{Enum.join(unknown_needs, ", ")}"),
      unless(unknown_local == [], do: "#{name}/pack.yaml: local can't set #{Enum.join(unknown_local, ", ")}")
      | secrets ++
          check_accounts(name, Map.get(needs, "accounts", %{})) ++
          check_notify_targets(name, Map.get(needs, "notify_targets", %{}))
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp check_notify_targets(name, targets) do
    targets
    |> Enum.reject(fn {_target, settings} -> is_map(settings) and is_binary(settings["url"]) end)
    |> Enum.map(fn {target, _settings} -> "#{name}/pack.yaml: notify target #{target} needs a url, since a target is a webhook" end)
  end

  defp check_accounts(name, accounts) do
    Enum.flat_map(accounts, fn {slot, account} ->
      unknown = account |> Map.keys() |> Enum.reject(&(&1 in @account_keys))
      unknown_server = account |> Map.get("server", %{}) |> Map.keys() |> Enum.reject(&(&1 in @server_keys))

      [
        unless(is_binary(account["app"]), do: "#{name}/pack.yaml: account #{slot} names its app"),
        unless(unknown == [], do: "#{name}/pack.yaml: account #{slot} can't set #{Enum.join(unknown, ", ")}"),
        unless(unknown_server == [],
          do: "#{name}/pack.yaml: account #{slot}'s server can't set #{Enum.join(unknown_server, ", ")}"
        )
      ]
    end)
  end

  defp read_agents(dir) do
    dir
    |> Path.join("agents/*.md")
    |> Path.wildcard()
    |> Map.new(fn path -> {Path.basename(path, ".md"), read_agent(path)} end)
  end

  defp read_agent(path) do
    with {:ok, text} <- File.read(path),
         [_before, frontmatter, body] <- String.split(text, ~r/^---\s*$/m, parts: 3),
         {:ok, settings} <- frontmatter |> fill_placeholders() |> parse_yaml() do
      {:ok, settings, body}
    else
      {:error, why} -> {:error, why}
      _no_frontmatter -> {:error, "starts with YAML frontmatter between --- lines"}
    end
  end

  defp check_agents(%{name: name, agents: agents} = pack) when map_size(agents) == 0,
    do: ["#{name}: has no agents/*.md" | check_agent_list(pack)]

  defp check_agents(pack), do: check_agent_list(pack)

  defp check_agent_list(%{name: name, agents: agents} = pack) do
    targets = read_notify_targets(pack.manifest)

    Enum.flat_map(agents, fn
      {agent, {:ok, settings, _body}} -> check_agent(pack, "#{name}/agents/#{agent}.md", settings, targets)
      {agent, {:error, why}} -> ["#{name}/agents/#{agent}.md: #{why}"]
    end)
  end

  defp read_notify_targets(manifest) do
    manifest
    |> get_in(["needs", "notify_targets"])
    |> Kernel.||(%{})
    |> Map.keys()
  end

  defp check_agent(pack, file, settings, targets) do
    left_out = Enum.filter(@agent_keys_left_out, &Map.has_key?(settings, &1))

    [
      unless(left_out == [], do: "#{file}: leave out #{Enum.join(left_out, ", ")}"),
      check_agent_policy(pack, file, settings["policy"]),
      check_notify(file, settings["notify"], targets),
      check_shared(file, settings["workspace"])
      | check_triggers(file, Map.get(settings, "triggers", []))
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp check_agent_policy(pack, file, policy) when is_binary(policy) do
    path = Path.join([pack.dir, "policies", policy <> ".yaml"])
    unless File.exists?(path), do: "#{file}: its policy #{policy} isn't in policies/"
  end

  defp check_agent_policy(_pack, file, _policy), do: "#{file}: name a policy from the pack's policies/"

  defp check_shared(file, %{"shared" => shared}) when is_map(shared) do
    agent = Path.basename(file, ".md")

    later =
      for {_mount, %{"agent" => "agent:" <> other}} <- shared,
          other >= agent,
          do: other

    unless later == [],
      do: "#{file}: agents are created in name order, so this agent can't share the workspace of #{Enum.join(later, ", ")}, which is created later"
  end

  defp check_shared(_file, _workspace), do: nil

  defp check_notify(_file, nil, _targets), do: nil

  defp check_notify(file, notify, targets) do
    unknown =
      notify
      |> List.wrap()
      |> Enum.flat_map(&read_route_targets/1)
      |> Enum.reject(&(&1 in targets or &1 == "slack:filled"))

    unless unknown == [],
      do: "#{file}: notify only to targets the pack's notify_targets declares, or to a Slack room from an input, not #{Enum.join(unknown, ", ")}"
  end

  defp read_route_targets(%{"to" => to}), do: List.wrap(to)
  defp read_route_targets(target) when is_binary(target), do: [target]
  defp read_route_targets(_route), do: []

  defp check_triggers(file, triggers) do
    triggers
    |> Enum.filter(&(Map.has_key?(&1, "every") or Map.has_key?(&1, "at")))
    |> Enum.reject(&(&1["timezone"] in ["filled", "Etc/UTC"]))
    |> Enum.map(fn trigger -> "#{file}: trigger #{trigger["name"]} sets timezone: \"{{timezone}}\"" end)
  end

  defp check_policies(%{dir: dir, name: name}) do
    dir
    |> Path.join("policies/*.yaml")
    |> Path.wildcard()
    |> Enum.flat_map(&check_policy(name, &1))
  end

  defp check_policy(name, path) do
    file = "#{name}/policies/#{Path.basename(path)}"

    case read_yaml(path, %{}) do
      {:ok, %{"budget" => %{}}} -> []
      {:ok, _policy} -> ["#{file}: sets a budget"]
      {:error, why} -> ["#{file}: #{why}"]
    end
  end

  defp check_files(%{dir: dir, name: name, agents: agents}) do
    dir
    |> Path.join("files/*")
    |> Path.wildcard()
    |> Enum.map(&Path.basename/1)
    |> Enum.reject(&Map.has_key?(agents, &1))
    |> Enum.map(fn folder -> "#{name}/files/#{folder}: names no agent of the pack" end)
  end

  defp check_workflows(%{dir: dir, name: name, agents: agents}) do
    dir
    |> Path.join("workflows/*.yaml")
    |> Path.wildcard()
    |> Enum.flat_map(&check_workflow(&1, "#{name}/workflows/#{Path.basename(&1)}", agents))
  end

  defp check_workflow(path, file, agents) do
    case read_yaml(path, %{}) do
      {:ok, %{"jobs" => %{} = jobs}} -> check_step_agents(jobs, file, agents)
      {:ok, _workflow} -> ["#{file}: has no jobs"]
      {:error, why} -> ["#{file}: #{why}"]
    end
  end

  defp check_step_agents(jobs, file, agents) do
    for {_id, %{"steps" => steps}} <- jobs,
        %{"agent" => agent} <- steps,
        not Map.has_key?(agents, agent),
        do: "#{file}: its step's agent #{agent} isn't in agents/"
  end

  defp check_placeholders(%{dir: dir, name: name, manifest: manifest}) do
    inputs = manifest |> Map.get("inputs", []) |> Enum.map(& &1["name"])
    slots = manifest |> get_in(["needs", "accounts"]) |> Kernel.||(%{}) |> Map.keys()
    known = inputs ++ @builtins ++ Enum.map(slots, &"accounts.#{&1}")
    used = dir |> list_text_files() |> Enum.flat_map(&read_placeholders/1)
    used_names = used |> Enum.map(&elem(&1, 1)) |> Enum.uniq()

    unknown =
      used
      |> Enum.reject(fn {_file, placeholder} -> placeholder in known end)
      |> Enum.map(fn {file, placeholder} -> "#{name}/#{file}: {{#{placeholder}}} is no input of the pack" end)

    unused =
      inputs
      |> Enum.reject(&(&1 in used_names))
      |> Enum.map(fn input -> "#{name}/pack.yaml: input #{input} is never used" end)

    Enum.uniq(unknown) ++ unused
  end

  defp list_text_files(dir) do
    ["pack.yaml", "agents/**/*", "policies/**/*", "workflows/**/*", "files/**/*"]
    |> Enum.flat_map(&Path.wildcard(Path.join(dir, &1)))
    |> Enum.filter(&File.regular?/1)
    |> Enum.map(&{Path.relative_to(&1, dir), &1})
  end

  defp read_placeholders({file, path}) do
    @placeholder
    |> Regex.scan(File.read!(path), capture: :all_but_first)
    |> Enum.map(fn [placeholder] -> {file, placeholder} end)
  end

  defp check_secrets(%{dir: dir, name: name}) do
    dir
    |> Path.join("**/*")
    |> Path.wildcard(match_dot: true)
    |> Enum.filter(&File.regular?/1)
    |> Enum.filter(&hold_secret?/1)
    |> Enum.map(fn path -> "#{name}/#{Path.relative_to(path, dir)}: looks like it holds a secret" end)
  end

  defp hold_secret?(path) do
    text = File.read!(path)
    Enum.any?(@secret_patterns, &Regex.match?(&1, text))
  end

  defp check_readme(%{dir: dir, name: name}) do
    path = Path.join(dir, "README.md")

    case File.read(path) do
      {:ok, text} -> check_sections(name, text)
      {:error, _reason} -> ["#{name}: has no README.md"]
    end
  end

  defp check_sections(name, text) do
    headings =
      ~r/^## (.+)$/m
      |> Regex.scan(text, capture: :all_but_first)
      |> List.flatten()
      |> Enum.map(&String.trim/1)

    @sections
    |> Enum.reject(fn section -> Enum.any?(headings, &String.starts_with?(&1, section)) end)
    |> Enum.map(fn section -> "#{name}/README.md: has no ## #{section} section" end)
  end

  defp check_first_ask(%{name: name, manifest: %{"first_ask" => first_ask}, agents: agents}) do
    agent = first_ask["agent"]

    [
      unless(Map.has_key?(agents, agent), do: "#{name}/pack.yaml: first_ask names no agent of the pack"),
      unless(is_binary(first_ask["message"]), do: "#{name}/pack.yaml: first_ask needs a message")
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp check_first_ask(_pack), do: []

  defp read_yaml(path, default) do
    case File.read(path) do
      {:ok, text} -> text |> fill_placeholders() |> parse_yaml(default)
      {:error, reason} -> {:error, "can't be read: #{reason}"}
    end
  end

  defp parse_yaml(text, default \\ %{}) do
    case YamlElixir.read_from_string(text) do
      {:ok, nil} -> {:ok, default}
      {:ok, %{} = parsed} -> {:ok, parsed}
      {:ok, _other} -> {:error, "isn't a YAML mapping"}
      {:error, error} -> {:error, "isn't valid YAML: #{Exception.message(error)}"}
    end
  end

  # Placeholders are checked on the file as written. YAML is parsed with each one filled in, as
  # rik fills them.
  defp fill_placeholders(text), do: Regex.replace(@placeholder, text, "filled")
end

Check.run(System.argv())
