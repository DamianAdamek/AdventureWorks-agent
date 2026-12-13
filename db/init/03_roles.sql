-- toolbox_reader: the role MCP Toolbox connects as.
-- It can SELECT from the views in the analytics schema and nothing else: no business
-- tables, no writes. The views read the base tables with their owner's privileges.
--
-- The password comes from the TOOLBOX_READER_PASSWORD environment variable of psql.
-- Locally docker-compose.yml passes it from .env. Elsewhere (e.g. Cloud SQL):
--   TOOLBOX_READER_PASSWORD=... psql -v ON_ERROR_STOP=1 -h <host> -U <admin> -d adventureworks -f db/init/03_roles.sql
-- Run it as the role that owns the analytics views (default privileges below apply to it).
-- Safe to run again, e.g. to rotate the password. Needs psql 15+ (\getenv).

BEGIN;

-- CREATE ROLE has no IF NOT EXISTS.
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'toolbox_reader') THEN
        CREATE ROLE toolbox_reader LOGIN;
    END IF;
END
$$;

-- Session defaults. Not a security boundary (the grants are), but they stop accidents:
-- writes fail by default, a runaway query is cancelled, and names resolve in analytics.
ALTER ROLE toolbox_reader SET default_transaction_read_only = on;
ALTER ROLE toolbox_reader SET statement_timeout = '30s';
ALTER ROLE toolbox_reader SET search_path = analytics;

-- PUBLIC can connect by default; grant it explicitly in case that is revoked.
DO $$
BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO toolbox_reader', current_database());
END
$$;

GRANT USAGE  ON SCHEMA analytics                TO toolbox_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA analytics  TO toolbox_reader;  -- includes views
-- Views added to analytics later by this same role get SELECT automatically.
ALTER DEFAULT PRIVILEGES IN SCHEMA analytics GRANT SELECT ON TABLES TO toolbox_reader;

COMMIT;

-- Password. \getenv leaves the variable unchanged when the environment variable is unset.
\set toolbox_reader_password ''
\getenv toolbox_reader_password TOOLBOX_READER_PASSWORD
SELECT :'toolbox_reader_password' <> '' AS toolbox_reader_has_password \gset
\if :toolbox_reader_has_password
    ALTER ROLE toolbox_reader PASSWORD :'toolbox_reader_password';
\else
    \warn '03_roles: TOOLBOX_READER_PASSWORD is not set, password of toolbox_reader not changed (a new role has none and cannot log in).'
\endif
\unset toolbox_reader_password
