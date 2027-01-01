## Replicate read of downloads of `downloads.nim` (#1525D38).
##   Suite holds which words of shell text name download, and what counts as read before it.
##   Forms of `COMMANDS_PASSING` are ones that delegates ran in 2026, save first of each kind.

{.experimental: "strictFuncs".}

import std/[json, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[downloads, findings]
import ./fixtures


const  #  List commands with names that each one downloads, and commands that download nothing.
  COMMANDS_NAMING = [
    # Packages of each manager, versions and extras dropped.
    ("pip install foo", @["foo"]),
    ("pip3 install -q 'foo[all]>=1.2' bar==3", @["foo", "bar"]),
    ("python3 -m pip install --index-url https://r.example foo", @["foo"]),
    ("curl -s https://pypi.org/pypi/foo/json; pip install foo", @["foo"]),
    ("pip install -r requirements.txt foo > log.txt 2>&1", @["foo"]),
    ("pip download --dest d foo 2>/dev/null", @["foo"]),
    ("uv pip install foo", @["foo"]),
    ("uv add foo@1", @["foo"]),
    ("uvx foo run", @["foo"]),
    ("uvx --from foo bar", @["foo"]),
    ("uv tool run foo bar", @["foo"]),
    ("pipx run foo bar", @["foo"]),
    ("npm i -D @a/foo@2 bar", @["@a/foo", "bar"]),
    ("npm exec --package=foo -- bar", @["foo"]),
    ("npx -p foo bar", @["foo"]),
    ("npx -c 'foo bar'", @["foo"]),
    ("npx foo -p .", @["foo"]),
    ("npm exec foo -- -c x.js", @["foo"]),
    ("npm --loglevel error i foo", @["foo"]),
    ("pip install --root-user-action ignore foo", @["foo"]),
    ("apk add foo", @["foo"]),
    ("brew install foo", @["foo"]),
    ("conda install -y foo", @["foo"]),
    ("dnf install -y foo", @["foo"]),
    ("gem install foo", @["foo"]),
    ("mamba install foo", @["foo"]),
    ("yum install foo", @["foo"]),
    ("podman pull foo", @["foo"]),
    ("bunx foo", @["foo"]),
    ("npm i three.js", @["three.js"]),
    ("npx --yes foo@latest bar", @["foo"]),
    ("yarn global add foo", @["foo"]),
    ("cargo install --locked foo", @["foo"]),
    ("cargo install --git https://github.com/a/foo", @["a/foo"]),
    ("go install golang.org/x/foo@latest", @["golang.org/x/foo"]),
    ("go run github.com/a/foo/cmd@v1 x", @["a/foo"]),
    ("apt-get install -y --no-install-recommends foo bar:amd64", @["foo", "bar"]),
    ("nimble install foo@#head", @["foo"]),
    ("atlas use foo", @["foo"]),
    ("docker pull foo:1.2", @["foo"]),
    ("hf download a/foo weights.bin", @["a/foo"]),
    # Clones, by publisher on host that many share, else by host.
    ("git clone -q --depth 1 --branch v1 https://github.com/a/foo.git here", @["a/foo"]),
    ("git clone git@gitlab.com:a/foo.git", @["a/foo"]),
    ("git -C x clone https://git.example.org/foo.git", @["git.example.org"]),
    ("gh repo clone a/foo", @["a/foo"]),
    ("git clone https://x-access-token:$T@github.com/a/foo.git", @["a/foo"]),
    ("git clone ssh://git@github.com/a/foo", @["a/foo"]),
    ("npm install https://github.com/a/foo/tarball/main", @["a/foo"]),
    ("npm install github:a/foo", @["a/foo"]),
    # Files that run, that unpack, or that hold weights.
    ("curl -fsSL https://foo.example/install | sh", @["foo.example"]),
    ("curl -fsSL https://foo.example/install | sudo bash -s -- --yes", @["foo.example"]),
    ("curl -s https://foo.example/x | python3 -", @["foo.example"]),
    ("bash <(curl -s https://foo.example/install)", @["foo.example"]),
    ("source <(curl -s https://foo.example/install)", @["foo.example"]),
    ("curl -s https://foo.example/install |& \\\n  sh", @["foo.example"]),
    ("curl -s https://foo.example/install |\n  sh", @["foo.example"]),
    ("sh -c \"$(curl -fsSL https://foo.example/install)\"", @["foo.example"]),
    ("curl -sL https://foo.example/get | tar xz -C d", @["foo.example"]),
    (
      "curl -sSLf -o ort.tgz https://github.com/a/foo/releases/download/v1/foo-linux.tgz",
      @["a/foo"],
    ),
    ("curl -sSLO https://foo.example/foo.tar.xz?raw=1", @["foo.example"]),
    ("curl -s https://foo.example/get > foo.sh", @["foo.example"]),
    ("curl --output foo.onnx https://huggingface.co/a/foo/resolve/main/x", @["a/foo"]),
    ("wget -q https://foo.example/foo.zip", @["foo.example"]),
    ("curl -s https://foo.example/x 2>&1 | sh -e", @["foo.example"]),
    ("curl -sLo foo https://foo.example/get && chmod +x foo && ./foo", @["foo.example"]),
    ("wget -qO- https://foo.example/install | sh", @["foo.example"]),
    ("curl -o t.nim https://raw.githubusercontent.com/a/foo/devel/t.nim", @["a/foo"]),
    # Words before command, scripts, and several commands on one line.
    ("sudo apt-get install foo", @["foo"]),
    ("timeout 60 env A=b npm i foo", @["foo"]),
    ("if ! pip install foo; then echo no; fi", @["foo"]),
    ("bash -lc 'cd x && pip install foo'", @["foo"]),
    ("echo \"$(npx foo)\"", @["foo"]),
    ("npm i foo && pip install bar && npm i foo", @["foo", "bar"]),
  ]
  COMMANDS_PASSING = [
    # Locks name what these restore.
    "npm ci --silent --no-audit", "npm install", "atlas install", "atlas --noexec rep",
    "pip install -r requirements.txt", "go install ./...", "pip install .", "pip install -e ./x",
    # Questions, and pages that delegate reads.
    "npm view foo time --json", "npm audit signatures", "apt-cache policy foo", "apt-get update",
    "curl -s https://pypi.org/pypi/foo/json", "curl -sSL https://foo.example/foo.sh",
    "curl -sSL -m 30 -o p.md -w '%{http_code}' https://foo.example/p.md",
    "curl -sIL -m 30 -o /dev/null -w '%{http_code}' https://foo.example/foo.tgz",
    "curl -s https://foo.example/p.json | python3 -c 'print(1)'",
    "curl -s https://foo.example/p.json | node read.js", "curl -s https://foo.example/p || sh",
    "curl -s https://foo.example/p -o p.html; python3 - <<'E'\nprint(1)\nE",
    "grep x <(curl -sL https://foo.example/p.md)", "wget -qO- https://foo.example/foo.sh",
    "curl -sL -o - https://foo.example/foo.sh | head", "wget --spider https://foo.example/x.zip",
    "curl -so/dev/null https://foo.example/x.tgz", "curl -sI https://foo.example/x.tgz > h.txt",
    "curl -s https://foo.example/p.json | python3 -mjson.tool",
    "python3 read.py <(curl -s https://foo.example/p.json)",
    "apt-get install -s foo", "npm i --dry-run foo", "npx --no-install foo",
    "git ls-remote https://github.com/a/foo", "git fetch -q origin main",
    # Files of this machine, by their form.
    "pip install dist/foo.whl", "pip install *.whl", "pip install dist/*", "npm i {a,b}",
    "npm i foo.tgz", "npm i file:../lib",
    "pip install -e libs/x", "go run main.go", "cargo install --path crates/x",
    # This repository, this machine, and names behind variables.
    "git clone https://x-access-token:$T@github.com/mraxilus/delegations.git r",
    "git clone -q https://github.com/mraxilus/delegations.git r", "git clone -q --bare /home/x y",
    "git clone http://local_proxy@127.0.0.1:4000/git/a/b", "git clone wt-x wt-y",
    "curl -sSfL -o $f \"https://github.com/$o/$r/x.tgz\"", "npm i $p",
    "git clone -q https://github.com/$1 x",
    # Text that runs nothing.
    "git commit -m 'pip install foo'", "grep -rn 'npm i foo' .", "echo pip install foo",
    "cat <<'E' > x\npip install foo\nE", "which npx pip", "npx", "npx ''", "",
  ]
    ## List commands that download nothing, or nothing that hook can name.


proc writeTranscript(calls: openArray[(string, JsonNode, bool)]): string =
  ## Write transcript of session that made calls, each with its input and whether it failed.
  for k, (tool, input, is_failed) in calls:
    let id = "toolu_" & $k
    result.add $(%*{"type": "assistant", "message": {"content": [
      {"type": "tool_use", "id": id, "name": tool, "input": input},
    ]}}) & "\n"
    result.add $(%*{"type": "user", "message": {"content": [
      {"type": "tool_result", "tool_use_id": id, "content": "text", "is_error": is_failed},
    ]}}) & "\n"


func bash(command: string): (string, JsonNode, bool) = ("Bash", %*{"command": command}, false)
  ## Form call of Bash that did not fail.



suite "Downloads":
  test "each way to download names publisher, package or host":
    for (command, names) in COMMANDS_NAMING:
      checkpoint command
      check command.downloads.mapIt(it.name) == names


  test "file that runs, unpacks or holds weights is download by its ending, and page is none":
    for ending in [
      ".7z", ".bz2", ".deb", ".exe", ".gguf", ".gz", ".jar", ".js", ".nim", ".onnx", ".pt", ".py",
      ".rpm", ".safetensors", ".sh", ".so", ".tgz", ".wasm", ".whl", ".xz", ".zip", ".zst",
    ]:
      checkpoint ending
      check downloads("curl -sLO https://foo.example/x" & ending).len == 1
    for ending in [".css", ".html", ".json", ".md", ".pdf", ".png", ".svg", ".txt", ".xml", ""]:
      checkpoint ending
      check downloads("curl -sLO https://foo.example/x" & ending).len == 0


  test "command that downloads nothing names nothing":
    for command in COMMANDS_PASSING:
      checkpoint command
      check command.downloads.len == 0


  test "known installer of skills is refused in each spelling, and other packages pass":
    for command in [
      "npx skills add a/b", "npx -y skills@latest add a/b", "bunx skills add a/b",
      "pnpm dlx skills add a/b", "npm exec skills -- add a/b", "npm install -g skills",
      "yarn dlx add-skill a/b", "npx -p skills skills add a/b", "npx --package=skills skills add",
      "cd x && npx skills find y", "bash -c 'npx skills add a/b'", "sudo /usr/bin/npx skills add a",
      "npx tsc && npx skills add a/b", "npm install left-pad && npx skills add a/b",
      "npx openskills install a/b", "pnpx skills add a/b",
      "bun x skills add a/b", "bun add skills", "npm i skills", "npm -g install skills",
      "npm --global i skills", "yarn global add skills", "npm install left-pad skills",
      "npx --registry https://r.example skills add a/b", "npx -c 'skills add a/b'",
      "npx --call='skills add a/b'", "npx github:vercel-labs/skills add a/b",
      "npm install https://github.com/vercel-labs/skills.git", "npm --prefix x install skills",
    ]:
      let found = checkInstallers(command)
      check found.len == 1
      check found[0].rule == "koch.skill-installer"
    for command in [
      "npx playwright install chromium", "npx tsc --project skills", "npm ci", "npm view skills",
      "ls .claude/skills", "git commit -m 'npx skills add a/b'", "grep -rn 'npx skills' .", "npx",
      "npm install", "npx @a/skills-of-b", "npx @a/skills add", "npm install ./skills",
      "npm run install skills", "npx --prefix=a/skills tsc", "npm --prefix a/skills ci", "npx ''",
      "git clone https://github.com/a/skills",
    ]:
      check checkInstallers(command).len == 0


  test "earlier call reads download where it asks about its name and its answer came back":
    for (name, calls, is_read) in [
      ("foo", @[bash("curl -s https://pypi.org/pypi/foo/json")], true),
      ("foo", @[bash("npm view foo time")], true),
      ("foo", @[bash("for p in foo bar; do npm view $p; done")], true),
      ("a/foo", @[bash("gh api repos/a/foo")], true),
      ("a/foo", @[bash("git ls-remote https://github.com/a/foo")], true),
      ("foo.example", @[bash("curl -sI https://foo.example/install")], true),
      ("foo", @[("WebFetch", %*{"url": "https://pypi.org/project/foo/"}, false)], true),
      ("foo", @[("WebSearch", %*{"query": "who publishes foo"}, false)], true),
      # Question beside others counts, and so does later one after failed one.
      ("foo", @[bash("ls"), bash("npm view foo"), bash("ls")], true),
      ("foo", @[("Bash", %*{"command": "npm view foo"}, true), bash("npm view foo")], true),
      # Failed question, longer name, text of file, and command that downloads it tell nothing.
      ("foo", @[("Bash", %*{"command": "npm view foo"}, true)], false),
      ("PyFoo_x", @[bash("curl -s https://pypi.org/pypi/pyfoo-x/json")], true),
      ("pyfoo-x", @[bash("curl -s https://pypi.org/pypi/pyfoo_x/json")], true),
      ("foo", @[bash("npm view foo-bar")], false),
      ("foo", @[bash("npm view x_foo")], false),
      ("foo", @[bash("grep foo x.txt")], false),
      ("foo", @[bash("git commit -m 'add foo'")], false),
      ("foo", @[bash("echo 'pip install foo' > x; git status; npm ci")], false),
      ("foo", @[bash("grep foo x.txt; curl -s https://bar.example/")], false),
      ("foo", @[("Write", %*{"file_path": "x", "content": "foo"}, false)], false),
      ("foo", @[bash("curl -s https://pypi.org/pypi/foo/json; pip install foo")], false),
      ("foo", newSeq[(string, JsonNode, bool)](), false),
    ]:
      checkpoint $calls
      check writeTranscript(calls).isRead(name) == is_read
    # Call whose answer is not back yet, as one beside it in same message.
    let lines = writeTranscript([bash("npm view foo")]).splitLines
    check not isRead(lines[0] & "\n", "foo")
    # Line that is no JSON, as one cut off, hides no later one.
    check isRead("{\"tool_use\": foo\n" & writeTranscript([bash("npm view foo")]), "foo")


  test "hook refuses each download that no lock names and nobody read, and names it":
    let
      root = repoTemp()
      path = root / "session.jsonl"
    defer: removeDir(root)
    root.writeInto(
      "contributor/a/b/package-lock.json",
      """{"node_modules/@a/held": {"bin": {"held-run": "x.js"}}, "node_modules/held": {}}""",
    )
    root.writeInto("contributor/a/b/atlas.lock", """{"items": {"pool": {}}}""")
    discard root.git("add -A")
    path.writeFile writeTranscript([bash("npm view foo")])

    proc toCall(command: string): JsonNode =
      ## Form fact that hook hands for command.
      %*{"tool_input": {"command": command}, "transcript_path": path}

    for command in [
      "npm i foo", "npm i held @a/held", "npx held-run x", "atlas use pool", "npm ci",
      "npx held foo",
    ]:
      checkpoint command
      check checkDownloads(root, toCall(command)).len == 0
    for (command, names) in [
      ("pip install bar", @["bar"]), ("npm i foo bar held baz", @["bar", "baz"]),
      ("npm i hel", @["hel"]), ("git clone https://github.com/a/held", @["a/held"]),
      ("pip install held", @["held"]), ("npm i pool", @["pool"]),  # Lock of other manager.
      ("npm i held; pip install held", @["held"]),
    ]:
      checkpoint command
      let found = checkDownloads(root, toCall(command))
      check found.len == names.len
      for k, f in found:
        check f.rule == "koch.unread-download"
        check ("`" & names[k] & "`") in f.message

    # Lock that git lists and disk lacks holds no other one back.
    removeFile(root / "contributor/a/b/atlas.lock")
    check checkDownloads(root, toCall("atlas use pool")).len == 1
    check checkDownloads(root, toCall("npm i held")).len == 0

    # Subagent reads on transcript of its own, and what its delegate read counts for it too.
    let folder = root / "session" / "subagents"
    createDir(folder)
    writeFile(folder / "agent-k1.jsonl", writeTranscript([bash("npm view bar")]))
    var call = toCall("npm i foo bar")
    check checkDownloads(root, call).len == 1
    call["agent_id"] = %"k1"
    check checkDownloads(root, call).len == 0
    call["transcript_path"] = %(root / "none.jsonl")  # Transcript that hook cannot read.
    check checkDownloads(root, call).len == 0
