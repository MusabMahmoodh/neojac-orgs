impl safeguards -> list[Break] {
    return [
        Break(
            name="caller lets no one in as someone",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="raise refused(\"signed_out\");",
                    new="return \"anyone\";",
                ),
            ],
        ),
        Break(
            name="the gate lets a caller of no seat in",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    need = rank(least);\n"
                        "    seat = seat_of(org, account);\n"
                        "    if seat is None {\n"
                        "        raise refused(\"no_org\");\n"
                        "    }",
                    new="    need = rank(least);\n"
                        "    seat = seat_of(org, account);\n"
                        "    if seat is None {\n"
                        "        return Member(account=account, role=\"owner\");\n"
                        "    }",
                ),
            ],
        ),
        Break(
            name="the gate ignores the role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if rank(seat.role) < need {\n"
                        "        raise refused(\"role_too_low\");\n"
                        "    }\n"
                        "    return seat;",
                    new="    return seat;",
                ),
            ],
        ),
        Break(
            name="require lets a caller of no seat in",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    org = org_node(org_id);\n"
                        "    if org is None {\n"
                        "        raise refused(\"no_org\");\n"
                        "    }\n"
                        "    seat = seat_of(org, account);\n"
                        "    if seat is None {\n"
                        "        raise refused(\"no_org\");\n"
                        "    }",
                    new="    org = org_node(org_id);\n"
                        "    if org is None {\n"
                        "        raise refused(\"no_org\");\n"
                        "    }\n"
                        "    seat = seat_of(org, account);\n"
                        "    if seat is None {\n"
                        "        return org;\n"
                        "    }",
                ),
            ],
        ),
        Break(
            name="require ignores the role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if rank(seat.role) < need {\n"
                        "        raise refused(\"role_too_low\");\n"
                        "    }\n"
                        "    return org;\n"
                        "}\n\n"
                        "impl role_in",
                    new="    return org;\n}\n\nimpl role_in",
                ),
            ],
        ),
        Break(
            name="a record of another org counts as this one's",
            where="isolation",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="                    if jid(p) != jid(org) {\n"
                        "                        return False;\n"
                        "                    }\n",
                    new="",
                ),
            ],
        ),
        Break(
            name="a node with no parent counts as the org's",
            where="isolation",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="            if len(parents) == 0 {\n"
                        "                return False;\n"
                        "            }",
                    new="            if len(parents) == 0 {\n"
                        "                continue;\n"
                        "            }",
                ),
            ],
        ),
        Break(
            name="the walk up to the org has no limit",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    for _ in range(DEPTH_MOST) {",
                    new="    for _ in range(DEPTH_MOST * 8) {",
                ),
            ],
        ),
        Break(
            name="org_add takes the library's own nodes",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 or "
                        "len([rec -->]) > 0 {",
                    new="    if isinstance(rec, Root) or len([rec <--]) > 0 or len([rec -->]) > 0 {",
                ),
            ],
        ),
        Break(
            name="org_add takes a root",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 or "
                        "len([rec -->]) > 0 {",
                    new="    if internal(rec) or len([rec <--]) > 0 or len([rec -->]) > 0 {",
                ),
            ],
        ),
        Break(
            name="org_add takes a node held elsewhere",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 or "
                        "len([rec -->]) > 0 {",
                    new="    if internal(rec) or isinstance(rec, Root) or len([rec -->]) > 0 {",
                ),
            ],
        ),
        Break(
            name="org_add takes a node that leads to others",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 or "
                        "len([rec -->]) > 0 {",
                    new="    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 {",
                ),
            ],
        ),
        Break(
            name="org_add asks for a viewer's role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="impl org_add(org: Org, rec: Node, role: str = \"member\") -> str {",
                    new="impl org_add(org: Org, rec: Node, role: str = \"viewer\") -> str {",
                ),
                Edit(
                    path="__init__.jac",
                    old="def org_add(org: Org, rec: Node, role: str = \"member\") -> str;",
                    new="def org_add(org: Org, rec: Node, role: str = \"viewer\") -> str;",
                ),
            ],
        ),
        Break(
            name="org_add ignores the role the app asks for",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="impl org_add(org: Org, rec: Node, role: str = \"member\") -> str {\n"
                        "    checked(org, role);",
                    new="impl org_add(org: Org, rec: Node, role: str = \"member\") -> str {\n"
                        "    checked(org, \"viewer\");",
                ),
            ],
        ),
        Break(
            name="org_remove asks for a viewer's role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    remove(org_get(org, id, ACTIONS[\"write\"]));",
                    new="    remove(org_get(org, id, \"viewer\"));",
                ),
            ],
        ),
        Break(
            name="the table lets a viewer write",
            where="gate",
            edits=[
                Edit(
                    path="__init__.jac", old="\"write\": \"member\",", new="\"write\": \"viewer\","
                ),
            ],
        ),
        Break(
            name="org_get gives the library's own nodes",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    found = jobj(id);\n"
                        "    if not isinstance(found, Node) or internal(found) {\n"
                        "        return None;",
                    new="    found = jobj(id);\n"
                        "    if not isinstance(found, Node) {\n"
                        "        return None;",
                ),
            ],
        ),
        Break(
            name="org_get takes an edge's id as a node's",
            where="records",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    found = jobj(id);\n"
                        "    if not isinstance(found, Node) or internal(found) {\n"
                        "        return None;",
                    new="    found = jobj(id);\n    if internal(found) {\n        return None;",
                ),
            ],
        ),
        Break(
            name="org_get does not prove the record is the org's",
            where="isolation",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    return rec if under(org, rec) else None;",
                    new="    return rec;",
                ),
            ],
        ),
        Break(
            name="accept takes a member again",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if seat_of(org, account) is not None {\n"
                        "        raise refused(\"already_member\");\n"
                        "    }\n"
                        "    if held.inviter",
                    new="    if held.inviter",
                ),
            ],
        ),
        Break(
            name="accept honours an invite whose inviter lost the role",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        if backer is None or rank(backer.role) < rank(held.role) {",
                    new="        if backer is None and False {",
                ),
            ],
        ),
        Break(
            name="org_rename asks for a viewer's role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    checked(org, ACTIONS[\"manage\"]);\n    shown = name.strip();",
                    new="    checked(org, \"viewer\");\n    shown = name.strip();",
                ),
            ],
        ),
        Break(
            name="org_delete asks for a viewer's role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    checked(org, ACTIONS[\"delete\"]);",
                    new="    checked(org, \"viewer\");",
                ),
            ],
        ),
        Break(
            name="org_by_slug skips require",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        if o.slug == slug {\n"
                        "            return require(jid(o), role);\n"
                        "        }",
                    new="        if o.slug == slug {\n            return o;\n        }",
                ),
            ],
        ),
        Break(
            name="org_file reads a file it has not proven is the org's",
            where="isolation",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    rec = org_get(org, id, ACTIONS[\"read\"]);",
                    new="    rec: any = jobj(id);",
                ),
            ],
        ),
        Break(
            name="a slug may be taken twice",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        if o.slug == slug {\n"
                        "            raise refused(\"slug_taken\");\n"
                        "        }",
                    new="        if o.slug == slug and False {\n"
                        "            raise refused(\"slug_taken\");\n"
                        "        }",
                ),
            ],
        ),
        Break(
            name="any slug is taken",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if re.fullmatch(SLUG, slug) is None {",
                    new="    if slug == \"\" {",
                ),
            ],
        ),
        Break(
            name="any name is taken",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    shown = name.strip();\n"
                        "    if len(shown) == 0 or len(shown) > NAME_MOST {\n"
                        "        raise refused(\"bad_name\");\n"
                        "    }\n"
                        "    if re.fullmatch",
                    new="    shown = name.strip();\n    if re.fullmatch",
                ),
            ],
        ),
        Break(
            name="invite gives a role above the inviter's",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    seat = checked(org, ACTIONS[\"invite\"]);\n"
                        "    if rank(role) > rank(seat.role) {\n"
                        "        raise refused(\"role_above_yours\");\n"
                        "    }",
                    new="    seat = checked(org, ACTIONS[\"invite\"]);",
                ),
            ],
        ),
        Break(
            name="invite takes any time",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        raise refused(\"role_above_yours\");\n"
                        "    }\n"
                        "    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {",
                    new="        raise refused(\"role_above_yours\");\n    }\n    if ttl_s < 0 {",
                ),
            ],
        ),
        Break(
            name="invite asks for a viewer's role",
            where="gate",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    seat = checked(org, ACTIONS[\"invite\"]);",
                    new="    seat = checked(org, \"viewer\");",
                ),
            ],
        ),
        Break(
            name="accept takes a wrong secret",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    found: Invite | None = None;\n"
                        "    for i in [org --> [?:Invite]] {\n"
                        "        if hmac.compare_digest(i.digest, wanted) {",
                    new="    found: Invite | None = None;\n"
                        "    for i in [org --> [?:Invite]] {\n"
                        "        if True {",
                ),
            ],
        ),
        Break(
            name="invite_id compares no secret",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    wanted = digest_of(token.partition(\".\")[2]);\n"
                        "    for i in [org --> [?:Invite]] {\n"
                        "        if hmac.compare_digest(i.digest, wanted) {",
                    new="    wanted = digest_of(token.partition(\".\")[2]);\n"
                        "    for i in [org --> [?:Invite]] {\n"
                        "        if True {",
                ),
            ],
        ),
        Break(
            name="invite_id asks for a viewer's role",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    checked(org, ACTIONS[\"invite\"]);\n    wanted = digest_of(",
                    new="    checked(org, \"viewer\");\n    wanted = digest_of(",
                ),
            ],
        ),
        Break(
            name="accept takes a revoked invite",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if held.revoked {\n"
                        "        raise refused(\"invite_revoked\");\n"
                        "    }\n",
                    new="",
                ),
            ],
        ),
        Break(
            name="accept takes a used invite",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if held.used_by != \"\" {\n"
                        "        raise refused(\"invite_used\");\n"
                        "    }\n",
                    new="",
                ),
            ],
        ),
        Break(
            name="accept does not mark the invite used",
            where="inviting",
            edits=[
                Edit(path="impl/__init__.impl.jac", old="    held.used_by = account;\n", new=""),
            ],
        ),
        Break(
            name="accept takes an old invite",
            where="inviting",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if held.expires < time.time() {\n"
                        "        raise refused(\"invite_expired\");\n"
                        "    }\n",
                    new="",
                ),
            ],
        ),
        Break(
            name="set_role gives a role above the setter's",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    seat = checked(org, ACTIONS[\"manage\"]);\n"
                        "    if rank(role) > rank(seat.role) {\n"
                        "        raise refused(\"role_above_yours\");\n"
                        "    }\n",
                    new="    seat = checked(org, ACTIONS[\"manage\"]);\n",
                ),
            ],
        ),
        Break(
            name="set_role changes a seat above the setter's",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if rank(held.role) > rank(seat.role) {\n"
                        "        raise refused(\"role_too_low\");\n"
                        "    }\n"
                        "    if held.role == \"owner\" and role != \"owner\"",
                    new="    if held.role == \"owner\" and role != \"owner\"",
                ),
            ],
        ),
        Break(
            name="set_role demotes the last owner",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if held.role == \"owner\" and role != \"owner\" and owners(org) <= 1 {",
                    new="    if held.role == \"owner\" and role != \"owner\" and owners(org) < 1 {",
                ),
            ],
        ),
        Break(
            name="remove_member takes out a seat above the remover's",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if rank(held.role) > rank(seat.role) {\n"
                        "        raise refused(\"role_too_low\");\n"
                        "    }\n"
                        "    if held.role == \"owner\" and owners(org) <= 1 {",
                    new="    if held.role == \"owner\" and owners(org) <= 1 {",
                ),
            ],
        ),
        Break(
            name="remove_member takes out the last owner",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if held.role == \"owner\" and owners(org) <= 1 {\n"
                        "        raise refused(\"last_owner\");\n"
                        "    }\n"
                        "    org.serial += 1;\n"
                        "    held.left = True;",
                    new="    org.serial += 1;\n    held.left = True;",
                ),
            ],
        ),
        Break(
            name="the last owner leaves",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    if seat.role == \"owner\" and owners(org) <= 1 {",
                    new="    if seat.role == \"owner\" and owners(org) < 1 {",
                ),
            ],
        ),
        Break(
            name="set_role asks for a viewer's role",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    seat = checked(org, ACTIONS[\"manage\"]);\n    if rank(role)",
                    new="    seat = checked(org, \"viewer\");\n    if rank(role)",
                ),
            ],
        ),
        Break(
            name="remove_member asks for a viewer's role",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    seat = checked(org, ACTIONS[\"manage\"]);\n"
                        "    target = seat_of(org, account);",
                    new="    seat = checked(org, \"viewer\");\n    target = seat_of(org, account);",
                ),
            ],
        ),
        Break(
            name="a seat that left still lets its account in",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        if m.account == account and not m.left {",
                    new="        if m.account == account {",
                ),
            ],
        ),
        Break(
            name="a seat that left still counts as an owner",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="if m.role == \"owner\" and not m.left]);",
                    new="if m.role == \"owner\"]);",
                ),
            ],
        ),
        Break(
            name="members lists seats that left",
            where="seats",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="        for m in [org --> [?:Member]]\n        if not m.left\n",
                    new="        for m in [org --> [?:Member]]\n",
                ),
            ],
        ),
        Break(
            name="set_active chooses an org of no seat",
            where="choosing",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    org = require(org_id, \"viewer\");\n"
                        "    account = caller();\n"
                        "    chosen",
                    new="    org: any = org_node(org_id);\n    account = caller();\n    chosen",
                ),
            ],
        ),
        Break(
            name="active ignores the role",
            where="choosing",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="                    return require(a.org, role);",
                    new="                    return require(a.org, \"viewer\");",
                ),
            ],
        ),
        Break(
            name="active keeps an org whose seat is gone",
            where="choosing",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="                if o is not None and seat_of(o, account) is not None {",
                    new="                if o is not None {",
                ),
            ],
        ),
        Break(
            name="trusted_invite takes an unknown role",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    rank(role);\n"
                        "    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {\n"
                        "        raise refused(\"bad_ttl\");\n"
                        "    }\n"
                        "    secret = secrets.token_urlsafe(32);\n"
                        "    org ++> Invite(digest=digest_of(secret), role=role, inviter=\"\"",
                    new="    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {\n"
                        "        raise refused(\"bad_ttl\");\n"
                        "    }\n"
                        "    secret = secrets.token_urlsafe(32);\n"
                        "    org ++> Invite(digest=digest_of(secret), role=role, inviter=\"\"",
                ),
            ],
        ),
        Break(
            name="trusted_invite takes any time",
            where="creating",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    rank(role);\n"
                        "    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {",
                    new="    rank(role);\n    if ttl_s < 0 {",
                ),
            ],
        ),
        Break(
            name="org_create does not move the directory",
            where="race:slug",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    for d in directories() {\n        d.serial += 1;\n    }\n",
                    new="",
                ),
            ],
        ),
        Break(
            name="accept does not move the org",
            where="race:double_join",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    held.used_by = account;\n    org.serial += 1;\n",
                    new="    held.used_by = account;\n",
                ),
            ],
        ),
        Break(
            name="leave does not move the org",
            where="race:last_owner",
            edits=[
                Edit(
                    path="impl/__init__.impl.jac",
                    old="    org.serial += 1;\n    seat.left = True;",
                    new="    seat.left = True;",
                ),
            ],
        ),
    ];
}
