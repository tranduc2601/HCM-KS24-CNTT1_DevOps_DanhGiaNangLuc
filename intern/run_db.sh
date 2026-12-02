#!/bin/sh
set -e
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    export MSYS_NO_PATHCONV=1
    ;;
esac
docker rm -f pg-tim-kiem >/dev/null 2>&1 || true
docker run -d \
  --name pg-tim-kiem \
  --restart unless-stopped \
  --memory=256m \
  -p 5436:5432 \
  -e POSTGRES_DB=timkiem \
  -e POSTGRES_USER=tk \
  -e POSTGRES_PASSWORD=tk2026 \
  -v pgdata-tk:/var/lib/postgresql/data \
  postgres:16-alpine
