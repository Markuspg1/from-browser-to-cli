-- Tempo — rich demo data generator (run as ADMIN or TEMPO owner; rerunnable-ish:
-- inserts on top of whatever exists). Creates 5 more users, 5 more projects, and
-- ~500 timesheet entries over the last 90 days with realistic patterns:
-- weekday-weighted, varied durations, ~38% logged via the CLI (created_via='api').

insert into tempo.tempo_users (email, display_name) values ('ana.lopez@example.com', 'Ana Lopez');
insert into tempo.tempo_users (email, display_name) values ('david.chen@example.com', 'David Chen');
insert into tempo.tempo_users (email, display_name) values ('sofia.ramirez@example.com', 'Sofia Ramirez');
insert into tempo.tempo_users (email, display_name) values ('james.wright@example.com', 'James Wright');
insert into tempo.tempo_users (email, display_name) values ('elena.fuentes@example.com', 'Elena Fuentes');

insert into tempo.tempo_projects (code, name) values ('MOBILE-APP', 'Field service mobile app');
insert into tempo.tempo_projects (code, name) values ('DATA-MIG', 'Legacy data migration');
insert into tempo.tempo_projects (code, name) values ('SUPPORT', 'Customer support and maintenance');
insert into tempo.tempo_projects (code, name) values ('AI-PILOT', 'GenAI pilot program');
insert into tempo.tempo_projects (code, name) values ('INFRA', 'Infrastructure and DevOps');
commit;

declare
  type t_num is table of number;
  type t_str is table of varchar2(200);
  l_users t_num;
  l_projects t_num;
  l_descs t_str := t_str(
    'Sprint planning and backlog grooming',
    'Code review and PR feedback',
    'Fixed pagination bug in the orders report',
    'Client sync call and follow-up notes',
    'Wrote unit tests for the API layer',
    'Refactored the billing PL/SQL package',
    'Updated ORDS endpoints and docs',
    'UI polish on the dashboard',
    'Data model changes and migration script',
    'Performance tuning on a slow query',
    'Deployment and release notes',
    'Onboarding session with new teammate',
    'Documentation pass',
    'Prototyped the new feature flow',
    'Bug triage and hotfix',
    'Demo prep and rehearsal');
  l_day date;
  l_n pls_integer;
  l_minutes number;
  l_uid number;
  l_pid number;
  l_desc varchar2(200);
  l_ts timestamp;
  l_via varchar2(30);
begin
  select user_id bulk collect into l_users from tempo.tempo_users;
  select project_id bulk collect into l_projects from tempo.tempo_projects where is_active = 'Y';
  for d in 0 .. 89 loop
    l_day := trunc(sysdate) - d;
    for u in 1 .. l_users.count loop
      if to_char(l_day, 'DY', 'nls_date_language=english') in ('SAT', 'SUN') then
        l_n := case when dbms_random.value < 0.08 then 1 else 0 end;
      else
        l_n := trunc(dbms_random.value(0, 3.2));
      end if;
      for i in 1 .. l_n loop
        l_minutes := case trunc(dbms_random.value(0, 8))
          when 0 then 30 when 1 then 45 when 2 then 60 when 3 then 60
          when 4 then 90 when 5 then 120 when 6 then 180 else 240 end;
        -- 19c: PL/SQL collection elements are not usable directly in SQL, so
        -- resolve everything into scalars before the insert.
        l_uid  := l_users(u);
        l_pid  := l_projects(trunc(dbms_random.value(1, l_projects.count + 0.999)));
        l_desc := l_descs(trunc(dbms_random.value(1, l_descs.count + 0.999)));
        l_ts   := cast(l_day as timestamp) + numtodsinterval(trunc(dbms_random.value(8, 19)), 'HOUR') + numtodsinterval(trunc(dbms_random.value(0, 60)), 'MINUTE');
        l_via  := case when dbms_random.value < 0.38 then 'api' else 'apex' end;
        insert into tempo.tempo_timesheets (user_id, project_id, minutes, description, entry_date, created_at, created_via)
        values (l_uid, l_pid, l_minutes, l_desc, l_day, l_ts, l_via);
      end loop;
    end loop;
  end loop;
  commit;
end;
/

select count(*) as total_entries, min(entry_date) as oldest, max(entry_date) as newest,
       round(100 * avg(case when created_via = 'api' then 1 else 0 end)) as pct_via_cli
  from tempo.tempo_timesheets;
