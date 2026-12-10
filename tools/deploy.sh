#!/usr/bin/env bash
#
# Deploy the built site to shared hosting over SFTP/FTPS/FTP.
#
#   tools/deploy.sh list     # show what is currently in the remote directory
#   tools/deploy.sh dryrun   # show exactly what would transfer, write nothing
#   tools/deploy.sh push     # upload site/ to the remote directory
#
# Credentials come from .env.local in the repo root, which is gitignored.
# Copy .env.local.example to .env.local and fill it in. See the README.
#
# Safety properties, deliberate:
#   - This script contains no credentials. It reads them at runtime.
#   - The password reaches lftp via LFTP_PASSWORD (--env-password), never as a
#     command-line argument, so it cannot show up in `ps` or shell history.
#   - lftp commands arrive on stdin rather than argv, for the same reason.
#   - `mirror` runs WITHOUT --delete. Files on the server that mkdocs does not
#     generate are left alone. That matters: public_html also holds .well-known
#     (SSL renewal), cgi-bin, and other non-mkdocs files. Adding --delete would
#     remove them and can break HTTPS. Do not add it without checking the
#     remote listing first (`tools/deploy.sh list`).
#   - Always run `dryrun` before `push`.
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENVF="$REPO/.env.local"
SITE="$REPO/site"

[ -f "$ENVF" ] || { echo "FATAL: $ENVF not found. Copy .env.local.example and fill it in."; exit 1; }

# Read one key. Strips inline '# comments', surrounding quotes and whitespace,
# so a commented .env.local (as .env.local.example ships) parses correctly.
getv() {
  sed -n "s/^$1=//p" "$ENVF" | head -1 \
    | sed 's/[[:space:]]*#.*$//' \
    | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' \
    | sed 's/^"\(.*\)"$/\1/; s/^'"'"'\(.*\)'"'"'$/\1/'
}

PROTO=$(getv FTP_PROTOCOL); HOST=$(getv FTP_HOST); PORT=$(getv FTP_PORT)
USER=$(getv FTP_USER);      RDIR=$(getv FTP_REMOTE_DIR)
export LFTP_PASSWORD="$(getv FTP_PASS)"

for v in HOST USER LFTP_PASSWORD RDIR; do
  [ -n "${!v:-}" ] || { echo "FATAL: ${v/LFTP_PASSWORD/FTP_PASS} is empty in .env.local"; exit 1; }
done

case "$PROTO" in
  sftp) URL="sftp://$HOST:${PORT:-22}" ;;
  ftps) URL="ftps://$HOST:${PORT:-21}" ;;
  ftp)  URL="ftp://$HOST:${PORT:-21}"
        echo "WARNING: plain FTP sends your password and files in cleartext." >&2 ;;
  *)    echo "FATAL: FTP_PROTOCOL must be sftp, ftps or ftp (got '${PROTO:-}')"; exit 1 ;;
esac

MODE="${1:-}"
case "$MODE" in
  list)   BODY="cls -l --sort=name $RDIR" ;;
  dryrun) BODY="mirror --reverse --no-perms --parallel=4 --dry-run --verbose $SITE $RDIR" ;;
  push)   BODY="mirror --reverse --no-perms --parallel=4 $SITE $RDIR" ;;
  *)      sed -n '3,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac

if [ "$MODE" != "list" ]; then
  [ -d "$SITE" ] && [ -n "$(ls -A "$SITE" 2>/dev/null)" ] \
    || { echo "FATAL: $SITE is missing or empty. Run 'mkdocs build' first."; exit 1; }
fi

lftp <<LFTP
set sftp:auto-confirm yes
set net:max-retries 2
set net:timeout 20
set cmd:fail-exit yes
open -u "$USER" --env-password "$URL"
$BODY
bye
LFTP
