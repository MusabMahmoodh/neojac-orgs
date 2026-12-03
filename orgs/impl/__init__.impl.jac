impl Refused.__str__ -> str {
    return self.code + ": " + self.detail;
}

impl refused(code: str) -> Refused {
    (status, detail) = REFUSALS[code];
    return Refused(code=code, status=status, detail=detail);
}

impl rank(role: str) -> int {
    if role not in ROLES {
        raise refused("bad_role");
    }
    return ROLES.index(role);
}

impl caller -> str {
    try {
        return jid(root);
    } except RuntimeError {
        raise refused("signed_out");
    }
}

impl directories -> list[OrgDirectory] {
    return sorted(
        [root.shared --> [?:OrgDirectory]], key=lambda (d: OrgDirectory) -> str { jid(d) }
    );
}

impl directory -> OrgDirectory {
    found = directories();
    if len(found) > 0 {
        return found[0];
    }
    made = OrgDirectory();
    root.shared ++> made;
    return made;
}

impl all_orgs -> list[Org] {
    seen: dict[str, bool] = {};
    out: list[Org] = [];
    for d in directories() {
        for o in [d --> [?:Org]] {
            if jid(o) not in seen {
                seen[jid(o)] = True;
                out.append(o);
            }
        }
    }
    return out;
}

impl org_node(org_id: str) -> Org | None {
    found = jobj(org_id);
    if not isinstance(found, Org) {
        return None;
    }
    o: Org = found;
    return o;
}

impl seat_of(org: Org, account: str) -> Member | None {
    for m in [org --> [?:Member]] {
        if m.account == account and not m.left {
            return m;
        }
    }
    return None;
}

impl owners(org: Org) -> int {
    return len([m for m in [org --> [?:Member]] if m.role == "owner" and not m.left]);
}

impl internal(n: any) -> bool {
    return isinstance(n, Org)
        or isinstance(n, Member)
        or isinstance(n, Invite)
        or isinstance(n, ActiveOrg)
        or isinstance(n, OrgDirectory);
}

impl under(org: Org, n: Node) -> bool {
    frontier: list[Node] = [n];
    seen: dict[str, bool] = {jid(n): True};
    reached = False;
    for _ in range(DEPTH_MOST) {
        later: list[Node] = [];
        for x in frontier {
            parents = [x <--];
            if len(parents) == 0 {
                return False;
            }
            for p in parents {
                if isinstance(p, Org) {
                    if jid(p) != jid(org) {
                        return False;
                    }
                    reached = True;
                } elif jid(p) not in seen {
                    seen[jid(p)] = True;
                    later.append(p);
                }
            }
        }
        if len(later) == 0 {
            return reached;
        }
        frontier = later;
    }
    return False;
}

impl checked(org: Org, least: str) -> Member {
    account = caller();
    need = rank(least);
    seat = seat_of(org, account);
    if seat is None {
        raise refused("no_org");
    }
    if rank(seat.role) < need {
        raise refused("role_too_low");
    }
    return seat;
}

impl digest_of(secret: str) -> str {
    return hashlib.sha256(secret.encode("utf-8")).hexdigest();
}

impl orgs_ready -> int {
    directory();
    return len(directories());
}

impl org_create(name: str, slug: str) -> Org {
    account = caller();
    org = made_org(name, slug);
    org ++> Member(account=account, role="owner", joined=org.created);
    return org;
}

impl made_org(name: str, slug: str) -> Org {
    shown = name.strip();
    if len(shown) == 0 or len(shown) > NAME_MOST {
        raise refused("bad_name");
    }
    if re.fullmatch(SLUG, slug) is None {
        raise refused("bad_slug");
    }
    for o in all_orgs() {
        if o.slug == slug {
            raise refused("slug_taken");
        }
    }
    home = directory();
    org = Org(name=shown, slug=slug, created=time.time());
    home ++> org;
    for d in directories() {
        d.serial += 1;
    }
    return org;
}

impl require(org_id: str, role: str = "member") -> Org {
    account = caller();
    need = rank(role);
    org = org_node(org_id);
    if org is None {
        raise refused("no_org");
    }
    seat = seat_of(org, account);
    if seat is None {
        raise refused("no_org");
    }
    if rank(seat.role) < need {
        raise refused("role_too_low");
    }
    return org;
}

impl role_in(org: Org) -> str {
    return checked(org, "viewer").role;
}

impl my_orgs -> list[Org] {
    account = caller();
    return [o for o in all_orgs() if seat_of(o, account) is not None];
}

impl set_active(org_id: str) -> Org {
    org = require(org_id, "viewer");
    account = caller();
    chosen = [a for d in directories() for a in [d --> [?:ActiveOrg]] if a.account == account];
    if len(chosen) == 0 {
        directory() ++> ActiveOrg(account=account, org=jid(org));
    }
    for a in chosen {
        a.org = jid(org);
    }
    return org;
}

impl active(role: str = "member") -> Org {
    account = caller();
    rank(role);
    for d in directories() {
        for a in [d --> [?:ActiveOrg]] {
            if a.account == account {
                o = org_node(a.org);
                if o is not None and seat_of(o, account) is not None {
                    return require(a.org, role);
                }
            }
        }
    }
    mine = my_orgs();
    if len(mine) == 1 {
        return require(jid(mine[0]), role);
    }
    raise refused("no_active");
}

impl id_of(org: Org) -> str {
    return jid(org);
}

impl org_by_slug(slug: str, role: str = "viewer") -> Org {
    caller();
    rank(role);
    for o in all_orgs() {
        if o.slug == slug {
            return require(jid(o), role);
        }
    }
    raise refused("no_org");
}

impl org_rename(org: Org, name: str) {
    checked(org, ACTIONS["manage"]);
    shown = name.strip();
    if len(shown) == 0 or len(shown) > NAME_MOST {
        raise refused("bad_name");
    }
    org.name = shown;
}

impl org_delete(org: Org) {
    checked(org, ACTIONS["delete"]);
    for d in directories() {
        for a in [d --> [?:ActiveOrg]] {
            if a.org == jid(org) {
                remove(a);
            }
        }
    }
    remove(org);
}

impl org_add(org: Org, rec: Node, role: str = "member") -> str {
    checked(org, role);
    if internal(rec) or isinstance(rec, Root) or len([rec <--]) > 0 or len([rec -->]) > 0 {
        raise refused("bad_record");
    }
    org ++> rec;
    return jid(rec);
}

impl records(org: Org) -> list[Node] {
    return [x for x in [org -->] if not internal(x)];
}

impl proven(org: Org, id: str) -> Node | None {
    found = jobj(id);
    if not isinstance(found, Node) or internal(found) {
        return None;
    }
    rec: Node = found;
    return rec if under(org, rec) else None;
}

impl org_get(org: Org, id: str, role: str = "viewer") -> Node {
    checked(org, role);
    rec = proven(org, id);
    if rec is None {
        raise refused("no_record");
    }
    return rec;
}

impl org_list(org: Org) -> list[Node] {
    checked(org, ACTIONS["read"]);
    return records(org);
}

impl org_remove(org: Org, id: str) {
    remove(org_get(org, id, ACTIONS["write"]));
}

impl org_file(org: Org, id: str, field: str, key: str = "") -> bytes {
    rec = org_get(org, id, ACTIONS["read"]);
    held: any = getattr(rec, field, None);
    if key != "" {
        held = held.get(key) if isinstance(held, dict) else None;
    }
    if not isinstance(held, File) {
        raise refused("no_record");
    }
    f: File = held;
    return f.read();
}

impl invite(org: Org, role: str = "member", ttl_s: int = 604800) -> str {
    seat = checked(org, ACTIONS["invite"]);
    if rank(role) > rank(seat.role) {
        raise refused("role_above_yours");
    }
    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {
        raise refused("bad_ttl");
    }
    secret = secrets.token_urlsafe(32);
    org ++> Invite(
        digest=digest_of(secret), role=role, inviter=seat.account, expires=time.time() + ttl_s
    );
    return jid(org) + "." + secret;
}

impl invites(org: Org) -> list[InviteView] {
    checked(org, ACTIONS["invite"]);
    return [
        InviteView(
            id=jid(i),
            role=i.role,
            inviter=i.inviter,
            expires=i.expires,
            used_by=i.used_by,
            revoked=i.revoked,
        )
        for i in [org --> [?:Invite]]
    ];
}

impl invite_id(org: Org, token: str) -> str {
    checked(org, ACTIONS["invite"]);
    wanted = digest_of(token.partition(".")[2]);
    for i in [org --> [?:Invite]] {
        if hmac.compare_digest(i.digest, wanted) {
            return jid(i);
        }
    }
    raise refused("no_invite");
}

impl revoke_invite(org: Org, which: str) {
    checked(org, ACTIONS["invite"]);
    for i in [org --> [?:Invite]] {
        if jid(i) == which {
            i.revoked = True;
            return;
        }
    }
    raise refused("no_invite");
}

impl accept(token: str) -> Org {
    account = caller();
    (oid, dot, secret) = token.partition(".");
    if dot == "" or secret == "" {
        raise refused("no_invite");
    }
    org = org_node(oid);
    if org is None {
        raise refused("no_invite");
    }
    wanted = digest_of(secret);
    found: Invite | None = None;
    for i in [org --> [?:Invite]] {
        if hmac.compare_digest(i.digest, wanted) {
            found = i;
        }
    }
    if found is None {
        raise refused("no_invite");
    }
    held: Invite = found;
    if seat_of(org, account) is not None {
        raise refused("already_member");
    }
    if held.inviter != "" {
        backer = seat_of(org, held.inviter);
        if backer is None or rank(backer.role) < rank(held.role) {
            raise refused("invite_revoked");
        }
    }
    if held.revoked {
        raise refused("invite_revoked");
    }
    if held.used_by != "" {
        raise refused("invite_used");
    }
    if held.expires < time.time() {
        raise refused("invite_expired");
    }
    held.used_by = account;
    org.serial += 1;
    org ++> Member(account=account, role=held.role, joined=time.time());
    return org;
}

impl members(org: Org) -> list[Seat] {
    checked(org, ACTIONS["read"]);
    seats = [
        Seat(account=m.account, role=m.role, joined=m.joined)
        for m in [org --> [?:Member]]
        if not m.left
    ];
    return sorted(seats, key=lambda (s: Seat) -> float { s.joined });
}

impl set_role(org: Org, account: str, role: str) {
    seat = checked(org, ACTIONS["manage"]);
    if rank(role) > rank(seat.role) {
        raise refused("role_above_yours");
    }
    target = seat_of(org, account);
    if target is None {
        raise refused("no_member");
    }
    held: Member = target;
    if rank(held.role) > rank(seat.role) {
        raise refused("role_too_low");
    }
    if held.role == "owner" and role != "owner" and owners(org) <= 1 {
        raise refused("last_owner");
    }
    org.serial += 1;
    held.role = role;
}

impl remove_member(org: Org, account: str) {
    seat = checked(org, ACTIONS["manage"]);
    target = seat_of(org, account);
    if target is None {
        raise refused("no_member");
    }
    held: Member = target;
    if rank(held.role) > rank(seat.role) {
        raise refused("role_too_low");
    }
    if held.role == "owner" and owners(org) <= 1 {
        raise refused("last_owner");
    }
    org.serial += 1;
    held.left = True;
}

impl leave(org: Org) {
    seat = checked(org, ACTIONS["read"]);
    if seat.role == "owner" and owners(org) <= 1 {
        raise refused("last_owner");
    }
    org.serial += 1;
    seat.left = True;
}

impl trusted_create(name: str, slug: str) -> Org {
    return made_org(name, slug);
}

impl trusted_invite(org: Org, role: str = "owner", ttl_s: int = 604800) -> str {
    rank(role);
    if ttl_s < INVITE_LEAST_SECONDS or ttl_s > INVITE_MOST_SECONDS {
        raise refused("bad_ttl");
    }
    secret = secrets.token_urlsafe(32);
    org ++> Invite(digest=digest_of(secret), role=role, inviter="", expires=time.time() + ttl_s);
    return jid(org) + "." + secret;
}

impl trusted_orgs -> list[Org] {
    return all_orgs();
}

impl trusted_list(org: Org) -> list[Node] {
    return records(org);
}

impl trusted_get(org: Org, id: str) -> Node | None {
    return proven(org, id);
}
