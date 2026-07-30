#!/usr/bin/env sh
set -eu
docker compose exec -T postgres psql -U portalciot portalciot < backup.sql
