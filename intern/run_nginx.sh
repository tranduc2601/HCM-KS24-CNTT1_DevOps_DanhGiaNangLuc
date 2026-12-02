#!/bin/sh
set -e
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    HOST_DIR="$(pwd -W)"
    export MSYS_NO_PATHCONV=1
    ;;
  *)
    HOST_DIR="$(pwd)"
    ;;
esac
docker rm -f web-static >/dev/null 2>&1 || true
docker run -d \
  --name web-static \
  --restart on-failure:3 \
  -p 8084:80 \
  -v "${HOST_DIR}/intern/site:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
