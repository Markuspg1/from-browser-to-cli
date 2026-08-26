# From Browser to CLI

**The complete demo from the UTOUG webinar** *"From Browser to CLI: Building the Next
Interface for Oracle APEX"* — free to take, fork, and turn into your own APEX app's CLI.

This is **Tempo**: a deliberately minimal time-tracking APEX backend whose one ORDS
module serves three clients — the APEX UI, the `tempo` CLI, and any AI agent that can
run a shell command. It's the working version of the blog post
[Your Oracle APEX app deserves a CLI](https://markuspg.com/blog/your-apex-app-deserves-a-cli).

```
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│   Human in   │   │   Human at   │   │  AI agent    │
│   browser    │   │   terminal   │   │              │
└──────┬───────┘   └──────┬───────┘   └──────┬───────┘
       │                  ▼                  ▼
       │             ┌──────────────────────────┐
       │             │    The CLI (Node SEA)    │
       │             └─────────────┬────────────┘
       ▼                           ▼
┌──────────────────────────────────────────────────┐
│              ORDS REST module                    │
│        (the single source of truth API)          │
└─────────────────────┬────────────────────────────┘
                      ▼
              ┌────────────────┐
              │  APEX + DB     │
              └────────────────┘
```

**The golden rule:** there is no second API. The screens, the CLI, and the AI are all
customers of the same ORDS module.

## Try it live, right now

The demo runs on a real (free-tier) Autonomous Database, and the read-only pages
are public — no login:

- **The app**: https://gc91c1b2b46eea1-tempodb2.adb.us-chicago-1.oraclecloudapps.com/ords/r/mpereira/tempo — dashboard, analytics, calendar, all AI-generated
- **Its API**: `curl https://gc91c1b2b46eea1-tempodb2.adb.us-chicago-1.oraclecloudapps.com/ords/tempo/api/v1/projects`

That API is the same one the `tempo` CLI and the AI agents call — and the CLI
defaults to it, so a fresh clone works with zero configuration, writes included
(entries land in the shared demo data, which gets cleaned periodically). To make
it *yours*, stand up your own copy below — about 15 minutes on the free tier —
and point `TEMPO_API_BASE` at it.

## What's in the box

| Path | What it is |
|---|---|
| [`ords/install.sql`](ords/install.sql) | Tables + seed data + the full ORDS REST module. Rerunnable. |
| [`cli/`](cli/) | The `tempo` CLI — TypeScript, commander, ~300 lines, `--json` on every read command, Node SEA single-binary build. |
| [`apexlang/`](apexlang/) | **The APEX app itself, AI-generated as APEXlang** (`.apx` source, APEX 26.1). Point `deployments/default.json` at your workspace and `apex import`. |

## Run it in 15 minutes

### 1. Backend (needs any Oracle DB with ORDS — the [Autonomous free tier](https://www.oracle.com/cloud/free/) works)

1. Create a schema/workspace, run [`ords/install.sql`](ords/install.sql) as the parsing schema.
2. Smoke test:
   ```bash
   curl https://<your-host>/ords/<schema-alias>/api/v1/projects
   ```
3. Optional but worth it: build two APEX pages on `TEMPO_TIMESHEETS` (an interactive
   report + a form). Watch the `CREATED_VIA` column — it proves every door leads to
   the same table.

### 2. CLI

```bash
cd cli
npm install
npm run build
npm link       # puts a global `tempo` command on your PATH — works on macOS, Linux, and Windows
# The CLI defaults to the live demo backend, so it works immediately.
# Once your own backend is up, point it there instead:
# macOS / Linux:
export TEMPO_API_BASE="https://<your-host>/ords/<schema-alias>/api/v1"
# Windows PowerShell:  $env:TEMPO_API_BASE = "https://<your-host>/ords/<schema-alias>/api/v1"
# Windows cmd:         set TEMPO_API_BASE=https://<your-host>/ords/<schema-alias>/api/v1
tempo projects
tempo log 1h UTOUG-LIVE "trying the webinar demo"
tempo report --today
```

Single binary (no Node needed on the target machine — requires an official
Node.js 22+ build from [nodejs.org](https://nodejs.org), since some
package-manager builds such as Homebrew's ship with SEA disabled):

```bash
npm run sea    # -> dist/tempo (dist\tempo.exe on Windows)
```

### 3. The AI part — the fun five minutes

`npm link` above already put `tempo` on your PATH, and the CLI already knows where the API lives (set `TEMPO_API_BASE` only if you stood up your own backend). Open your AI coding agent and ask:

> I just spent an hour trying this demo — log it against the right project.

Watch it run `tempo --help`, pick the project from `tempo projects --json`, and log the
entry with the exact command a human would type. **You never wrote an "AI integration."
You wrote a good CLI.**

## Make it yours

1. Swap the tables and handlers in `install.sql` for *your* app's recurring actions —
   the endpoints your users hit ten times a day.
2. Rename the commands in `cli/src/index.ts` so they map **one-to-one** to your endpoints.
3. Keep the two conventions that make the AI's life easy:
   - every read command accepts `--json`
   - the `--help` text is honest and complete — it's the AI's tool manifest
4. Auth for production: JWT profile on ORDS 22+ plus an OIDC device-code flow in the
   CLI. The demo's no-IdP fallback is for demos only — don't ship it.

## Links

- 📝 Blog post: [Your Oracle APEX app deserves a CLI](https://markuspg.com/blog/your-apex-app-deserves-a-cli)
- 👥 [UTOUG — Utah Oracle Users Group](https://utoug.org)
- 💼 Marco Pereira — Software Architect @ Viscosity North America, Oracle ACE Associate

MIT licensed. Take it, ship it, and tag me with your first APEX CLI.
