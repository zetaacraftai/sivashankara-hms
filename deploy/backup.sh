#!/usr/bin/env bash
# Nightly database backup, keeps 14 days.  Install once with:
#   (crontab -l 2>/dev/null; echo "30 2 * * * $(pwd)/deploy/backup.sh") | crontab -
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p backups
docker compose -f docker-compose.prod.yml exec -T db pg_dump -U postgres -Fc ssh_hms > "backups/ssh_hms-$(date +%F).dump"
find backups -name 'ssh_hms-*.dump' -mtime +14 -delete
