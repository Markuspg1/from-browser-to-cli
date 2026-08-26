# Bonus: the APEX app itself, as AI-generated APEXlang

The Tempo APEX app from the webinar (interactive report + drawer form) was not built
in Page Designer. An AI agent generated it as **APEXlang** — Oracle APEX 26.1's open
application-definition language — from a written spec plus the schema in
[`../ords/install.sql`](../ords/install.sql), then self-corrected against the
compiler until validation passed.

```
tempo/
├── application.apx            the app definition (Dashboard is the home page)
├── pages/
│   ├── p00001-timesheets.apx  interactive report + Log Time button + close-refresh
│   ├── p00002-timesheet.apx   drawer form (Auto Row DML, LOVs, validations)
│   ├── p00003-dashboard.apx   KPI metric cards + pie/bar/area charts
│   ├── p00004-projects.apx    per-project analytics report
│   ├── p00005-team.apx        per-person analytics report (incl. % via CLI)
│   └── p00006-calendar.apx    entries calendar, click-through to the drawer
├── shared-components/         LOVs, breadcrumbs, navigation, theme
└── deployments/default.json   ← put YOUR workspace name here
```

**The app is self-installing.** Its supporting objects bundle the tables, the seed
data, the duration-parser function, AND a 90-day demo-data generator (6 users, 8
projects, ~450 entries) — so a fresh import gives you a fully working, fully
populated app with zero scripts to run. Every install script is existence-guarded,
so re-installing over an existing schema is harmless.

## Import it into your own APEX 26.1 — 3 steps

Requires: an APEX 26.1 workspace (Oracle's free tier works) and nothing else.

1. Zip this `tempo/` folder (or grab the release zip), then in **App Builder →
   Import** choose the file, set file type **APEXlang**, and import.
2. When asked about **supporting objects, answer Yes** — that installs the tables,
   seed, function, and 90 days of demo data into your parsing schema.
3. Run the app. The dashboard lights up immediately.

Prefer the CLI? With SQLcl 26.1.2+ and a saved connection to your parsing schema:

```bash
# check it compiles (works fully offline, no DB needed)
sql -S /nolog
SQL> apex validate -input /path/to/apexlang/tempo

# import (edit deployments/default.json -> your workspace name first)
sql <your-connection>
SQL> apex import -input /path/to/apexlang/tempo
```

The `../ords/install.sql` + `../ords/seed-demo-data.sql` scripts remain as the
manual/à-la-carte path (they also create the REST module for the `tempo` CLI —
the app's supporting objects deliberately don't touch ORDS, that part is yours
to add when you're ready for the CLI half of the story).

## Why this is in a CLI talk

Because look at the shape of it: when Oracle built the official "AI generates your
APEX app" workflow, the agent-facing surface is *text files plus SQLcl commands* —
grep-able, diff-able, replayable. The same argument this repo makes for your app's
day-to-day interface.

Want to generate your own? Install Oracle's official skills for your AI agent
(`skills sync` in SQLcl 26.1.2+, or the Claude Code plugin from
[github.com/oracle/skills](https://github.com/oracle/skills)) and point the agent at
your schema.
