-- =============================================================================
-- Tempo — demo backend for "From Browser to CLI" (UTOUG)
--
-- Run as the parsing schema of your demo APEX workspace (e.g. TEMPO).
-- Safe to re-run: drops and recreates demo tables, reseeds data, and
-- redefines the ORDS module in place.
--
-- Endpoints (all under /ords/<schema-alias>/api/v1/):
--   GET  me                -> current authenticated user
--   GET  projects          -> active projects
--   GET  timesheets        -> entries, ?day=YYYY-MM-DD filter
--   POST timesheets        -> { duration, project_code, description }
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Tables + seed
-- -----------------------------------------------------------------------------
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('TEMPO_TIMESHEETS','TEMPO_PROJECTS','TEMPO_USERS')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS';
  END LOOP;
END;
/

CREATE TABLE tempo_users (
  user_id       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email         VARCHAR2(320) NOT NULL UNIQUE,
  display_name  VARCHAR2(200) NOT NULL
);

CREATE TABLE tempo_projects (
  project_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code          VARCHAR2(30)  NOT NULL UNIQUE,
  name          VARCHAR2(200) NOT NULL,
  is_active     CHAR(1) DEFAULT 'Y' NOT NULL CHECK (is_active IN ('Y','N'))
);

CREATE TABLE tempo_timesheets (
  entry_id      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id       NUMBER NOT NULL REFERENCES tempo_users,
  project_id    NUMBER NOT NULL REFERENCES tempo_projects,
  minutes       NUMBER NOT NULL CHECK (minutes BETWEEN 1 AND 1440),
  description   VARCHAR2(4000),
  entry_date    DATE   DEFAULT TRUNC(SYSDATE) NOT NULL,
  created_at    TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  created_via   VARCHAR2(30) DEFAULT 'api' NOT NULL   -- 'apex' | 'api' — one column proves the one-API story
);

INSERT INTO tempo_users (email, display_name) VALUES ('demo@markuspg.com', 'Marco Pereira');
INSERT INTO tempo_projects (code, name) VALUES ('UTOUG-LIVE', 'UTOUG Webinar — live demo');
INSERT INTO tempo_projects (code, name) VALUES ('APEX-24',    'Internal APEX modernization');
INSERT INTO tempo_projects (code, name) VALUES ('CLI-DEMO',   'Tempo CLI development');
INSERT INTO tempo_timesheets (user_id, project_id, minutes, description, created_via)
  SELECT u.user_id, p.project_id, 90, 'Built the ORDS module', 'apex'
  FROM tempo_users u, tempo_projects p WHERE p.code = 'CLI-DEMO';
COMMIT;

-- -----------------------------------------------------------------------------
-- Helper: parse '1h', '30m', '1h30m', or plain minutes into minutes
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tempo_parse_duration (p_duration IN VARCHAR2)
  RETURN NUMBER
IS
  l_h NUMBER := TO_NUMBER(REGEXP_SUBSTR(p_duration, '(\d+)\s*h', 1, 1, 'i', 1));
  l_m NUMBER := TO_NUMBER(REGEXP_SUBSTR(p_duration, '(\d+)\s*m', 1, 1, 'i', 1));
BEGIN
  IF l_h IS NULL AND l_m IS NULL THEN
    l_m := TO_NUMBER(TRIM(p_duration));  -- bare number = minutes
  END IF;
  RETURN NVL(l_h, 0) * 60 + NVL(l_m, 0);
EXCEPTION
  WHEN VALUE_ERROR THEN RETURN NULL;
END tempo_parse_duration;
/

-- -----------------------------------------------------------------------------
-- ORDS module
-- -----------------------------------------------------------------------------
-- Demo-auth note: :current_user comes from the authenticated principal in a
-- JWT-profile setup (ORDS 22+). For a self-contained live demo with no IdP,
-- the handlers fall back to the seeded demo user when no principal is present.
-- Slide 17 covers the real flow; don't ship the fallback.
-- Assumes the schema is already REST-enabled (it usually is on Autonomous /
-- APEX workspaces; running ORDS.ENABLE_SCHEMA yourself can raise insufficient
-- privileges there). If yours isn't: APEX SQL Workshop -> RESTful Services ->
-- Register Schema, or have a DBA run ORDS_ADMIN.ENABLE_SCHEMA for your schema.
BEGIN
  ORDS.DEFINE_MODULE(
    p_module_name    => 'api.v1',
    p_base_path      => 'api/v1/',
    p_items_per_page => 25
  );

  -- GET /me ------------------------------------------------------------------
  ORDS.DEFINE_TEMPLATE(p_module_name => 'api.v1', p_pattern => 'me');
  ORDS.DEFINE_HANDLER(
    p_module_name => 'api.v1', p_pattern => 'me', p_method => 'GET',
    p_source_type => ORDS.source_type_collection_feed,
    p_source      => q'[
      SELECT user_id, display_name, email
      FROM   tempo_users
      WHERE  email = COALESCE(:current_user, 'demo@markuspg.com')
    ]');

  -- GET /projects ------------------------------------------------------------
  ORDS.DEFINE_TEMPLATE(p_module_name => 'api.v1', p_pattern => 'projects');
  ORDS.DEFINE_HANDLER(
    p_module_name => 'api.v1', p_pattern => 'projects', p_method => 'GET',
    p_source_type => ORDS.source_type_collection_feed,
    p_source      => q'[
      SELECT code, name
      FROM   tempo_projects
      WHERE  is_active = 'Y'
      ORDER  BY code
    ]');

  -- GET /timesheets?day=YYYY-MM-DD ------------------------------------------
  ORDS.DEFINE_TEMPLATE(p_module_name => 'api.v1', p_pattern => 'timesheets');
  ORDS.DEFINE_HANDLER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'GET',
    p_source_type => ORDS.source_type_collection_feed,
    p_source      => q'[
      SELECT t.entry_id, p.code AS project_code, t.minutes,
             t.description, t.entry_date, t.created_via
      FROM   tempo_timesheets t
      JOIN   tempo_projects  p ON p.project_id = t.project_id
      JOIN   tempo_users     u ON u.user_id    = t.user_id
      WHERE  u.email = COALESCE(:current_user, 'demo@markuspg.com')
      AND    (:day IS NULL OR t.entry_date = TO_DATE(:day, 'YYYY-MM-DD'))
      ORDER  BY t.created_at DESC
    ]');

  -- POST /timesheets ---------------------------------------------------------
  ORDS.DEFINE_HANDLER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'POST',
    p_source_type => ORDS.source_type_plsql,
    p_source      => q'[
      DECLARE
        l_user_id    tempo_users.user_id%TYPE;
        l_project_id tempo_projects.project_id%TYPE;
        l_minutes    NUMBER;
        l_entry_id   tempo_timesheets.entry_id%TYPE;
      BEGIN
        l_minutes := tempo_parse_duration(:duration);
        IF l_minutes IS NULL OR l_minutes < 1 THEN
          :status_code := 400;
          :errmsg := 'Bad duration. Use 1h, 30m, 1h30m, or minutes.';
          RETURN;
        END IF;

        SELECT user_id INTO l_user_id
        FROM   tempo_users
        WHERE  email = COALESCE(:current_user, 'demo@markuspg.com');

        BEGIN
          SELECT project_id INTO l_project_id
          FROM   tempo_projects
          WHERE  code = UPPER(:project_code) AND is_active = 'Y';
        EXCEPTION WHEN NO_DATA_FOUND THEN
          :status_code := 404;
          :errmsg := 'Unknown project code: ' || :project_code;
          RETURN;
        END;

        INSERT INTO tempo_timesheets (user_id, project_id, minutes, description)
        VALUES (l_user_id, l_project_id, l_minutes, :description)
        RETURNING entry_id INTO l_entry_id;

        :status_code := 201;
        :id      := l_entry_id;
        :minutes := l_minutes;
      END;
    ]');

  ORDS.DEFINE_PARAMETER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'POST',
    p_name => 'X-ORDS-STATUS-CODE', p_bind_variable_name => 'status_code',
    p_source_type => 'HEADER', p_param_type => 'INT', p_access_method => 'OUT');
  ORDS.DEFINE_PARAMETER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'POST',
    p_name => 'id', p_bind_variable_name => 'id',
    p_source_type => 'RESPONSE', p_param_type => 'INT', p_access_method => 'OUT');
  ORDS.DEFINE_PARAMETER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'POST',
    p_name => 'minutes', p_bind_variable_name => 'minutes',
    p_source_type => 'RESPONSE', p_param_type => 'INT', p_access_method => 'OUT');
  ORDS.DEFINE_PARAMETER(
    p_module_name => 'api.v1', p_pattern => 'timesheets', p_method => 'POST',
    p_name => 'error', p_bind_variable_name => 'errmsg',
    p_source_type => 'RESPONSE', p_param_type => 'STRING', p_access_method => 'OUT');

  COMMIT;
END;
/

-- Smoke test after install (replace host + alias):
--   curl https://<host>/ords/<alias>/api/v1/projects
--   curl -X POST https://<host>/ords/<alias>/api/v1/timesheets \
--     -H 'Content-Type: application/json' \
--     -d '{"duration":"1h","project_code":"UTOUG-LIVE","description":"smoke test"}'
