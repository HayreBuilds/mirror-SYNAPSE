#!/bin/sh
# ── synapse-api WEB service start script ─────────────────────────────────────
# Runs migrations + collectstatic, then starts Daphne. NO Celery here — that
# lives in the dedicated synapse-celery-worker Background Worker on Render so
# the web service stays under Render free-tier's 512 MB memory cap.
set -e

# ── Preflight: the #1 cause of "deploy failed" here is a missing or quoted
# DATABASE_URL. Django would then fall back to localhost:5432 and die with a
# psycopg2 traceback that never mentions the env var. Say it in one line first.
case "${DATABASE_URL}" in
  "")     echo "[start-web] FATAL: DATABASE_URL is not set. Add your Postgres connection string in the host's Environment settings, then redeploy." >&2; exit 1 ;;
  \"*|\'*) echo "[start-web] FATAL: DATABASE_URL starts with a quote character. Dashboards store values verbatim — paste it WITHOUT surrounding quotes, then redeploy." >&2; exit 1 ;;
  postgres*) : ;;
  *)      echo "[start-web] FATAL: DATABASE_URL does not start with postgres:// or postgresql:// (got '$(printf '%.12s' "${DATABASE_URL}")...'). Fix it, then redeploy." >&2; exit 1 ;;
esac

echo "[start-web] running migrations..."
python manage.py migrate --noinput

echo "[start-web] collecting static files..."
python manage.py collectstatic --noinput --clear || true

echo "[start-web] starting daphne on port ${PORT:-8000}..."
exec daphne config.asgi:application \
  --bind 0.0.0.0 \
  --port "${PORT:-8000}" \
  --verbosity 1
