impl said(data: any) -> str {
    return json.dumps({"data": data});
}

impl turned(r: Refused) -> str {
    return json.dumps({"refused": r.code, "status": r.status});
}

impl org_of(org_id: str) -> Org {
    for o in trusted_orgs() {
        if id_of(o) == org_id {
            return o;
        }
    }
    raise Refused(code="no_org", status=404, detail="no such org");
}

impl me -> str {
    return jid(root);
}

impl nobody_creates(name: str, slug: str) -> str {
    try {
        return said(id_of(org_create(name, slug)));
    } except Refused as r {
        return turned(r);
    }
}

impl create(name: str, slug: str) -> str {
    try {
        return said(id_of(org_create(name, slug)));
    } except Refused as r {
        return turned(r);
    }
}

impl need(org_id: str, role: str) -> str {
    try {
        o = require(org_id, role);
        return said({"id": id_of(o), "name": o.name, "slug": o.slug});
    } except Refused as r {
        return turned(r);
    }
}

impl role(org_id: str) -> str {
    try {
        return said(role_in(org_of(org_id)));
    } except Refused as r {
        return turned(r);
    }
}

impl mine -> str {
    try {
        return said(sorted([id_of(o) for o in my_orgs()]));
    } except Refused as r {
        return turned(r);
    }
}

impl choose(org_id: str) -> str {
    try {
        return said(id_of(set_active(org_id)));
    } except Refused as r {
        return turned(r);
    }
}

impl current(role: str) -> str {
    try {
        return said(id_of(active(role)));
    } except Refused as r {
        return turned(r);
    }
}

impl by_slug(slug: str) -> str {
    try {
        return said(id_of(org_by_slug(slug)));
    } except Refused as r {
        return turned(r);
    }
}

impl rename(org_id: str, name: str) -> str {
    try {
        o = org_of(org_id);
        org_rename(o, name);
        return said(o.name);
    } except Refused as r {
        return turned(r);
    }
}

impl delete(org_id: str) -> str {
    try {
        org_delete(org_of(org_id));
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl add_note(org_id: str, text: str) -> str {
    try {
        return said(org_add(org_of(org_id), Note(text=text)));
    } except Refused as r {
        return turned(r);
    }
}

impl add_child(org_id: str, parent: str, text: str) -> str {
    try {
        p = org_get(org_of(org_id), parent, "member");
        child = Note(text=text);
        p ++> child;
        return said(jid(child));
    } except Refused as r {
        return turned(r);
    }
}

impl cross_link(org_a: str, note_a: str, org_b: str, note_b: str) -> str {
    try {
        a = org_get(org_of(org_a), note_a, "member");
        b = org_get(org_of(org_b), note_b, "member");
        b ++> a;
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl get_note(org_id: str, id: str) -> str {
    try {
        n = org_get(org_of(org_id), id);
        return said(n.text if isinstance(n, Note) else "");
    } except Refused as r {
        return turned(r);
    }
}

impl set_note(org_id: str, id: str, text: str) -> str {
    try {
        n = org_get(org_of(org_id), id, "member");
        if isinstance(n, Note) {
            n.text = text;
        }
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl list_notes(org_id: str) -> str {
    try {
        texts: list[str] = [];
        for n in org_list(org_of(org_id)) {
            if isinstance(n, Note) {
                texts.append(n.text);
            }
        }
        return said(sorted(texts));
    } except Refused as r {
        return turned(r);
    }
}

impl drop_note(org_id: str, id: str) -> str {
    try {
        org_remove(org_of(org_id), id);
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl add_doc(org_id: str, title: str, text: str) -> str {
    try {
        f = File(text.encode("utf-8"), "text/plain");
        d = Doc(title=title, body=f);
        return said({"id": org_add(org_of(org_id), d), "file": f.id});
    } except Refused as r {
        return turned(r);
    }
}

impl read_doc(org_id: str, id: str) -> str {
    try {
        return said(org_file(org_of(org_id), id, "body").decode("utf-8"));
    } except Refused as r {
        return turned(r);
    }
}

impl keep_private(text: str) -> str {
    p = Private(text=text);
    root ++> p;
    return jid(p);
}

impl ask_invite(org_id: str, role: str, ttl: int) -> str {
    try {
        return said(invite(org_of(org_id), role, ttl));
    } except Refused as r {
        return turned(r);
    }
}

impl list_invites(org_id: str) -> str {
    try {
        return said([
            {"id": i.id, "role": i.role, "used": i.used_by != "", "revoked": i.revoked}
            for i in invites(org_of(org_id))
        ]);
    } except Refused as r {
        return turned(r);
    }
}

impl revoke(org_id: str, invite_id: str) -> str {
    try {
        revoke_invite(org_of(org_id), invite_id);
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl join(token: str) -> str {
    try {
        return said(id_of(accept(token)));
    } except Refused as r {
        return turned(r);
    }
}

impl seats(org_id: str) -> str {
    try {
        return said([{"account": s.account, "role": s.role} for s in members(org_of(org_id))]);
    } except Refused as r {
        return turned(r);
    }
}

impl give_role(org_id: str, account: str, role: str) -> str {
    try {
        set_role(org_of(org_id), account, role);
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl kick(org_id: str, account: str) -> str {
    try {
        remove_member(org_of(org_id), account);
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl quit(org_id: str) -> str {
    try {
        leave(org_of(org_id));
        return said(True);
    } except Refused as r {
        return turned(r);
    }
}

impl org_count -> int {
    return len(trusted_orgs());
}

impl delete_then_list(org_id: str) -> str {
    try {
        o = org_of(org_id);
        org_delete(o);
        return said(len(org_list(o)));
    } except Refused as r {
        return turned(r);
    }
}

impl chain(org_id: str, depth: int) -> str {
    try {
        o = org_of(org_id);
        top = Note(text="0");
        org_add(o, top);
        last: Note = top;
        for k in range(depth) {
            n = Note(text=str(k + 1));
            last ++> n;
            last = n;
        }
        return said(jid(last));
    } except Refused as r {
        return turned(r);
    }
}

impl link_private(org_id: str, private_id: str) -> str {
    try {
        o = org_of(org_id);
        for p in [root --> [?:Private]] {
            if jid(p) == private_id {
                o ++> p;
                return said(True);
            }
        }
        return said(False);
    } except Refused as r {
        return turned(r);
    }
}

impl adopt(org_id: str, private_id: str) -> str {
    try {
        o = org_of(org_id);
        for p in [root --> [?:Private]] {
            if jid(p) == private_id {
                return said(org_add(o, p));
            }
        }
        return said("");
    } except Refused as r {
        return turned(r);
    }
}

impl add_root(org_id: str) -> str {
    try {
        return said(org_add(org_of(org_id), root));
    } except Refused as r {
        return turned(r);
    }
}

impl forge_member(org_id: str) -> str {
    try {
        return said(org_add(org_of(org_id), Member(account=jid(root), role="owner")));
    } except Refused as r {
        return turned(r);
    }
}

impl edge_id(org_id: str) -> str {
    try {
        return said(jid([edge org_of(org_id) -->][0]));
    } except Refused as r {
        return turned(r);
    }
}

impl ready -> int {
    return orgs_ready();
}

impl seed(name: str, slug: str, role: str, ttl: int) -> str {
    try {
        o = trusted_create(name, slug);
        return said({"org": id_of(o), "token": trusted_invite(o, role, ttl)});
    } except Refused as r {
        return turned(r);
    }
}

impl which_invite(org_id: str, token: str) -> str {
    try {
        return said(invite_id(org_of(org_id), token));
    } except Refused as r {
        return turned(r);
    }
}

impl add_note_as(org_id: str, text: str, role: str) -> str {
    try {
        return said(org_add(org_of(org_id), Note(text=text), role));
    } except Refused as r {
        return turned(r);
    }
}

impl add_with_child(org_id: str) -> str {
    try {
        top = Note(text="top");
        top ++> Note(text="below");
        return said(org_add(org_of(org_id), top));
    } except Refused as r {
        return turned(r);
    }
}
