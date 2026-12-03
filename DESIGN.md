# Design

This file says why `orgs` is built as it is, and what was tried and turned down. The README says
how to use it.

## The problem

neojac keeps one root per signed-in account and one shared root. It records an access level with
`grant()`, but nothing checks it: an endpoint that calls `jobj(id)` reads, changes and removes any
node whose id it is given, `allroots()` reaches every account's root, and a backward edge (`<--`)
from a node two accounts share leads to both accounts' roots. A `store` plugin can't check access
either, because the store is never told who is calling.

So every app with organisations has to build its own boundary, and apps that build it differently
leak differently. `orgs` is one boundary that apps share: organisations, seats with roles,
invites, the org a caller is working in, and one gate through which an org's data is read and
written. A checker (`tools/check_scope`) fails a build where app code reaches around the gate.

## Where it lives, and why there

| Option | Turned down because |
|---|---|
| A `store` plugin that refuses rows | `Store` methods are given no caller, so it can't tell whose read it is |
| A project's own abstraction (`plugin("name")`) | It suits an outside directory or policy service; it can't make `jobj` or a traversal check anything |
| A change to neojac | Not ours to make. The seam it would need is at the end of this file |
| **A Jac library plus a checker** | Taken. A library may declare nodes, use `root` and `root.shared` and expose defs. It can't stop an app calling `jobj`, so the checker makes that a failed build instead |

## The graph

```
root.shared --> OrgDirectory --> Org --> Member (account jid, role, left)
                      |               --> Invite (digest, role, expires, used_by, revoked)
                      |               --> the app's records --> their own children
                      --> ActiveOrg (account jid, org id)
```

- **Records hang under their org, never under a user's root.** A user's root is reached only
  through `root`, by its owner.
- **A seat stores the account's id (`jid(root)`) as a string.** No edge joins an org to anyone's
  root, so no traversal from an org reaches a root. This closes, by construction, the backward
  walk from a shared node to its members' private data.
- **Every org keeps its edge from the directory.** Removing members or records never leaves an
  org with no edge into it, so neojac never sweeps an org away. Only `org_delete` removes one.
- **The active org is a node in the directory, keyed by account id,** not a node on the user's
  root, so nothing on a root names an org.
- Members are keyed by account id and not by email, because a server has no public way to read a
  caller's checked address (`address_checked()` gives a bool, `Request` carries no checked caller).
  Invites are therefore links that carry a secret, not addresses.

## The gate

- `require(org_id, role)` is the way in: the caller (from `root`, never from a request's headers)
  holds a seat in that org with at least that role.
- **An `Org` value is not a pass.** Every def that reads or writes an org's data checks the caller
  again (`checked`), so an `Org` the app found some other way, kept from an earlier call, or that was
  deleted meanwhile, opens nothing. The test app reaches orgs through `trusted_orgs()` on purpose, to
  prove every def holds on its own.
- `org_get(org, id, role)` proves that the node is the org's before giving it: from the node, every
  path up its parents must reach this org, and none may reach another org or a node with no parent
  (a root has none). The walk stops after 32 levels, and a record deeper than that is refused: it
  bounds the cost of a request that names a deep node.
- `org_get` never gives the library's own nodes (`Org`, `Member`, `Invite`, `ActiveOrg`,
  `OrgDirectory`): with a `Member` in hand an app could change a role. `org_add` refuses them, a root,
  and a node that already has a parent or leads to others: a record joins an org new, so nothing it
  already leads to is brought in with it.

### Roles and actions

`owner > admin > member > viewer`. One table maps an action to the lowest role that may do it:

| Action | Lowest role | Defs |
|---|---|---|
| read | viewer | `org_get`, `org_list`, `org_file`, `members` |
| write | member | `org_add`, `org_remove`, `org_get(..., "member")` |
| invite | admin | `invite`, `invites`, `revoke_invite` |
| manage | admin | `set_role`, `remove_member`, `org_rename` |
| delete | owner | `org_delete` |

No one gives a role above their own or changes a seat above their own. An org always keeps an
owner: the last one can't step down, be removed or leave.

### Refusals

Every refusal is a `Refused` with a stable `code` and the HTTP `status` an app should answer with.
"No such org" is 404 whether the org is missing or the caller holds no seat in it, and "no such
record" is 404 whether the record is missing or belongs to another org, so ids tell an outsider
nothing. 403 is given only to a caller who holds a seat and so knows the org is there.

## Invites

`invite()` returns `<org id>.<secret>`. Only the secret's SHA-256 is kept. `accept()` finds the
org by the id, compares the digest in constant time, and refuses a revoked, used, expired or
already-seated case before it changes anything. An invite refused to someone who already holds a
seat stays usable. At use, the inviter must still hold a seat at least as high as the invite's role:
an admin demoted or removed after inviting takes back the invites above their new role. The checks
before the write are plain statements with no loop between the last of them and the write, so calls
on one instance can't interleave there.

## Calls at once, and several instances

A served app runs calls at once, and several instances may share one store. neojac keeps a write
only if every node it changes is still at the version that was read, and runs a refused call again
(up to 4 times, then 409). A find that found nothing followed by a create changes no row another
create reads, so two creates both keep (neojac issue 133).

**Taken: every find-then-write also changes one row that all contenders change.** Creating an org
changes the directory's `serial`; joining, changing a role, removing a seat and leaving change the
org's `serial`. Of two such calls on two instances, the second write is refused and the call runs
again on the first one's result. Measured on neojac 0.5.8, 2 instances on one store, 20 callers
at once, 30 rounds of the same slug: without the extra row change 19 of 30 rounds made one org;
with it, 30 of 30.

| Option | Turned down because |
|---|---|
| A `threading.Lock` in the library | On one instance, 30 of 30 rounds were right with or without it, so no test can show it doing anything; across instances it holds nothing back |
| A lock node per slug or per invite | Finding or making the lock node is itself a find-then-create, with the same race |
| A unique field in the store | neojac has none (issue 134) |

**Seats are never removed.** Leaving or being removed sets `left` on the seat. On neojac 0.5.8, a
call that removes a node and is then run again because its write was refused starts with that node
still gone from memory, so the removal is kept even when the rerun decides against it. Measured
with two items and two concurrent "take one if two are left" calls on two instances, 20 rounds:
removing the item broke the rule in 16 rounds; setting a field on it instead, in none. Seats that
left stay as small nodes, one per departure.

**The first moment of a new store.** Before any directory exists there is no row for two
instances to collide on, so two instances that make the first directory at the same moment each
keep their own, and an org made in each may share a slug. Every later create changes every
directory, so this happens at most once. `orgs_ready()` makes the directory: call it once, from one
instance, before a second takes traffic. Measured: seen in round 0 of one 20-round run, and in none
of 10 fresh stores tried for it.

## Code that runs for no one

A scheduled function has no caller, so the gate refuses it. `trusted_orgs`, `trusted_list` and
`trusted_get` check no caller; the checker allows them only in modules the app lists as trusted
in `orgs-scope.txt`.

## Files

`org_file` gives a record's file's bytes after the gate. It never gives the `File` itself, because
neojac serves any file whose id a client holds at `/__jac/files/<id>`, with no check. A library
can't close that route; an app should never send a `File` or its id to a client.

## The seam neojac would need

Everything above is held by convention plus a checker. It would be held by the runtime if either:

- `Store` methods were given the caller, so a store could enforce a policy (and Postgres row-level
  security could), or
- `jobj`, traversal and `allroots` consulted a policy hook that a library could fill.

With either, `orgs` would move its checks underneath, and app code written against `require` and
`org_get` would not change.
