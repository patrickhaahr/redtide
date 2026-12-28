{
  runCommand,
  redtide,
  curl,
  jq,
}:
runCommand "redtide-service-check"
  {
    nativeBuildInputs = [
      redtide
      curl
      jq
    ];
  }
  ''
    set -euo pipefail
    mkdir -m700 data "media files"
    printf '%s\n' sample | redtide-server user-add data/library.sqlite ava
    redtide-server serve data/library.sqlite "media files" 18987 &
    server=$!
    trap 'kill "$server" 2>/dev/null || true' EXIT
    base=http://127.0.0.1:18987
    curl -fsS --retry 5 --retry-connrefused --retry-delay 1 "$base/" -o index.html
    cmp index.html ${redtide}/share/redtide/web/index.html
    curl -fsS "$base/redtide.js" -o redtide.js
    cmp redtide.js ${redtide}/share/redtide/web/redtide.js
    test "$(curl -sS -o /dev/null -w '%{response_code}' "$base/api/library")" = 401
    curl -fsS -c cookie -H 'Content-Type: application/json' \
      -d '{"username":"ava","password":"sample"}' "$base/api/login"
    curl -fsS -b cookie "$base/api/library" | jq -e '.admin and (.items == [])'
    curl -fsS "$base/api/signup" | jq -e '.allow_signups'
    curl -fsS -c viewer -H 'Content-Type: application/json' \
      -d '{"username":"lou","password":"sample"}' "$base/api/signup"
    curl -fsS -b viewer "$base/api/settings" | jq -e '(.admin | not) and (.users == [])'
    curl -fsS -b cookie -H 'Content-Type: application/json' \
      -d '{"allow_signups":false}' "$base/api/settings/signups"
    curl -fsS "$base/api/signup" | jq -e '.allow_signups | not'
    kill "$server"
    wait "$server" || true
    REDTIDE_ALLOW_SIGNUPS=true redtide-server serve data/library.sqlite "media files" 18987 &
    server=$!
    curl -fsS --retry 5 --retry-connrefused --retry-delay 1 -b cookie "$base/api/settings" \
      | jq -e '.allow_signups and .signups_managed'
    test "$(curl -sS -b cookie -H 'Content-Type: application/json' -d '{"allow_signups":false}' \
      -o /dev/null -w '%{response_code}' "$base/api/settings/signups")" = 403
    touch "$out"
  ''
