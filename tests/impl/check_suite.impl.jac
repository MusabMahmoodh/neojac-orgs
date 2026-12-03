impl plant(dir: str) -> list[str] {
    files: dict[str, str] = {
        "jac.toml": "[project]\nname = \"planted\"\nexclude = [\"skipped\", \"*.gen.jac\"]\n",
        "orgs-scope.txt": "trust glue.jac\ntrust jobs/*.jac\n",
        "s1.jac": "import from stdjac { jobj }\n",
        "s1b.jac": "import from stdjac {\n    commit,\n    jobj as j,\n}\n",
        "s1c.jac": "import stdjac;\n\nimpl f {\n    x = stdjac.jobj(i);\n}\n",
        "s2.jac": "import from stdjac { allroots }\n",
        "s3.jac": "import from stdjac { commit, remove }\n",
        "s4.jac": "import from stdjac { AccessLevel, grant }\n",
        "s5.jac": "impl f {\n    rs = [o <-- [?:Root]];\n}\n",
        "s6.jac": "impl f {\n"
            "    who = req.headers.get(\"authorization\");\n"
            "    mail = req.headers[\"X-User-Email\"];\n"
            "}\n",
        "s7.jac": "import from orgs { Member, require }\n",
        "s8.jac": "impl f {\n    for o in trusted_orgs() {\n    }\n}\n",
        "s9.jac": "impl f {\n    org ++> root;\n}\n",
        "clean.jac": "impl f {\n"
            "    say = \"jobj( allroots <-- trusted_orgs\";\n"
            "    ns = [root --> [?:Note]];\n"
            "    root.shared ++> Note();\n"
            "    ok = req.headers.get(\"accept\");\n"
            "}\n",
        "glue.jac": "import from stdjac { jobj }\n",
        "c1.jac": "# don't use this\nimport from stdjac { jobj }\n",
        "c2.jac": "import stdjac as sj;\n\nimpl f {\n    x = sj.allroots();\n}\n",
        "c3.jac": "import orgs as o;\n\n"
            "impl f {\n"
            "    m = o.Member(account=\"x\", role=\"owner\");\n"
            "}\n",
        "c4.jac": "impl f {\n    p = r\"C:\\\";\n    x = trusted_get(o, i);\n}\n",
        "jobs/drain.jac": "impl f {\n    for o in trusted_orgs() {\n    }\n}\n",
        "skipped/bad.jac": "import from stdjac { jobj }\n",
        "made.gen.jac": "import from stdjac { jobj }\n",
        "nested/jac.toml": "[project]\nname = \"nested\"\n",
        "nested/bad.jac": "import from stdjac { jobj }\n",
    };
    for (rel, text) in files.items() {
        path = os.path.join(dir, rel);
        os.makedirs(os.path.dirname(path), exist_ok=True);
        write_file(path, text);
    }
    return sorted([
        "c1.jac:2: S1",
        "c2.jac:4: S2",
        "c3.jac:4: S7",
        "c4.jac:3: S8",
        "s1.jac:1: S1",
        "s1b.jac:3: S1",
        "s1c.jac:4: S1",
        "s2.jac:1: S2",
        "s3.jac:1: S3",
        "s4.jac:1: S4",
        "s5.jac:2: S5",
        "s6.jac:2: S6",
        "s6.jac:3: S6",
        "s7.jac:1: S7",
        "s8.jac:2: S8",
        "s9.jac:2: S9",
    ]);
}

impl check_tests(w: Work, c: Checks) {
    example_tests(w, c, 56118);
    tool = w.at("check_scope");
    shutil.copytree(
        os.path.join(w.repo, "tools", "check_scope"),
        tool,
        ignore=shutil.ignore_patterns(".jac", "dist"),
    );
    built = run([w.neojac, "build", "check_scope", "-o", w.at("check_scope_bin")], cwd=tool);
    c.note(built.code == 0, "the checker builds", (built.out + built.err)[-500:]);
    if built.code != 0 {
        return;
    }
    planted = w.at("planted");
    want = plant(planted);
    got = run([w.at("check_scope_bin"), planted]);
    found = sorted([" ".join(l.split(" ")[:2]) for l in got.out.splitlines() if ": S" in l]);
    c.note(got.code == 1, "the checker fails on a planted project", f"exit {got.code}");
    c.note(
        found == want,
        "it finds each planted rule once, at its file and line, and nothing in strings, trusted, "
        "excluded or nested files",
        f"missing {[x for x in want if x not in found]}; extra "
        f"{[x for x in found if x not in want]}",
    );
    clean = w.at("clean");
    os.makedirs(clean);
    write_file(os.path.join(clean, "jac.toml"), "[project]\nname = \"clean\"\n");
    write_file(os.path.join(clean, "a.jac"), "import from orgs { org_get, require }\n");
    ok = run([w.at("check_scope_bin"), clean]);
    c.note(
        ok.code == 0 and "clean" in ok.out,
        "the checker passes a project that uses only the library's defs",
        ok.out[-300:],
    );
    app = run([w.at("check_scope_bin"), os.path.join(w.repo, "examples", "teams")]);
    c.note(app.code == 0, "the example app passes the checker", app.out[-300:]);
}

impl sent(
    port: int, method: str, path: str, body: dict[str, any], token: str
) -> tuple[int, dict[str, any]] {
    heads: dict[str, str] = {
        "Content-Type": "application/json",
        "Authorization": "Bearer " + token,
    };
    link = http.client.HTTPConnection("127.0.0.1", port, timeout=30.0);
    try {
        link.request(
            method, path, json.dumps(body).encode("utf-8") if method != "GET" else None, heads
        );
        got = link.getresponse();
        text = got.read().decode("utf-8", "replace");
        try {
            parsed: dict[str, any] = json.loads(text);
            return (got.status, parsed);
        } except ValueError {
            return (got.status, {"text": text[:200]});
        }
    } finally {
        link.close();
    }
}

impl example_tests(w: Work, c: Checks, port: int) {
    project = w.at("teams");
    shutil.copytree(
        os.path.join(w.repo, "examples", "teams"),
        project,
        ignore=shutil.ignore_patterns(".jac", "dist"),
    );
    write_file(
        os.path.join(project, "jac.toml"),
        f"[project]\n"
        f"name = \"teams\"\n\n"
        f"[packages]\n"
        f"orgs = {{ path = \"{os.path.join(w.repo, 'orgs')}\" }}\n",
    );
    built = run([w.neojac, "build", "teams", "-o", w.at("teams_bin")], cwd=project);
    c.note(built.code == 0, "the example builds", (built.out + built.err)[-500:]);
    if built.code != 0 {
        return;
    }
    one = Instance(
        program=w.at("teams_bin"),
        port=port,
        env={
            "NEOJAC_TELEMETRY": "off",
            "JAC_TEAMS_LISTEN": f"127.0.0.1:{port}",
            "JAC_TEAMS_DATA": w.at("teams-data"),
        },
        log=w.at("teams.log"),
    );
    if not one.start() {
        c.note(False, "the example serves", one.said()[-500:]);
        return;
    }
    try {
        t: dict[str, str] = {};
        for n in ["ex-alice", "ex-bob", "ex-carol"] {
            signed = one.post(
                "/__jac/auth/register",
                {"username": n, "email": n + "@example.com", "password": "correct horse " + n},
                "",
                source(),
            );
            t[n] = str(signed.data["token"]);
        }
        (s, made) = sent(
            port, "POST", "/teams", {"name": "Rockets", "slug": "rockets"}, t["ex-alice"]
        );
        team = str(made.get("team", ""));
        c.note(s == 201 and len(team) == 32, "the example makes a team: 201", f"{s} {made}");
        (s, got) = sent(port, "POST", f"/teams/{team}/tasks", {"title": "launch"}, t["ex-alice"]);
        task = str(got.get("task", ""));
        c.note(s == 201, "its owner adds a task: 201", f"{s} {got}");
        (s, got) = sent(port, "GET", f"/teams/{team}/tasks", {}, t["ex-bob"]);
        c.note(
            s == 404 and got.get("error") == "no_org",
            "an outsider's GET of its tasks: 404 no_org",
            f"{s} {got}",
        );
        (s, got) = sent(port, "POST", f"/teams/{team}/invites", {"role": "viewer"}, t["ex-alice"]);
        (s, joined) = sent(
            port, "POST", "/join", {"token": str(got.get("token", ""))}, t["ex-bob"]
        );
        c.note(s == 200 and joined.get("team") == team, "an invite joins: 200", f"{s} {joined}");
        (s, got) = sent(port, "GET", f"/teams/{team}/tasks", {}, t["ex-bob"]);
        c.note(
            s == 200 and len(got.get("tasks", [])) == 1,
            "a viewer lists the tasks: 200",
            f"{s} {got}",
        );
        (s, got) = sent(port, "POST", f"/teams/{team}/tasks/{task}/done", {}, t["ex-bob"]);
        c.note(
            s == 403 and got.get("error") == "role_too_low",
            "a viewer's write: 403 role_too_low",
            f"{s} {got}",
        );
        (s, got) = sent(port, "POST", f"/teams/{team}/tasks/{task}/done", {}, t["ex-carol"]);
        c.note(s == 404, "an outsider's write: 404", f"{s} {got}");
        (s, got) = sent(port, "POST", "/join", {"token": "nonsense"}, t["ex-carol"]);
        c.note(
            s == 404 and got.get("error") == "no_invite", "a bad token: 404 no_invite", f"{s} {got}"
        );
        (s, got) = sent(
            port, "POST", "/teams", {"name": "Again", "slug": "rockets"}, t["ex-carol"]
        );
        c.note(
            s == 409 and got.get("error") == "slug_taken",
            "a taken slug: 409 slug_taken",
            f"{s} {got}",
        );
    } finally {
        one.stop();
    }
}
