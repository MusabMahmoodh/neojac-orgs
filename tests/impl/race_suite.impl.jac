impl Together.one(k: int) {
    (inst, fn, args, token) = self.calls[k];
    self.gate.wait();
    got = inst.ask(fn, args, token);
    with self.turn {
        self.replies.append(got);
    }
}

impl Together.go {
    self.gate = threading.Barrier(len(self.calls));
    threads = [threading.Thread(target=self.one, args=(k,)) for k in range(len(self.calls))];
    for th in threads {
        th.start();
    }
    for th in threads {
        th.join();
    }
}

impl kinds(replies: list[dict[str, any]]) -> str {
    seen: dict[str, int] = {};
    for r in replies {
        k = "data" if "data" in r else str(r.get("refused", r.get("status", "?")));
        seen[k] = seen.get(k, 0) + 1;
    }
    return json.dumps(seen, sort_keys=True);
}

impl slug_race(c: Checks, both: list[Instance], rounds: int) {
    t = accounts(both[0], [f"sr-u{k}" for k in range(20)]);
    names = sorted(t.keys());
    c.gave(both[0].ask("ready", {}, ""), 1, "orgs_ready makes the one directory");
    time.sleep(1.0);
    first = both[0].ask("org_count", {}, "");
    good = 0;
    wrong: list[int] = [];
    seen: dict[str, int] = {};
    for r in range(rounds) {
        slug = f"sr-slug-{r}";
        crowd = Together(
            calls=[
                (both[k % 2], "create", {"name": "Race", "slug": slug}, t[names[k]])
                for k in range(20)
            ],
        );
        crowd.go();
        won = [x for x in crowd.replies if "data" in x];
        others = [
            x
            for x in crowd.replies
            if "data" not in x
                and x.get("refused", "") != "slug_taken"
                and x.get("status", 0) != 409
        ];
        holders = 0;
        for n in names {
            if both[r % 2].ask("by_slug", {"slug": slug}, t[n]).get("data", "") != "" {
                holders += 1;
            }
        }
        if len(won) == 1 and holders == 1 and len(others) == 0 {
            good += 1;
        } else {
            wrong.append(r);
        }
        for (k, v) in json.loads(kinds(crowd.replies)).items() {
            seen[k] = seen.get(k, 0) + v;
        }
    }
    count = int(both[1].ask("org_count", {}, "").get("data", 0)) - int(first.get("data", 0));
    c.note(
        good == rounds and count == rounds,
        f"20 callers on two instances make one org of a slug, in each of {rounds} rounds",
        f"{good} of {rounds} right (wrong: {wrong}), {count} orgs made; replies "
        f"{json.dumps(seen, sort_keys=True)}",
    );
}

impl accept_race(c: Checks, both: list[Instance], rounds: int) {
    t = accounts(both[0], ["ar-owner"] + [f"ar-u{k}" for k in range(20)]);
    owner = t["ar-owner"];
    names = [f"ar-u{k}" for k in range(20)];
    good = 0;
    seen: dict[str, int] = {};
    for r in range(rounds) {
        org = made(both[0], owner, "Accept", f"ar-org-{r}");
        tok = str(
            both[0].ask("ask_invite", {"org_id": org, "role": "member", "ttl": 600}, owner)["data"]
        );
        crowd = Together(
            calls=[(both[k % 2], "join", {"token": tok}, t[names[k]]) for k in range(20)]
        );
        crowd.go();
        won = [x for x in crowd.replies if "data" in x];
        sat = both[(r + 1) % 2].ask("seats", {"org_id": org}, owner).get("data", []);
        if len(won) == 1 and len(sat) == 2 {
            good += 1;
        }
        for (k, v) in json.loads(kinds(crowd.replies)).items() {
            seen[k] = seen.get(k, 0) + v;
        }
    }
    c.note(
        good == rounds,
        f"20 callers on two instances use one invite once, in each of {rounds} rounds",
        f"{good} of {rounds} right; replies {json.dumps(seen, sort_keys=True)}",
    );
}

impl double_join_race(c: Checks, both: list[Instance], rounds: int) {
    t = accounts(both[0], ["dj-owner", "dj-guest"]);
    (owner, guest) = (t["dj-owner"], t["dj-guest"]);
    gid = both[0].me(guest);
    good = 0;
    seen: dict[str, int] = {};
    for r in range(rounds) {
        org = made(both[0], owner, "Double", f"dj-org-{r}");
        toks = [
            str(
                both[0].ask(
                    "ask_invite", {"org_id": org, "role": "member", "ttl": 600}, owner
                )["data"],
            )
            for _ in range(2)
        ];
        crowd = Together(calls=[(both[k], "join", {"token": toks[k]}, guest) for k in range(2)]);
        crowd.go();
        sat = both[r % 2].ask("seats", {"org_id": org}, owner).get("data", []);
        if len([s for s in sat if s["account"] == gid]) == 1 {
            good += 1;
        }
        for (k, v) in json.loads(kinds(crowd.replies)).items() {
            seen[k] = seen.get(k, 0) + v;
        }
    }
    c.note(
        good == rounds,
        f"one caller with two invites, one on each instance, gets one seat, in each of {rounds} "
        f"rounds",
        f"{good} of {rounds} right; replies {json.dumps(seen, sort_keys=True)}",
    );
}

impl last_owner_race(c: Checks, both: list[Instance], rounds: int) {
    t = accounts(both[0], ["lo-alice", "lo-bob"]);
    (a, b) = (t["lo-alice"], t["lo-bob"]);
    good = 0;
    seen: dict[str, int] = {};
    for r in range(rounds) {
        org = made(both[0], a, "Owners", f"lo-org-{r}");
        brought(both[0], a, org, b, "owner");
        crowd = Together(
            calls=[(both[0], "quit", {"org_id": org}, a), (both[1], "quit", {"org_id": org}, b)]
        );
        crowd.go();
        left = 0;
        for tok in [a, b] {
            if both[r % 2].ask("role", {"org_id": org}, tok).get("data", "") == "owner" {
                left += 1;
            }
        }
        if left == 1 {
            good += 1;
        }
        for (k, v) in json.loads(kinds(crowd.replies)).items() {
            seen[k] = seen.get(k, 0) + v;
        }
    }
    c.note(
        good == rounds,
        f"two owners leaving at once on two instances leave one owner, in each of {rounds} rounds",
        f"{good} of {rounds} right; replies {json.dumps(seen, sort_keys=True)}",
    );
}

impl races(name: str, c: Checks, both: list[Instance], rounds: int) {
    if name == "slug" {
        slug_race(c, both, rounds);
    } elif name == "accept" {
        accept_race(c, both, rounds);
    } elif name == "double_join" {
        double_join_race(c, both, rounds);
    } elif name == "last_owner" {
        last_owner_race(c, both, rounds);
    } else {
        raise RuntimeError(f"no race {name}");
    }
}

impl window(w: Work, program: str, port: int, trials: int) -> str {
    doubled = 0;
    for k in range(trials) {
        both = [
            instance(w, program, port + j, f"window{k}-{j}", w.store(f"window{k}"))
            for j in range(2)
        ];
        try {
            t = accounts(both[0], [f"wi{k}-u{j}" for j in range(20)]);
            names = sorted(t.keys());
            crowd = Together(
                calls=[
                    (both[j % 2], "create", {"name": "Window", "slug": "wi-slug"}, t[names[j]])
                    for j in range(20)
                ],
            );
            crowd.go();
            time.sleep(1.0);
            made_count = int(both[0].ask("org_count", {}, "").get("data", 0));
            if made_count > 1 {
                doubled += 1;
            }
        } finally {
            for one in both {
                one.stop();
            }
        }
    }
    return f"{doubled} of {trials} fresh stores made more than one org of one slug";
}
