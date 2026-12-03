<p align="center">
  <img src="docs/images/banner.svg" alt="neojac-orgs: organisations for neojac apps, one gate for every org's data, a checker that fails the build around it" width="100%">
</p>

<p align="center">
  <a href="https://github.com/MusabMahmoodh/neojac-orgs/releases/tag/v0.1.1"><img alt="release" src="https://img.shields.io/badge/release-v0.1.1-6d4bd8"></a>
  <img alt="neojac 0.5.8" src="https://img.shields.io/badge/neojac-0.5.8-2bb3a3">
  <img alt="standard and Postgres places" src="https://img.shields.io/badge/places-standard%20%7C%20Postgres-5a6b7d">
  <img alt="safeguards 57 of 57" src="https://img.shields.io/badge/safeguards-57%2F57-6d4bd8">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-5a6b7d"></a>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> &middot;
  <a href="#how-it-works">How it works</a> &middot;
  <a href="#the-checker">The checker</a> &middot;
  <a href="#what-has-been-tested">Tested</a> &middot;
  <a href="#not-safe">Not safe</a> &middot;
  <a href="DESIGN.md">Design</a> &middot;
  <a href="ROADMAP.md">Roadmap</a>
</p>

`orgs` is a library for [neojac](https://github.com/jaseci-labs/neojac) apps that serve more than one
organisation. It keeps the organisations, the seats in them with their roles, the invites, and the org
each account is working in, and it is **the one gate through which an org's data is read and written**.
A checker, `tools/check_scope`, fails the build where the app's code reaches around the gate.

> [!NOTE]
> **Status: new.** Use a release by its tag. It has been tested as [below](#what-has-been-tested), on
> neojac 0.5.8, with the standard plugins and with [neojac-postgres](https://github.com/MusabMahmoodh/neojac-postgres),
> and has not run in production.
>
> This is a community library. It is not part of neojac and is not an official neojac library.

## Why neojac-orgs

neojac records an access level with `grant()` but checks none: an endpoint that calls `jobj(id)` reads,
changes and removes any node whose id it is given, `allroots()` reaches every account's root, and a
backward edge from a node two accounts share leads to both accounts' roots. A `store` plugin can't help,
because it is never told who is calling. So every app with organisations builds its own boundary, and
apps that build it differently leak differently. `orgs` is that boundary, written once and tested.

| | |
|---|---|
| 🚪 **One gate** | `require`, `org_add`, `org_get`, `org_list`, `org_remove`, `org_file`: every read and write of an org's data goes through them |
| 🪪 **The caller from `root`** | An account is its `jid(root)`, never an email or a header. An `Org` value opens nothing by itself: every def checks the caller again |
| 🧱 **No path to anyone's root** | Records hang under their org, seats keep account ids as text, and no edge joins an org to a root |
| 🕵️ **Ids tell outsiders nothing** | Someone else's org or record answers 404 exactly as a missing one does |
| 🎟️ **Invites that can't be replayed** | Links whose secret only its hash keeps; one use, an expiry, revocable, and dead once the inviter loses the role |
| 🔁 **Safe on many instances** | Slugs, invites, seats and the last owner hold with 20 callers at once on two instances, on SQLite and on Postgres |
| 🚨 **A checker in the build** | `jobj`, `allroots`, backward walks, identity from headers: a failed build with `file:line`, outside modules you trust |
| 🧪 **Proven to bite** | 57 deliberate breaks of the gate, each one caught by the tests |

## Quick start

neojac 0.5.8. The repository's root is the library.

**1. Declare it** in the app's `jac.toml`, then `neojac install`:

```toml
[packages]
orgs = { git = "https://github.com/MusabMahmoodh/neojac-orgs", rev = "v0.1.1" }
```

**2. Keep the org's data under the org,** and reach it only through the library:

```jac
import from orgs { Refused, id_of, org_add, org_create, org_get, require }

node Task {
    has title: str,
        done: bool = False;
}

def:prot new_team(name: str, slug: str) -> str {
    return id_of(org_create(name, slug));
}

def:prot add_task(team: str, title: str) -> str {
    return org_add(require(team, "member"), Task(title=title));
}

def:prot finish(team: str, task: str) -> bool {
    t = org_get(require(team, "member"), task, "member");
    if isinstance(t, Task) {
        t.done = True;
    }
    return True;
}
```

Bodies go in `impl/` in a real project, as neojac's clean rules ask. A refusal is a `Refused` with a
stable `code` and the HTTP `status` to answer with; [examples/teams](examples/teams) is a whole app that
turns them into `401`, `403`, `404`, `409` and `410` replies with neojac's `Response`.

**3. Run the checker** in the app's build:

```sh
neojac run check_scope -- /path/to/the/app     # from tools/check_scope
```

**4. Make the directory once,** from one instance, before a second takes traffic: call `orgs_ready()`
(for example from an internal endpoint after the first deploy). See [not safe](#not-safe).

## How it works

<p align="center">
  <img src="docs/images/graph.svg" alt="The graph: root.shared leads to one OrgDirectory, which leads to each Org; an Org leads to its seats, its invites and the app's records; accounts' roots have no edge to or from any org" width="100%">
</p>

<p align="center">
  <img src="docs/images/gate.svg" alt="One request: the caller is jid(root); require checks a seat and a role; org_get proves the node is the org's; each failed step is a Refused with a stable code and status" width="100%">
</p>

A step that finds and then writes (a new slug, a used invite, a seat change) also changes one row that
every competing call changes, so on several instances the second write is refused and its call runs
again on the first one's result. [DESIGN.md](DESIGN.md) has the measurements and what was turned down.

<details>
<summary><b>The library's defs</b>: what each does and what it refuses</summary>

| Def | Does | Refuses with |
|---|---|---|
| `org_create(name, slug)` | Makes an org; the caller is its owner | `signed_out`, `bad_name`, `bad_slug`, `slug_taken` |
| `require(org_id, role="member")` | The gate: the caller holds a seat of at least `role` | `signed_out`, `no_org`, `role_too_low`, `bad_role` |
| `active(role="member")` | The org the caller chose, or their only org, through `require` | as `require`, and `no_active` |
| `set_active(org_id)`, `my_orgs()`, `role_in(org)`, `org_by_slug(slug)`, `id_of(org)` | Choosing and finding orgs | as `require` |
| `org_add(org, rec)` | Puts a new node of the app's under the org | `role_too_low`, `bad_record` |
| `org_get(org, id, role="viewer")` | The node with that id, once proven to be the org's | `no_record` |
| `org_list(org)` | The org's own records | as `require` |
| `org_remove(org, id)` | Takes a record out (member and up) | `no_record` |
| `org_file(org, id, field, key="")` | The bytes of a record's file | `no_record` |
| `invite(org, role, ttl_s)`, `invites(org)`, `invite_id(org, token)`, `revoke_invite(org, id)` | Invite links (admin and up) | `role_above_yours`, `bad_ttl`, `no_invite` |
| `accept(token)` | Joins with the invite's role | `no_invite`, `invite_used`, `invite_expired`, `invite_revoked`, `already_member` |
| `members(org)`, `set_role(org, account, role)`, `remove_member(org, account)`, `leave(org)` | Seats | `no_member`, `role_too_low`, `role_above_yours`, `last_owner` |
| `org_rename(org, name)`, `org_delete(org)` | Admin; owner | as `require` |
| `orgs_ready()` | Makes the directory | |
| `trusted_orgs()`, `trusted_list(org)`, `trusted_get(org, id)`, `trusted_create(name, slug)`, `trusted_invite(org, role, ttl_s)` | For code that runs for no one (a scheduled function, a migration). They check no caller | |

Roles: `owner > admin > member > viewer`. An account is its `jid(root)`, never an email or a header.
An `Org` value opens nothing by itself: every def checks the caller again.

Roles: `owner > admin > member > viewer`. No one gives a role above their own or changes a seat above
their own, and an org always keeps an owner.

</details>

<details>
<summary><b>Refusals</b>: each code and the status to answer with</summary>

| Code | Status | | Code | Status |
|---|---|---|---|---|
| `signed_out` | 401 | | `no_record` | 404 |
| `bad_name`, `bad_slug`, `bad_role`, `bad_ttl`, `bad_record` | 400 | | `no_invite` | 404 |
| `role_too_low`, `role_above_yours` | 403 | | `invite_used`, `invite_expired`, `invite_revoked` | 410 |
| `no_org`, `no_active`, `no_member` | 404 | | `slug_taken`, `already_member`, `last_owner` | 409 |

`no_org` is the answer both for an org that isn't there and for one the caller holds no seat in, and
`no_record` both for a missing record and for another org's, so ids tell an outsider nothing.

`no_org` is the answer both for an org that isn't there and for one the caller holds no seat in, and
`no_record` both for a missing record and for another org's.

</details>

## The checker

`tools/check_scope` reads every `.jac` file of the app that its `jac.toml` doesn't exclude, and prints
`file:line: rule why` for each finding outside the modules the app trusts. It exits 1 when it finds
anything, and 0 with `check_scope: clean, N modules read`.

```text
reports/export.jac:3: S1 jobj reaches any node by its id, past every org
teams/impl/admin.impl.jac:41: S8 trusted_list checks no caller: only a trusted module may use it
check_scope: 2 findings: see the README's checker section
```

A trusted module is named in `orgs-scope.txt` at the app's root, one per line: `trust jobs/drain.jac`
(globs work).

<details>
<summary><b>The rules</b></summary>

| Rule | Finds |
|---|---|
| S1 | `jobj`, imported from `stdjac` or called as `stdjac.jobj` |
| S2 | `allroots` |
| S3 | `remove` from `stdjac` |
| S4 | `grant`, which records a level nothing checks |
| S5 | a backward edge (`<--`, `<-:`, `<++`) |
| S6 | identity read from a request's headers (`authorization`, `cookie`, `x-user...`, `x-email...`, `x-org...`, `x-auth...`, `x-forwarded-user`) |
| S7 | the library's own nodes imported (`Member`, `Invite`, `ActiveOrg`, `OrgDirectory`) |
| S8 | a `trusted_*` def |
| S9 | a link into a root (`++> root`) |

</details>

## What has been tested

All on neojac 0.5.8, Linux x86_64, built native apps, real accounts signed up through the app, real
HTTP calls. See [tests/README.md](tests/README.md).

Run on 2026-12-03 on neojac 0.5.8 (4fed0104efea), with the library's code as released. After 0.1.1 moved
it to the repository's root, `api`, `race` and `check` ran again on the standard plugins (180 of 180) with
three of the breaks (all caught).

| Suite | Standard plugins | Postgres place (neojac-postgres 0.2.1) |
|---|---|---|
| API and isolation, one instance, a restart (`api`) | 160 of 160 | 160 of 160 |
| Races, two instances on one store, 20 at once, 20 rounds each (`race`) | 5 of 5 | 5 of 5 |
| The checker and the example app (`check`) | 15 of 15 | |
| Safeguards (`breaks`) | 57 of 57 caught | |

The races: one slug made once, one invite used once, one caller with two invites getting one seat, two
owners leaving at once leaving one owner. The first moment of a fresh store, measured and not counted:
0 of 10 fresh stores made a slug twice, in each of the last runs on both places; once, in an earlier run,
round 0 did.

A private app of about 40 served modules has been ported onto the library: two orgs, real
accounts, every served route, on one instance and on two Postgres-place instances, each 40 of 40, with a
route that skips the gate turning the probe red, and the checker clean on its tree (and finding each of
two planted calls). Its gated routes answered 13 to 21% faster than the code they replaced, and its
memory was unchanged; that was with one org and no records, and the cost grows with the records in an
org, since finding the org's own profile reads them.

## What has not been tested

- macOS and Windows, a `cpython` space, a browser space calling the library.
- More than two instances at once, and instances on more than one machine.
- An org of many thousands of seats or records: `my_orgs`, `active` and the slug check read every org
  in the directory, and seat lookups read every seat of an org, since neojac has no index (issue 134).

## Not safe

- **The checker is a convention, not a wall.** It reads source text; it doesn't follow names through
  aliases into other modules, and an app can turn it off by not running it. Until neojac checks access
  itself, an app that calls `jobj` in a trusted module can still reach any node.
- **The checker sees calls, not types.** It doesn't stop `org ++> node` or a field written on an `Org`
  value, which skip the role check that `org_add` makes; add records with `org_add`. It skips nested
  projects and directories named `eco`, `dist`, `node_modules` and `.jac`, and prints how many modules
  it read so a short count shows.
- **A member can hide one of their org's records** by giving it a parent with no parent of its own:
  `org_get` then refuses it, for everyone. Records stay in the store until an owner deletes the org.
- **Seats show account ids** (`jid(root)`) to the org's members. An id is no credential, but an app that
  keeps `jobj` in a trusted module can reach a root by it.
- **A file's id reads its bytes.** neojac serves `/__jac/files/<id>` to anyone holding the id, with no
  check, and removing a member doesn't take that away. `org_file` gives bytes, never the `File`: never
  send a `File` or its id to a client.
- **The first moment of a fresh store.** Two instances that make the very first org at the same moment
  may both keep one with the same slug, because no row exists yet for them to collide on. Seen once in
  round 0 of a 20-round run; in none of 10 fresh stores tried for it. `orgs_ready()` from one instance
  first closes it.
- **A refused write and `remove()`.** On neojac 0.5.8, a call whose write another instance's write got
  ahead of runs again, but a node it removed stays removed in memory. The library never removes seats
  (they are marked `left`), so its rules hold; an app's own `org_remove` of a record may be reported as
  `no_record` on the rerun although it was removed.
- **What an endpoint changed before it raised** is written with the next write (neojac's rule). Every
  refusal here comes before the library changes anything, but an app that changes a record and then
  raises keeps the change.

## Safeguards

A safeguard suite (`tests`, `breaks`) makes each check in the library let callers through, one at a
time, rebuilds, and runs the part of the tests that should catch it. On the code above: **57 of 57
caught.** The list is in `tests/impl/breaks.impl.jac`; a break whose edit no longer matches the library
stops the run instead of passing.

## License

MIT. See [LICENSE](LICENSE).
