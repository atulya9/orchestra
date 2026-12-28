#!/usr/bin/env bats
# Each CLI's streaming JSON -> reply text (agent_text), one line per action (pretty), session id.
load helpers

setup() {
  setup_env
  # shellcheck source=../bin/orchestra
  source "$ORCH"
}

@test "codex: reply text, actions, session id; stdin notice dropped" {
  run agent_text codex "$FIX/codex.jsonl"
  [[ "$output" == *"SUMMARY:"* ]]
  [[ "$output" != *"Reading additional input"* ]]
  run pretty codex /repo/.orchestra/worktrees/fix-add <"$FIX/codex.jsonl"
  [[ "$output" == *"→ shell "* ]]
  [[ "$output" == *"→ edit calc.py"* ]]
  [[ "$output" == *"✓ done"* ]]
  [[ "$output" != *"Reading additional input"* ]]
  [ "$(session_id "$FIX/codex.jsonl")" = "01a19529-277f-7bc0-9186-be6c3bfaafc8" ]
}

@test "codex: turn.failed surfaces as an error the fallback check can see" {
  printf '%s\n' '{"type":"thread.started","thread_id":"t1"}' \
    '{"type":"turn.failed","error":{"message":"You have hit your usage limit"}}' >"$BATS_TEST_TMPDIR/f.jsonl"
  run agent_text codex "$BATS_TEST_TMPDIR/f.jsonl"
  [[ "$output" == *"usage limit"* ]]
  echo "$output" | grep -Eqi "$FALLBACK_RE"
}

@test "grok: text fragments joined, tool calls listed, scalar .data safe for session_id" {
  run agent_text grok "$FIX/grok.jsonl"
  [[ "$output" == *"All good."* ]]
  run pretty grok <"$FIX/grok.jsonl"
  [[ "${lines[0]}" == "→ run_terminal_command npm test" ]]
  [[ "$output" == *"✓ end_turn"* ]]

  # session_id must not error on scalar .data (grok.jsonl line 2) and must still evaluate later branches.
  run session_id "$FIX/grok.jsonl"
  [ "$status" -eq 0 ]
  [ "$output" = "" ]
  printf '%s\n' '{"type":"text","data":"All "}' '{"type":"session","id":"sess-42","data":"scalar"}' >"$BATS_TEST_TMPDIR/s.jsonl"
  run session_id "$BATS_TEST_TMPDIR/s.jsonl"
  [ "$status" -eq 0 ]
  [ "$output" = "sess-42" ]
}

@test "claude: result text and tool uses" {
  run agent_text claude "$FIX/claude.jsonl"
  [[ "$output" == *"SUMMARY:"* ]]
  run pretty claude <"$FIX/claude.jsonl"
  [[ "$output" == *"→ Bash ls"* ]]
  [[ "$output" == *"✓ success"* ]]
}

@test "copilot: reply text, tool calls, session id, and edge cases" {
  run agent_text copilot "$FIX/copilot.jsonl"
  [[ "$output" == *"SUMMARY:"* ]]
  run pretty copilot <"$FIX/copilot.jsonl"
  [[ "$output" == *"→ bash npm test"* ]]
  [[ "$output" == *"✓ done"* ]]
  [ "$(session_id "$FIX/copilot.jsonl")" = "c0p1l0t-1111-2222-3333-444455556666" ]

  # Subagent messages and empty-content tool turns are filtered; non-object arguments do not drop tool lines.
  printf '%s\n' \
    '{"type":"tool.execution_start","data":{"toolName":"read","arguments":"raw-string"}}' \
    '{"type":"assistant.message","data":{"content":""}}' \
    '{"type":"assistant.message","agentId":"sub-1","data":{"content":"subagent leak 1"}}' \
    '{"type":"assistant.message","data":{"parentToolCallId":"tc-9","content":"subagent leak 2"}}' \
    '{"type":"assistant.message","data":{"content":"main answer"}}' >"$BATS_TEST_TMPDIR/c-edge.jsonl"
  run agent_text copilot "$BATS_TEST_TMPDIR/c-edge.jsonl"
  [ "$status" -eq 0 ]
  [ "$output" = "main answer" ]
  run pretty copilot <"$BATS_TEST_TMPDIR/c-edge.jsonl"
  [ "$status" -eq 0 ]
  [[ "$output" == *"→ read"* ]]
  [[ "$output" == *"· main answer"* ]]
  [[ "$output" != *"subagent leak"* ]]

  # session.error surfaces errorType and statusCode so FALLBACK_RE matches even with a generic message.
  printf '%s\n' '{"type":"session.error","data":{"errorType":"rate_limit","statusCode":429,"message":"try again later"}}' >"$BATS_TEST_TMPDIR/c-err.jsonl"
  run agent_text copilot "$BATS_TEST_TMPDIR/c-err.jsonl"
  [[ "$output" == *"rate_limit"* ]]
  [[ "$output" == *"429"* ]]
  echo "$output" | grep -Eqi "$FALLBACK_RE"
  run pretty copilot <"$BATS_TEST_TMPDIR/c-err.jsonl"
  [[ "$output" == *"✗ rate_limit 429 try again later"* ]]

  # session.shutdown with shutdownType=error surfaces errorReason and does not print "✓ done".
  printf '%s\n' '{"type":"session.shutdown","data":{"shutdownType":"error","errorReason":"401 unauthorized"}}' >"$BATS_TEST_TMPDIR/c-shut.jsonl"
  run agent_text copilot "$BATS_TEST_TMPDIR/c-shut.jsonl"
  [[ "$output" == *"401 unauthorized"* ]]
  echo "$output" | grep -Eqi "$FALLBACK_RE"
  run pretty copilot <"$BATS_TEST_TMPDIR/c-shut.jsonl"
  [[ "$output" == *"✗ 401 unauthorized"* ]]
  [[ "$output" != *"✓ done"* ]]
}

@test "pi: reply text, tool calls, session id, and error fallback" {
  run agent_text pi "$FIX/pi.jsonl"
  [[ "$output" == *"SUMMARY:"* ]]
  run pretty pi <"$FIX/pi.jsonl"
  [[ "$output" == *"→ bash pytest"* ]]
  [[ "$output" == *"✓ done"* ]]
  [ "$(session_id "$FIX/pi.jsonl")" = "ccd569e0-4e1b-4c7d-a981-637ed4107310" ]

  printf '%s\n' '{"type":"message_end","message":{"role":"assistant","stopReason":"error","errorMessage":"401 unauthorized"}}' >"$BATS_TEST_TMPDIR/p.jsonl"
  run agent_text pi "$BATS_TEST_TMPDIR/p.jsonl"
  [[ "$output" == *"unauthorized"* ]]
  echo "$output" | grep -Eqi "$FALLBACK_RE"
}

@test "non-JSON output is kept and marked" {
  printf 'boom: something broke\n' >"$BATS_TEST_TMPDIR/raw.jsonl"
  run pretty codex <"$BATS_TEST_TMPDIR/raw.jsonl"
  [ "$output" = "! boom: something broke" ]
}

@test "model kinds" {
  [ "$(model_kind codex/model-a#high)" = codex ]
  [ "$(model_kind claude/opus)" = claude ]
  [ "$(model_kind copilot/claude-sonnet-4.6#high)" = copilot ]
  [ "$(model_kind pi/anthropic/claude-sonnet-4-5#high)" = pi ]
  [ "$(model_kind opencode/model-b#max)" = opencode ]
  [ "$(model_kind openrouter/foo/bar)" = opencode ]
}

@test "placement: the lead's own kind runs natively" {
  [ "$(CLAUDECODE=1 placement claude/opus)" = subagent ]
  [ "$(ANTIGRAVITY_CONVERSATION_ID=x placement agy/pro)" = subagent ]
  [ "$(CODEX_THREAD_ID=x placement codex/model-a)" = subagent ]
  [ "$(GROK_SESSION_ID=x placement grok/grok-x)" = subagent ]
  [ "$(CURSOR_AGENT=1 placement grok/grok-x)" = subagent ]
  [ "$(OPENCODE_SESSION_ID=x placement opencode/model-b)" = subagent ]
  [ "$(COPILOT_CLI=1 placement copilot/gpt-5.3-codex)" = subagent ]
  [ "$(PI_SESSION_ID=x placement pi/anthropic/claude-sonnet-4-5)" = host ]
  [ "$(CODEX_THREAD_ID=x placement claude/opus)" = runtime ]
  [ "$(ANTIGRAVITY_CONVERSATION_ID=x placement codex/model-a)" = runtime ]
}
