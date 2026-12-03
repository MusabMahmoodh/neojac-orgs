# Changelog

## 0.1.1 (2026-12-03)

The library is at the repository's root, so `{ git = ..., rev = "v0.1.1" }` installs it: 0.1.0 kept it
in `orgs/`, which a git package can't name. The code is the same.

## 0.1.0 (2026-12-03)

The first version: organisations, seats with four roles, invite links, the active org, one gate for an
org's records and files, the defs for code that runs for no one, and `tools/check_scope`. Tested on
neojac 0.5.8 with the standard plugins and the Postgres place (neojac-postgres 0.2.1), one and two
instances. See the README for what was tested and what is not safe.
