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

Want it to look alive? Run [`../ords/seed-demo-data.sql`](../ords/seed-demo-data.sql)
after `install.sql` — 6 users, 8 projects, ~450 entries over 90 days.

## Import it into your own APEX 26.1

Requires: APEX 26.1 instance (Autonomous free tier works), SQLcl 26.1.2+, the schema
objects from `../ords/install.sql` already installed in your parsing schema.

```bash
# 1. point the deployment at your workspace
#    edit deployments/default.json -> "name": "YOURWORKSPACE"

# 2. check it compiles (works fully offline)
sql -S /nolog
SQL> apex validate -input /path/to/apexlang/tempo

# 3. import (connected as your workspace parsing schema, or via App Builder -> Import -> APEXlang)
sql <your-connection>
SQL> apex import -input /path/to/apexlang/tempo
```

## Why this is in a CLI talk

Because look at the shape of it: when Oracle built the official "AI generates your
APEX app" workflow, the agent-facing surface is *text files plus SQLcl commands* —
grep-able, diff-able, replayable. The same argument this repo makes for your app's
day-to-day interface.

Want to generate your own? Install Oracle's official skills for your AI agent
(`skills sync` in SQLcl 26.1.2+, or the Claude Code plugin from
[github.com/oracle/skills](https://github.com/oracle/skills)) and point the agent at
your schema.
