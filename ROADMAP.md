# Roadmap

What is left, in the order it matters.

1. **Enforcement in the runtime.** Everything here is held by convention and a checker. When neojac
   gives a `Store` the caller, or lets a library fill a policy that `jobj` and traversal consult, the
   library moves its checks underneath and the defs stay as they are (see the end of DESIGN.md).
2. **Lookups that don't read every org.** `my_orgs`, `active` and the slug check read the whole
   directory, and a seat lookup reads every seat of an org, because neojac has no index (issue 134).
   With one, each becomes a keyed read.
3. **Checked email.** Invites are links because a server can't read a caller's checked address. If
   neojac exposes it, invites by address become possible.
4. **The checker with types.** It reads text. With neojac's type information it could also refuse a
   write to an `Org` value that skips `org_add`.
5. **More than two instances, and other places** (Kubernetes with neojac-kubernetes) in the race suite.
