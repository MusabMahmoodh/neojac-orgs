# Tests

The suites are one Jac program. Each suite builds the test app in `app_project/` (or the example,
or the checker), serves it, signs up real accounts and calls it over HTTP, as a client would. Nothing
is mocked.

```sh
cd tests
NEOJAC=/path/to/neojac WORK=/tmp/orgs-work neojac run orgstests -- api race check breaks
```

| Suite | What it runs |
|---|---|
| `api` | Every def of the library and every refusal, through the app's endpoints: creating, the gate, records, isolation, invites, seats, the active org, and a restart |
| `race` | Two instances on one store, 20 callers at once: one slug, one invite, two invites for one caller, two owners leaving. 20 rounds each (`ROUNDS`). It also measures the first moment of a fresh store, which it reports and does not count |
| `check` | The checker on a project with each forbidden call planted once, a clean project and the example; the example built and served |
| `breaks` | For each check in the library, a copy of the library with that check made to let callers through, built and run against the part that should catch it. It prints `safeguards: N of N caught` |

| Variable | Meaning |
|---|---|
| `NEOJAC` | The neojac binary (required) |
| `WORK` | A directory that does not exist yet; everything is built and kept there (required) |
| `PORT` | The first of 20 free ports, 56100 by default |
| `ONLY` | Run one part, race or break (by a part of its name) |
| `ROUNDS` | Rounds per race, 20 by default |
| `PLACE` | Build the apps for that place (for example neojac-postgres's `place/`), and run the races on it; set `DATABASE_URL` for its instances |

Accounts are signed up from different loopback addresses (127.0.x.y), because neojac's accounts plugin
allows 10 sign-ups per address in 15 minutes.
