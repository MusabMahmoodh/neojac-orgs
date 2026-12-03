impl made(one: Instance, token: str, name: str, slug: str) -> str {
    got = one.ask("create", {"name": name, "slug": slug}, token);
    if "data" not in got {
        raise RuntimeError(f"create {slug}: {json.dumps(got)}");
    }
    return str(got["data"]);
}

impl brought(one: Instance, owner: str, org: str, token: str, role: str) -> str {
    asked = one.ask("ask_invite", {"org_id": org, "role": role, "ttl": 3600}, owner);
    if "data" not in asked {
        raise RuntimeError(f"invite {role}: {json.dumps(asked)}");
    }
    joined = one.ask("join", {"token": str(asked["data"])}, token);
    if "data" not in joined {
        raise RuntimeError(f"join {role}: {json.dumps(joined)}");
    }
    return str(asked["data"]);
}

impl creating(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["cr-alice"]);
    a = t["cr-alice"];
    org = made(one, a, "Acme", "cr-acme");
    c.note(len(org) == 32, "org_create gives the org's id", org);
    c.turned(
        one.ask("create", {"name": "Other", "slug": "cr-acme"}, a),
        "slug_taken",
        "a slug is taken once",
    );
    c.turned(
        one.ask("create", {"name": "Bad", "slug": "Cr_Bad"}, a),
        "bad_slug",
        "a slug of capitals and '_' is refused",
    );
    c.turned(
        one.ask("create", {"name": "Bad", "slug": "x"}, a),
        "bad_slug",
        "a slug of one letter is refused",
    );
    c.turned(
        one.ask("create", {"name": "  ", "slug": "cr-blank"}, a),
        "bad_name",
        "a blank name is refused",
    );
    c.turned(
        one.ask("create", {"name": "x" * 121, "slug": "cr-long"}, a),
        "bad_name",
        "a name of 121 characters is refused",
    );
    c.turned(
        one.ask("nobody_creates", {"name": "Anon", "slug": "cr-anon"}),
        "signed_out",
        "no caller makes no org",
    );
    c.gave(
        one.ask("need", {"org_id": org, "role": "owner"}, a),
        {"id": org, "name": "Acme", "slug": "cr-acme"},
        "require(owner) gives the creator their org",
    );
    c.gave(one.ask("role", {"org_id": org}, a), "owner", "the creator is its owner");
    c.gave(one.ask("mine", {}, a), [org], "my_orgs lists it");
    c.gave(
        one.ask("current", {"role": "member"}, a), org, "active() is the only org of the caller"
    );
    c.gave(one.ask("by_slug", {"slug": "cr-acme"}, a), org, "org_by_slug finds it for a member");
    c.gave(
        one.ask("rename", {"org_id": org, "name": " Acme Ltd "}, a),
        "Acme Ltd",
        "org_rename keeps the name without its spaces",
    );
    c.turned(
        one.ask("need", {"org_id": org, "role": "god"}, a), "bad_role", "an unknown role is refused"
    );
    c.turned(
        one.ask("need", {"org_id": "0" * 32, "role": "viewer"}, a),
        "no_org",
        "an id of no org is no org",
    );
    c.turned(
        one.ask("need", {"org_id": "nonsense", "role": "viewer"}, a),
        "no_org",
        "an id that is no id is no org",
    );
    seeded = one.ask(
        "seed", {"name": "Imported", "slug": "cr-imported", "role": "owner", "ttl": 3600}, ""
    );
    imported = str(seeded.get("data", {}).get("org", ""));
    c.turned(
        one.ask("need", {"org_id": imported, "role": "viewer"}, a),
        "no_org",
        "trusted_create makes an org with no seat",
    );
    c.gave(
        one.ask("join", {"token": str(seeded.get("data", {}).get("token", ""))}, a),
        imported,
        "trusted_invite's link claims it",
    );
    c.gave(one.ask("role", {"org_id": imported}, a), "owner", "with the invite's role");
    c.turned(
        one.ask("seed", {"name": "Again", "slug": "cr-acme", "role": "owner", "ttl": 3600}, ""),
        "slug_taken",
        "trusted_create keeps slugs unique too",
    );
    c.turned(
        one.ask("seed", {"name": "Bad", "slug": "cr-bad-role", "role": "chief", "ttl": 3600}, ""),
        "bad_role",
        "trusted_invite refuses an unknown role",
    );
    c.turned(
        one.ask("seed", {"name": "Bad", "slug": "cr-bad-ttl", "role": "owner", "ttl": 0}, ""),
        "bad_ttl",
        "trusted_invite refuses an invite of no time",
    );
}

impl gate(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["ga-alice", "ga-bob"]);
    (a, b) = (t["ga-alice"], t["ga-bob"]);
    org = made(one, a, "Gate", "ga-gate");
    note = str(one.ask("add_note", {"org_id": org, "text": "plan"}, a)["data"]);
    alice = one.me(a);
    for (fn, args) in [
        ("need", {"org_id": org, "role": "viewer"}),
        ("role", {"org_id": org}),
        ("choose", {"org_id": org}),
        ("list_notes", {"org_id": org}),
        ("get_note", {"org_id": org, "id": note}),
        ("set_note", {"org_id": org, "id": note, "text": "bob"}),
        ("drop_note", {"org_id": org, "id": note}),
        ("add_note", {"org_id": org, "text": "bob"}),
        ("seats", {"org_id": org}),
        ("ask_invite", {"org_id": org, "role": "viewer", "ttl": 60}),
        ("list_invites", {"org_id": org}),
        ("rename", {"org_id": org, "name": "Bob's"}),
        ("delete", {"org_id": org}),
        ("give_role", {"org_id": org, "account": alice, "role": "viewer"}),
        ("kick", {"org_id": org, "account": alice}),
        ("quit", {"org_id": org}),
    ] {
        c.turned(one.ask(fn, args, b), "no_org", f"a caller of no seat: {fn} is no org");
    }
    c.turned(
        one.ask("by_slug", {"slug": "ga-gate"}, b),
        "no_org",
        "a caller of no seat: org_by_slug is no org",
    );
    c.turned(
        one.ask("current", {"role": "viewer"}, b),
        "no_active",
        "a caller of no org has no active org",
    );
    brought(one, a, org, b, "viewer");
    c.gave(
        one.ask("need", {"org_id": org, "role": "viewer"}, b),
        {"id": org, "name": "Gate", "slug": "ga-gate"},
        "a viewer is let in as a viewer",
    );
    c.turned(
        one.ask("need", {"org_id": org, "role": "member"}, b),
        "role_too_low",
        "a viewer is not let in as a member",
    );
    c.gave(one.ask("get_note", {"org_id": org, "id": note}, b), "plan", "a viewer reads a record");
    c.gave(one.ask("list_notes", {"org_id": org}, b), ["plan"], "a viewer lists records");
    c.gave(
        one.ask("list_notes", {"org_id": org}, b),
        ["plan"],
        "a viewer's refused writes changed nothing yet",
    );
    c.note(
        "data" in one.ask("add_note_as", {"org_id": org, "text": "mine", "role": "viewer"}, b),
        "org_add lets a viewer add where the app asks only for a viewer",
    );
    c.turned(
        one.ask("add_note_as", {"org_id": org, "text": "x", "role": "admin"}, b),
        "role_too_low",
        "org_add holds a caller to the role the app asks for",
    );
    for (fn, args) in [
        ("add_note", {"org_id": org, "text": "bob"}),
        ("set_note", {"org_id": org, "id": note, "text": "bob"}),
        ("drop_note", {"org_id": org, "id": note}),
        ("ask_invite", {"org_id": org, "role": "viewer", "ttl": 60}),
        ("rename", {"org_id": org, "name": "Bob's"}),
        ("delete", {"org_id": org}),
        ("give_role", {"org_id": org, "account": alice, "role": "viewer"}),
    ] {
        c.turned(one.ask(fn, args, b), "role_too_low", f"a viewer: {fn} is refused");
    }
    c.gave(
        one.ask("get_note", {"org_id": org, "id": note}, a),
        "plan",
        "what was refused changed nothing",
    );
    gone = made(one, a, "Gone", "ga-gone");
    c.turned(
        one.ask("delete_then_list", {"org_id": gone}, a),
        "no_org",
        "an org held after it was deleted is no org",
    );
}

impl records(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["re-alice"]);
    a = t["re-alice"];
    org = made(one, a, "Records", "re-records");
    n1 = str(one.ask("add_note", {"org_id": org, "text": "one"}, a)["data"]);
    c.gave(one.ask("get_note", {"org_id": org, "id": n1}, a), "one", "org_get reads a record");
    c.gave(
        one.ask("set_note", {"org_id": org, "id": n1, "text": "uno"}, a),
        True,
        "a member changes a record",
    );
    c.gave(one.ask("get_note", {"org_id": org, "id": n1}, a), "uno", "the change is kept");
    kid = str(one.ask("add_child", {"org_id": org, "parent": n1, "text": "kid"}, a)["data"]);
    c.gave(
        one.ask("get_note", {"org_id": org, "id": kid}, a),
        "kid",
        "org_get reads a record below a record",
    );
    c.gave(
        one.ask("list_notes", {"org_id": org}, a),
        ["uno"],
        "org_list gives the org's own records only",
    );
    deep = str(one.ask("chain", {"org_id": org, "depth": 31}, a)["data"]);
    c.gave(
        one.ask("get_note", {"org_id": org, "id": deep}, a),
        "31",
        "a record 32 below the org is read",
    );
    deeper = str(one.ask("chain", {"org_id": org, "depth": 40}, a)["data"]);
    c.turned(
        one.ask("get_note", {"org_id": org, "id": deeper}, a),
        "no_record",
        "a record deeper than 32 is not looked for",
    );
    link = str(one.ask("edge_id", {"org_id": org}, a)["data"]);
    c.turned(
        one.ask("get_note", {"org_id": org, "id": link}, a),
        "no_record",
        "an edge's id is no record",
    );
    c.turned(
        one.ask("get_note", {"org_id": org, "id": org}, a),
        "no_record",
        "the org's own id is no record",
    );
    one.ask("ask_invite", {"org_id": org, "role": "viewer", "ttl": 60}, a);
    inv = str(one.ask("list_invites", {"org_id": org}, a)["data"][0]["id"]);
    c.turned(
        one.ask("get_note", {"org_id": org, "id": inv}, a), "no_record", "an invite is no record"
    );
    c.turned(
        one.ask("set_note", {"org_id": org, "id": inv, "text": "x"}, a),
        "no_record",
        "an invite can't be changed as a record",
    );
    c.turned(
        one.ask("drop_note", {"org_id": org, "id": inv}, a),
        "no_record",
        "an invite can't be removed as a record",
    );
    c.turned(
        one.ask("get_note", {"org_id": org, "id": "nonsense"}, a),
        "no_record",
        "an id that is no id is no record",
    );
    c.turned(
        one.ask("forge_member", {"org_id": org}, a),
        "bad_record",
        "org_add refuses a Member made by the app",
    );
    c.turned(one.ask("add_root", {"org_id": org}, a), "bad_record", "org_add refuses a root");
    c.turned(
        one.ask("add_with_child", {"org_id": org}, a),
        "bad_record",
        "org_add refuses a node that already leads to others",
    );
    mine = str(one.ask("keep_private", {"text": "mine"}, a)["data"]);
    c.turned(
        one.ask("adopt", {"org_id": org, "private_id": mine}, a),
        "bad_record",
        "org_add refuses a node already held elsewhere",
    );
    c.gave(one.ask("role", {"org_id": org}, a), "owner", "a refused forge changed no seat");
    c.gave(
        one.ask("drop_note", {"org_id": org, "id": n1}, a), True, "org_remove takes a record out"
    );
    c.turned(
        one.ask("get_note", {"org_id": org, "id": n1}, a),
        "no_record",
        "a removed record is no record",
    );
    c.turned(
        one.ask("get_note", {"org_id": org, "id": kid}, a),
        "no_record",
        "a record below a removed one is no record",
    );
    doc = one.ask("add_doc", {"org_id": org, "title": "t", "text": "file body"}, a)["data"];
    c.gave(
        one.ask("read_doc", {"org_id": org, "id": doc["id"]}, a),
        "file body",
        "org_file gives a record's file",
    );
    c.turned(
        one.ask("read_doc", {"org_id": org, "id": deep}, a),
        "no_record",
        "org_file of a record with no such file is no record",
    );
}

impl isolation(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["is-alice", "is-bob", "is-carol", "is-dave"]);
    (a, b, k, d) = (t["is-alice"], t["is-bob"], t["is-carol"], t["is-dave"]);
    oa = made(one, a, "Alice Co", "is-alice");
    ob = made(one, b, "Bob Co", "is-bob");
    na = str(one.ask("add_note", {"org_id": oa, "text": "alice plan"}, a)["data"]);
    doc = one.ask("add_doc", {"org_id": oa, "title": "t", "text": "alice file"}, a)["data"];
    pa = str(one.ask("keep_private", {"text": "alice secret"}, a)["data"]);
    one.ask("add_note", {"org_id": ob, "text": "bob plan"}, b);
    for (fn, args) in [
        ("get_note", {"org_id": ob, "id": na}),
        ("set_note", {"org_id": ob, "id": na, "text": "bob"}),
        ("drop_note", {"org_id": ob, "id": na}),
        ("read_doc", {"org_id": ob, "id": doc["id"]}),
        ("get_note", {"org_id": ob, "id": pa}),
        ("set_note", {"org_id": ob, "id": pa, "text": "bob"}),
    ] {
        c.turned(
            one.ask(fn, args, b),
            "no_record",
            f"bob through his own org: {fn} of alice's is no record",
        );
    }
    c.gave(
        one.ask("list_notes", {"org_id": ob}, b), ["bob plan"], "bob's org lists his records only"
    );
    c.gave(one.ask("mine", {}, b), [ob], "bob's orgs are his own");
    c.gave(
        one.ask("get_note", {"org_id": oa, "id": na}, a),
        "alice plan",
        "alice's record is unchanged",
    );
    one.ask("link_private", {"org_id": oa, "private_id": pa}, a);
    brought(one, a, oa, b, "member");
    c.turned(
        one.ask("get_note", {"org_id": oa, "id": pa}, b),
        "no_record",
        "a node on a user's root is no record, even linked from the org",
    );
    brought(one, a, oa, k, "member");
    brought(one, b, ob, k, "member");
    brought(one, b, ob, d, "member");
    ka = str(one.ask("add_note", {"org_id": oa, "text": "carol in alice"}, k)["data"]);
    kb = str(one.ask("add_note", {"org_id": ob, "text": "carol in bob"}, k)["data"]);
    c.gave(
        one.ask("cross_link", {"org_a": oa, "note_a": ka, "org_b": ob, "note_b": kb}, k),
        True,
        "the app links a record of one org from another's",
    );
    c.turned(
        one.ask("get_note", {"org_id": ob, "id": ka}, d),
        "no_record",
        "a record of another org is no record, even linked from this one",
    );
    c.gave(
        one.ask("get_note", {"org_id": ob, "id": kb}, d),
        "carol in bob",
        "this org's own record is read",
    );
    c.gave(one.ask("quit", {"org_id": oa}, b), True, "a member leaves");
    c.gave(
        one.ask("kick", {"org_id": oa, "account": one.me(k)}, a), True, "the owner removes a member"
    );
    c.turned(
        one.ask("get_note", {"org_id": oa, "id": na}, b),
        "no_org",
        "a member who left reads nothing",
    );
    c.gave(
        one.ask("get_note", {"org_id": oa, "id": na}, a),
        "alice plan",
        "removing members never removes the org",
    );
    got = urllib.request.urlopen(
        f"http://127.0.0.1:{one.port}/__jac/files/{doc['file']}", timeout=30.0
    ).read().decode("utf-8");
    c.note(
        got == "alice file",
        "not safe, as the README says: a file's id reads its bytes with no caller",
        got[:60],
    );
}

impl inviting(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["in-alice", "in-bob", "in-carol", "in-dave"]);
    (a, b, k, d) = (t["in-alice"], t["in-bob"], t["in-carol"], t["in-dave"]);
    org = made(one, a, "Invites", "in-invites");
    brought(one, a, org, b, "admin");
    c.turned(
        one.ask("ask_invite", {"org_id": org, "role": "owner", "ttl": 60}, b),
        "role_above_yours",
        "an admin can't invite an owner",
    );
    c.turned(
        one.ask("ask_invite", {"org_id": org, "role": "member", "ttl": 0}, a),
        "bad_ttl",
        "an invite of no time is refused",
    );
    c.turned(
        one.ask("ask_invite", {"org_id": org, "role": "member", "ttl": 2592001}, a),
        "bad_ttl",
        "an invite past 30 days is refused",
    );
    c.turned(
        one.ask("ask_invite", {"org_id": org, "role": "chief", "ttl": 60}, a),
        "bad_role",
        "an invite of an unknown role is refused",
    );
    tok = str(one.ask("ask_invite", {"org_id": org, "role": "member", "ttl": 60}, b)["data"]);
    c.gave(one.ask("join", {"token": tok}, k), org, "accept joins the org");
    c.gave(one.ask("role", {"org_id": org}, k), "member", "with the invite's role");
    c.turned(one.ask("join", {"token": tok}, d), "invite_used", "an invite is used once");
    c.turned(
        one.ask("join", {"token": tok}, k), "already_member", "whoever used it is a member already"
    );
    mistake = tok[:-4] + ("aaaa" if not tok.endswith("aaaa") else "bbbb");
    c.turned(
        one.ask("join", {"token": mistake}, d),
        "no_invite",
        "a token whose secret is wrong is no invite",
    );
    c.turned(
        one.ask("join", {"token": "0" * 32 + "." + tok.split(".")[1]}, d),
        "no_invite",
        "a token of no org is no invite",
    );
    c.turned(
        one.ask("join", {"token": "nonsense"}, d),
        "no_invite",
        "a token that is no token is no invite",
    );
    gone = str(one.ask("ask_invite", {"org_id": org, "role": "member", "ttl": 60}, a)["data"]);
    ids = [
        i["id"]
        for i in one.ask("list_invites", {"org_id": org}, a)["data"]
        if not i["used"] and not i["revoked"]
    ];
    c.gave(
        one.ask("which_invite", {"org_id": org, "token": gone}, a),
        ids[0],
        "invite_id names the invite a token is for",
    );
    c.turned(
        one.ask("which_invite", {"org_id": org, "token": mistake}, a),
        "no_invite",
        "invite_id of a wrong token is no invite",
    );
    c.turned(
        one.ask("which_invite", {"org_id": org, "token": gone}, k),
        "role_too_low",
        "a member asks no invite's id",
    );
    c.gave(
        one.ask("revoke", {"org_id": org, "invite_id": ids[0]}, a),
        True,
        "an admin takes an invite back",
    );
    c.turned(
        one.ask("join", {"token": gone}, d), "invite_revoked", "a revoked invite joins no one"
    );
    c.turned(
        one.ask("revoke", {"org_id": org, "invite_id": "0" * 32}, a),
        "no_invite",
        "revoking no invite is refused",
    );
    brief = str(one.ask("ask_invite", {"org_id": org, "role": "member", "ttl": 1}, a)["data"]);
    time.sleep(2.5);
    c.turned(
        one.ask("join", {"token": brief}, d),
        "invite_expired",
        "an invite past its time joins no one",
    );
    mine = str(one.ask("ask_invite", {"org_id": org, "role": "viewer", "ttl": 60}, a)["data"]);
    c.turned(one.ask("join", {"token": mine}, k), "already_member", "a member can't join again");
    c.gave(one.ask("join", {"token": mine}, d), org, "an invite refused to a member stays usable");
    c.gave(one.ask("role", {"org_id": org}, d), "viewer", "and gives its role");
    c.turned(
        one.ask("join", {"token": tok}, accounts(one, ["in-erin"])["in-erin"]),
        "invite_used",
        "a used invite stays used",
    );
    erin = accounts(one, ["in-frank"])["in-frank"];
    backed = str(one.ask("ask_invite", {"org_id": org, "role": "admin", "ttl": 60}, b)["data"]);
    c.gave(
        one.ask("give_role", {"org_id": org, "account": one.me(b), "role": "member"}, a),
        True,
        "the inviter is made a member",
    );
    c.turned(
        one.ask("join", {"token": backed}, erin),
        "invite_revoked",
        "an invite above its inviter's role now is taken back",
    );
}

impl seats(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["se-alice", "se-bob", "se-carol", "se-dave", "se-erin"]);
    (a, b, k, d) = (t["se-alice"], t["se-bob"], t["se-carol"], t["se-dave"]);
    org = made(one, a, "Seats", "se-seats");
    brought(one, a, org, b, "admin");
    brought(one, a, org, k, "member");
    brought(one, a, org, d, "viewer");
    (ia, ib, ik, id) = (one.me(a), one.me(b), one.me(k), one.me(d));
    c.gave(
        one.ask("seats", {"org_id": org}, d),
        [
            {"account": ia, "role": "owner"},
            {"account": ib, "role": "admin"},
            {"account": ik, "role": "member"},
            {"account": id, "role": "viewer"},
        ],
        "members() lists every seat in the order they joined",
    );
    c.turned(
        one.ask("kick", {"org_id": org, "account": id}, k),
        "role_too_low",
        "a member removes no one, not even a viewer",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": id, "role": "member"}, k),
        "role_too_low",
        "a member changes no role, not even a viewer's",
    );
    c.gave(
        one.ask("give_role", {"org_id": org, "account": ik, "role": "admin"}, b),
        True,
        "an admin makes a member an admin",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": ik, "role": "owner"}, b),
        "role_above_yours",
        "an admin can't make an owner",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": ia, "role": "member"}, b),
        "role_too_low",
        "an admin can't demote an owner",
    );
    c.turned(
        one.ask("kick", {"org_id": org, "account": ia}, b),
        "role_too_low",
        "an admin can't remove an owner",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": ik, "role": "member"}, d),
        "role_too_low",
        "a viewer changes no role",
    );
    c.turned(
        one.ask("kick", {"org_id": org, "account": ik}, d),
        "role_too_low",
        "a viewer removes no one",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": one.me(t["se-erin"]), "role": "member"}, a),
        "no_member",
        "set_role of no member is refused",
    );
    c.turned(
        one.ask("kick", {"org_id": org, "account": one.me(t["se-erin"])}, a),
        "no_member",
        "remove_member of no member is refused",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": ik, "role": "chief"}, a),
        "bad_role",
        "set_role to an unknown role is refused",
    );
    c.turned(
        one.ask("give_role", {"org_id": org, "account": ia, "role": "admin"}, a),
        "last_owner",
        "the last owner can't step down",
    );
    c.turned(
        one.ask("kick", {"org_id": org, "account": ia}, a),
        "last_owner",
        "the last owner can't be removed",
    );
    c.turned(one.ask("quit", {"org_id": org}, a), "last_owner", "the last owner can't leave");
    c.gave(
        one.ask("give_role", {"org_id": org, "account": ib, "role": "owner"}, a),
        True,
        "an owner makes another owner",
    );
    c.gave(
        one.ask("quit", {"org_id": org}, a), True, "an owner leaves once another owner is there"
    );
    c.gave(one.ask("role", {"org_id": org}, b), "owner", "the other owner keeps the org");
    c.gave(
        one.ask("seats", {"org_id": org}, b),
        [
            {"account": ib, "role": "owner"},
            {"account": ik, "role": "admin"},
            {"account": id, "role": "viewer"},
        ],
        "members() leaves out whoever left",
    );
    c.turned(
        one.ask("quit", {"org_id": org}, b),
        "last_owner",
        "an owner left alone can't leave, whoever left before",
    );
    c.turned(one.ask("role", {"org_id": org}, a), "no_org", "whoever left has no seat");
    c.gave(one.ask("kick", {"org_id": org, "account": id}, k), True, "an admin removes a viewer");
    c.turned(one.ask("list_notes", {"org_id": org}, d), "no_org", "a removed viewer reads nothing");
    c.gave(one.ask("quit", {"org_id": org}, k), True, "an admin leaves");
    c.gave(
        one.ask("need", {"org_id": org, "role": "owner"}, b),
        {"id": org, "name": "Seats", "slug": "se-seats"},
        "an org of one owner left stands",
    );
}

impl choosing(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["ch-alice", "ch-bob"]);
    (a, b) = (t["ch-alice"], t["ch-bob"]);
    o1 = made(one, a, "One", "ch-one");
    o2 = made(one, a, "Two", "ch-two");
    c.turned(
        one.ask("current", {"role": "member"}, a),
        "no_active",
        "two orgs and none chosen is no active org",
    );
    c.gave(one.ask("choose", {"org_id": o2}, a), o2, "set_active chooses an org");
    c.gave(one.ask("current", {"role": "owner"}, a), o2, "active() gives the chosen org");
    brought(one, a, o1, b, "member");
    brought(one, a, o2, b, "viewer");
    c.gave(one.ask("choose", {"org_id": o2}, b), o2, "a viewer may choose an org");
    c.turned(
        one.ask("current", {"role": "member"}, b),
        "role_too_low",
        "active() holds the chosen org to the role asked",
    );
    c.gave(
        one.ask("kick", {"org_id": o2, "account": one.me(b)}, a),
        True,
        "the chosen org removes its member",
    );
    c.gave(
        one.ask("current", {"role": "member"}, b), o1, "active() falls back to the one org left"
    );
    c.turned(
        one.ask(
            "choose",
            {"org_id": made(one, accounts(one, ["ch-carol"])["ch-carol"], "Three", "ch-three")},
            b,
        ),
        "no_org",
        "no one chooses an org of no seat",
    );
}

impl restarting(w: Work, c: Checks, one: Instance) {
    t = accounts(one, ["rs-alice", "rs-bob"]);
    (a, b) = (t["rs-alice"], t["rs-bob"]);
    org = made(one, a, "Kept", "rs-kept");
    n = str(one.ask("add_note", {"org_id": org, "text": "kept"}, a)["data"]);
    brought(one, a, org, b, "member");
    tok = str(one.ask("ask_invite", {"org_id": org, "role": "viewer", "ttl": 3600}, a)["data"]);
    gone = made(one, a, "Gone", "rs-gone");
    one.ask("delete", {"org_id": gone}, a);
    alone = made(one, b, "Alone", "rs-alone");
    brought(one, b, alone, a, "member");
    one.ask("quit", {"org_id": alone}, a);
    one.stop();
    if not one.start() {
        c.note(False, "the app starts again", one.said()[-500:]);
        return;
    }
    c.gave(
        one.ask("get_note", {"org_id": org, "id": n}, b),
        "kept",
        "after a restart a member reads the org's record",
    );
    c.gave(one.ask("role", {"org_id": org}, b), "member", "after a restart a seat keeps its role");
    c.gave(
        one.ask("join", {"token": tok}, accounts(one, ["rs-carol"])["rs-carol"]),
        org,
        "after a restart an invite still joins",
    );
    c.turned(
        one.ask("need", {"org_id": gone, "role": "viewer"}, a),
        "no_org",
        "after a restart a deleted org stays gone",
    );
    c.gave(
        one.ask("need", {"org_id": alone, "role": "owner"}, b),
        {"id": alone, "name": "Alone", "slug": "rs-alone"},
        "after a restart an org whose member left stands",
    );
    c.turned(
        one.ask("create", {"name": "Again", "slug": "rs-kept"}, b),
        "slug_taken",
        "after a restart a slug is still taken",
    );
}

impl part(name: str, w: Work, c: Checks, one: Instance) {
    if name == "creating" {
        creating(w, c, one);
    } elif name == "gate" {
        gate(w, c, one);
    } elif name == "records" {
        records(w, c, one);
    } elif name == "isolation" {
        isolation(w, c, one);
    } elif name == "inviting" {
        inviting(w, c, one);
    } elif name == "seats" {
        seats(w, c, one);
    } elif name == "choosing" {
        choosing(w, c, one);
    } elif name == "restarting" {
        restarting(w, c, one);
    } else {
        raise RuntimeError(f"no part {name}");
    }
}
