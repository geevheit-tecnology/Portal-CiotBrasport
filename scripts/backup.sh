#!/usr/bin/env sh
set -eu
docker compose exec postgres pg_dump -U portalciot portalciot > backup.sql
