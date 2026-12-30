#!/usr/bin/env bash
# Backs up the database to off-host storage with restic, encrypted. The dump goes straight into restic, so it is never on
# disk in readable form, and a dump that fails makes no snapshot. Snapshots older than BACKUP_KEEP_DAYS (14) are removed.
# RESTIC_REPOSITORY and RESTIC_PASSWORD_FILE must be set, e.g. in the crontab. Needs restic 0.17 or later.
set -euo pipefail

cd "$(dirname "$0")/.."
: "${RESTIC_REPOSITORY:?set RESTIC_REPOSITORY}"
: "${RESTIC_PASSWORD_FILE:?set RESTIC_PASSWORD_FILE}"

# backup <file name in the snapshot> <command that writes the dump>
backup() {
  local file=$1
  shift
  restic backup --retry-lock 30m --tag revival-db --stdin-filename "$file" --stdin-from-command -- "$@"
}

backup revival-mysql.sql docker compose exec -T revival-mysql sh -c \
  'MYSQL_PWD=$(cat /run/secrets/MYSQL_ROOT_PASSWORD) exec mysqldump -uroot --single-transaction --routines --triggers --events --default-character-set=utf8mb4 "$MYSQL_DATABASE"'

restic forget --retry-lock 30m --tag revival-db --keep-within "${BACKUP_KEEP_DAYS:-14}d" --prune
