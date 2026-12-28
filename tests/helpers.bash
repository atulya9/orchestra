# Shared setup: an isolated config dir and a clean harness environment for every test.
ORCH="$BATS_TEST_DIRNAME/../bin/orchestra"
FIX="$BATS_TEST_DIRNAME/fixtures"

setup_env() {
  unset CLAUDECODE CODEX_THREAD_ID CODEX_SESSION_ID GROK_SESSION_ID CURSOR_AGENT \
    ANTIGRAVITY_CONVERSATION_ID OPENCODE OPENCODE_PID OPENCODE_CLIENT OPENCODE_SESSION_ID \
    COPILOT_CLI COPILOT_SESSION_ID COPILOT_AGENT COPILOT_AGENT_SESSION_ID COPILOT_MODEL \
    PI_SESSION_ID PI_CODING_AGENT PI_PROVIDER PI_MODEL \
    ORCHESTRA_LEAD ORCHESTRA_RUNTIME ORCHESTRA_TIMEOUT ORCHESTRA_HARNESS_DIR
  export ORCHESTRA_CONFIG="$BATS_TEST_TMPDIR/conf/models.conf"
  mkdir -p "$BATS_TEST_TMPDIR/conf/harness" "$BATS_TEST_TMPDIR/work"
  cat >"$ORCHESTRA_CONFIG" <<'EOF'
# test config
cheap    = claude/haiku#max
build    = grok/grok-x#high, claude/sonnet#medium
review   = claude/opus#medium
runtime  = host
EOF
  cd "$BATS_TEST_TMPDIR/work"
}

harness() { cat >"$BATS_TEST_TMPDIR/conf/harness/$1.conf"; }
