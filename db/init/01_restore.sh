#!/usr/bin/env bash
# Loads the AdventureWorks dump into $POSTGRES_DB.
#
# Run by the postgres image's entrypoint (docker-entrypoint-initdb.d) only on the
# first start, i.e. when the data volume is empty. To load it again:
#   docker compose down -v && docker compose up
#
# The dump is kept outside git in db/seed/ (mounted at /seed).
set -eo pipefail

SEED_DIR=/seed
dump=""
for candidate in "$SEED_DIR/adventureworks.sql.gz" "$SEED_DIR/adventureworks.sql"; do
  if [[ -f "$candidate" ]]; then
    dump="$candidate"
    break
  fi
done

if [[ -z "$dump" ]]; then
  echo "01_restore: no dump found in $SEED_DIR (expected adventureworks.sql.gz or adventureworks.sql)" >&2
  exit 1
fi

echo "01_restore: loading $dump into database '$POSTGRES_DB'..."

psql_cmd=(psql -v ON_ERROR_STOP=1 --quiet --username "$POSTGRES_USER" --dbname "$POSTGRES_DB")
if [[ "$dump" == *.gz ]]; then
  gunzip -c "$dump" | "${psql_cmd[@]}"
else
  "${psql_cmd[@]}" -f "$dump"
fi

echo "01_restore: done"
