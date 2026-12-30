#!/bin/bash
# Run as root. Only the final encrypted PUT changes the current version.
set -Eeuo pipefail
umask 077
dir=$(dirname "$0")
# shellcheck source=/dev/null
source "$dir/vpn_backup.env"
export AWS_DEFAULT_REGION AWS_PAGER=""
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export VPN_BACKUP_DIR="$work/dump"
archive="$work/server.tar.gz"

# Neither SQLite diagnostics nor file contents belong in cloud-init or the journal.
migrate() {
  bash "$dir/vpn_migrate.sh" "$1" > /dev/null 2>&1
}

check_dump() {
  local file
  for file in config.db certs.db userprop.db as.conf; do
    if [[ ! -s "$VPN_BACKUP_DIR/$file" ]]; then
      echo "Incomplete VPN backup: missing or empty $file" >&2
      exit 1
    fi
  done
  # SQLite .dump can exit zero after a read error and end the SQL with ROLLBACK.
  # Check optional databases too. Never print a line of the dump.
  for file in "$VPN_BACKUP_DIR"/*.db; do
    if ! tail -n 1 "$file" | grep -Fxq 'COMMIT;'; then
      echo "Incomplete VPN backup: SQLite dump did not commit" >&2
      exit 1
    fi
  done
}

download() {
  # Check the downloaded version itself before trusting any of its SQL as root.
  actual=$(aws s3api get-object --bucket "$bucket" --key "$object" "$@" \
    --query SSEKMSKeyId --output text "$archive")
  if [[ $actual != "$key_arn" ]]; then
    echo "Unexpected VPN backup encryption key" >&2
    exit 1
  fi
  mkdir "$VPN_BACKUP_DIR"
  tar -xzf "$archive" -C "$VPN_BACKUP_DIR" --no-same-owner
  check_dump
}

case "${1:-}" in
  backup)
    trap 'echo "VPN backup failed" >&2' ERR
    # One run at a time: a scheduled run that dumped before a revocation must not
    # upload after the by-hand backup that follows it.
    exec 9>"${VPN_BACKUP_LOCK:-/run/lock/vpn_backup.lock}"
    if ! flock -w 600 9; then
      echo "Another VPN backup is still running" >&2
      exit 1
    fi
    migrate backup
    check_dump
    tar -czf "$archive" -C "$VPN_BACKUP_DIR" .
    aws s3api put-object --bucket "$bucket" --key "$object" --body "$archive" \
      --server-side-encryption aws:kms --ssekms-key-id "$key_arn" >/dev/null
    ;;
  boot)
    trap 'echo "VPN boot recovery failed. Hourly backups disabled." >&2' ERR
    # A failed list or GET must never be mistaken for an empty bucket.
    count=$(aws s3api list-objects-v2 --bucket "$bucket" --prefix "$object" \
      --max-keys 1 --no-paginate --query KeyCount --output text)
    case "$count" in
      0) echo "No VPN backup yet" ;;
      1)
        download
        migrate restore
        ;;
      *) echo "Cannot determine VPN backup presence" >&2; exit 1 ;;
    esac
    systemctl daemon-reload
    systemctl enable --now vpn-backup.timer
    ;;
  verify)
    download
    echo "VPN backup decrypted and required files present"
    ;;
  restore)
    # The operator has stopped the timer and selected a known good S3 version.
    download --version-id "${2:?Specify the object version to restore}"
    migrate restore
    ;;
  *)
    echo "Usage: $0 backup|boot|verify|restore VERSION" >&2
    exit 2
    ;;
esac
