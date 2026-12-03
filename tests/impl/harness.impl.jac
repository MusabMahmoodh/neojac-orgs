impl Checks.note(ok: bool, what: str, detail: str = "") {
    self.ran += 1;
    if not ok {
        self.failed += 1;
    }
    if not self.quiet or not ok {
        print(f"{'ok' if ok else 'FAILED'}: {what}{': ' + detail if detail != '' else ''}");
        sys.stdout.flush();
    }
}

impl Checks.turned(got: dict[str, any], code: str, what: str) {
    self.note(
        got.get("refused", "") == code,
        what,
        "" if got.get("refused", "") == code else json.dumps(got)[:300],
    );
}

impl Checks.gave(got: dict[str, any], want: any, what: str) {
    ok = "data" in got and got["data"] == want;
    self.note(ok, what, "" if ok else json.dumps(got)[:300]);
}

impl needed(name: str) -> str {
    got = os.environ.get(name, "");
    if got == "" {
        sys.stderr.write(f"set {name}: see tests/README.md\n");
        sys.exit(2);
    }
    return got;
}

impl run(args: list[str], env: dict[str, str] = {}, cwd: str = ".", limit: float = 900.0) -> Ran {
    whole: dict[str, str] = dict(os.environ);
    for (name, value) in env.items() {
        whole[name] = value;
    }
    try {
        done = subprocess.run(
            args,
            env=whole,
            cwd=cwd,
            timeout=limit,
            capture_output=True,
            encoding="utf-8",
            errors="replace",
        );
        return Ran(code=done.returncode, out=done.stdout, err=done.stderr);
    } except subprocess.TimeoutExpired {
        return Ran(code=-1, out="", err=f"still running after {limit} s");
    }
}

impl must(args: list[str], env: dict[str, str] = {}, cwd: str = ".") -> str {
    got = run(args, env, cwd);
    if got.code != 0 {
        raise RuntimeError(
            f"{os.path.basename(args[0])} {' '.join(args[1:3])} failed: "
                + (got.out + got.err)[-3000:],
        );
    }
    return got.out;
}

impl write_file(path: str, text: str) {
    with open(path, "w") as f {
        f.write(text);
    }
}

impl free(port: int) -> bool {
    try {
        with socket.create_connection(("127.0.0.1", port), timeout=1.0) as _s {
            return False;
        }
    } except OSError {
        return True;
    }
}

impl data(got: dict[str, any]) -> any {
    return got.get("data");
}

impl Work.at(name: str) -> str {
    return os.path.join(self.dir, name);
}

impl Work.store(name: str) -> dict[str, str] {
    out: dict[str, str] = {"JAC_WEB_DATA": self.at(name + "-data")};
    if self.place != "" {
        out["JAC_STORE_SCHEMA"] = "orgs_" + name.replace("-", "_");
        for kind in ["STORE", "AUTH", "LIMITS", "SCHEDULE", "FILES"] {
            out["JAC_" + kind + "_TLS"] = "off";
        }
    }
    return out;
}

impl Work.program(name: str, orgs: str) -> str {
    project = self.at(name);
    if not os.path.exists(project) {
        shutil.copytree(
            os.path.join(self.repo, "tests", "app_project"),
            project,
            ignore=shutil.ignore_patterns(".jac", "dist"),
        );
        write_file(
            os.path.join(project, "jac.toml"),
            f"[project]\nname = \"orgsapp\"\n\n[packages]\norgs = {{ path = \"{orgs}\" }}\n",
        );
    }
    args = [self.neojac, "build", "web"];
    if self.place != "" {
        args += ["--place", self.place];
    }
    must(args, cwd=project);
    dist = os.path.join(project, "dist");
    for found in sorted(os.listdir(dist)) {
        if found.startswith("web") {
            path = os.path.join(dist, found);
            return os.path.join(path, "web") if os.path.isdir(path) else path;
        }
    }
    raise RuntimeError("neojac build made no web");
}

impl Instance.postinit {
    self.process = None;
}

impl Instance.start -> bool {
    whole: dict[str, str] = dict(os.environ);
    for (name, value) in self.env.items() {
        whole[name] = value;
    }
    with open(self.log, "a") as out {
        self.process = subprocess.Popen(
            [self.program], env=whole, stdout=out, stderr=out, stdin=subprocess.DEVNULL
        );
    }
    for _ in range(150) {
        if self.said().count("listening on") > 0 and not free(self.port) {
            return True;
        }
        if self.process.poll() is not None {
            return False;
        }
        time.sleep(0.2);
    }
    return False;
}

impl Instance.said -> str {
    with open(self.log) as f {
        return f.read();
    }
}

impl Instance.stop {
    if self.process is not None {
        self.process.terminate();
        self.process.wait(30);
        self.process = None;
    }
}

impl Instance.post(
    path: str, body: dict[str, any], token: str = "", source: str = "127.0.0.1"
) -> Reply {
    heads: dict[str, str] = {"Content-Type": "application/json"};
    if token != "" {
        heads["Authorization"] = "Bearer " + token;
    }
    link = http.client.HTTPConnection(
        "127.0.0.1", self.port, timeout=60.0, source_address=(source, 0)
    );
    try {
        link.request("POST", path, json.dumps(body).encode("utf-8"), heads);
        got = link.getresponse();
        text = got.read().decode("utf-8", "replace");
        if got.status != 200 {
            return Reply(status=got.status, data=text[:300]);
        }
        whole: dict[str, any] = json.loads(text);
        return Reply(status=200, data=whole.get("data"));
    } except OSError as gone {
        return Reply(status=-1, data=f"no reply: {type(gone).__name__}");
    } finally {
        link.close();
    }
}

impl Instance.ask(function: str, args: dict[str, any] = {}, token: str = "") -> dict[str, any] {
    got = self.post(f"/__jac/call/web/api/{function}", {"args": args}, token);
    if got.status != 200 {
        return {"status": got.status, "detail": got.data};
    }
    if isinstance(got.data, str) {
        try {
            inner: dict[str, any] = json.loads(got.data);
            return inner;
        } except ValueError {
            return {"data": got.data};
        }
    }
    return {"data": got.data};
}

impl Instance.me(token: str) -> str {
    return str(self.ask("me", {}, token).get("data", ""));
}

impl instance(w: Work, program: str, port: int, name: str, store: dict[str, str]) -> Instance {
    env: dict[str, str] = {"NEOJAC_TELEMETRY": "off", "JAC_WEB_LISTEN": f"127.0.0.1:{port}"};
    for (k, v) in store.items() {
        env[k] = v;
    }
    one = Instance(program=program, port=port, env=env, log=w.at(f"{name}.log"));
    if not one.start() {
        raise RuntimeError(f"{name} did not start: " + one.said()[-1500:]);
    }
    return one;
}

impl source -> str {
    k = sources[0];
    sources[0] = k + 1;
    return f"127.0.{k // 250 + 1}.{k % 250 + 2}";
}

impl accounts(one: Instance, names: list[str]) -> dict[str, str] {
    tokens: dict[str, str] = {};
    for n in names {
        got = one.post(
            "/__jac/auth/register",
            {"username": n, "email": n + "@example.com", "password": "correct horse " + n},
            "",
            source(),
        );
        if got.status != 200 or not isinstance(got.data, dict) {
            raise RuntimeError(f"register {n}: {got.status} {got.data}");
        }
        tokens[n] = str(got.data["token"]);
    }
    return tokens;
}
