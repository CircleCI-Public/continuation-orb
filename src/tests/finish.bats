setup() {
    STUB_DIR=$(mktemp -d)
    export STUB_DIR
    cat >"$STUB_DIR/curl" <<'EOF'
#!/bin/bash
echo "$*" > "$STUB_DIR/args"
while [ $# -gt 0 ]; do
  [ "$1" = "--data" ] && printf '%s' "$2" > "$STUB_DIR/body"
  shift
done
printf '%s' "${STUB_STATUS:-200}"
EOF
    chmod +x "$STUB_DIR/curl"
    export PATH="$STUB_DIR:$PATH"
    export CIRCLE_CONTINUATION_KEY=abc CIRCLECI_DOMAIN=circleci.com
}

@test 'finish sends a 2.1 no-op config' {
    run bash src/scripts/finish.sh
    [ "$status" -eq 0 ]
    [ "$(jq -r .configuration "$STUB_DIR/body")" = "{version: 2.1, jobs: {}, workflows: {}}" ]
    [ "$(jq -r '.["continuation-key"]' "$STUB_DIR/body")" = abc ]
    [ "$(jq -c .parameters "$STUB_DIR/body")" = '{}' ]
    run grep -c 'version: 2[^.]' "$STUB_DIR/body"
    [ "$output" = 0 ]
    grep -q -e '--retry 5' "$STUB_DIR/args"
    grep -q -e '--retry-connrefused' "$STUB_DIR/args"
}

@test 'finish fails when the API does not answer 200' {
    STUB_STATUS=500 run bash src/scripts/finish.sh
    [ "$status" -ne 0 ]
}
