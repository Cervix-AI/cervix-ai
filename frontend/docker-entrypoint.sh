#!/bin/sh
set -eu

: "${API_UPSTREAM:?Set API_UPSTREAM to the backend origin}"
case "$API_UPSTREAM" in
    http://*|https://*) ;;
    *)
        echo "API_UPSTREAM must start with http:// or https://" >&2
        exit 1
        ;;
esac

API_UPSTREAM="${API_UPSTREAM%/}"
PORT="${PORT:-8080}"

sed \
    -e "s|__PORT__|${PORT}|g" \
    -e "s|__API_UPSTREAM__|${API_UPSTREAM}|g" \
    /etc/nginx/conf.d/default.conf.template \
    > /etc/nginx/conf.d/default.conf

exec nginx -g 'daemon off;'
