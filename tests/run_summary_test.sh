#!/bin/bash
# Local tests for glc_graph_summary.py (no FMS / no network).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
chmod 775 "$ROOT/glc_graph_summary.sh" "$ROOT/glc_graph_summary.py"

echo "=== summary selftest ==="
python3 "$ROOT/glc_graph_summary.py" selftest

echo "=== summarize line-status fixture ==="
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 "$ROOT/glc_graph_summary.py" summarize \
  --request "$ROOT/tests/fixtures/summary_line_status_request.json" \
  --response "$ROOT/tests/fixtures/summary_line_status_response.json" \
  --out "$tmp/line.txt"
cat "$tmp/line.txt"
grep -q "3 MSISDN" "$tmp/line.txt"
grep -q "2 Line Status" "$tmp/line.txt"
grep -q "not one node per number" "$tmp/line.txt"
grep -q "Values:" "$tmp/line.txt"
grep -q "Active" "$tmp/line.txt"
if grep -q "and 5 more" "$tmp/line.txt"; then
  echo "unexpected early truncation in business report" >&2
  exit 1
fi
if grep -q "links from" "$tmp/line.txt"; then
  echo "unexpected links-from aggregation in business report" >&2
  exit 1
fi
if grep -q "linkTypeId" "$tmp/line.txt"; then
  echo "unexpected linkTypeId in business report" >&2
  exit 1
fi

echo "=== summarize voicecall fixture ==="
python3 "$ROOT/glc_graph_summary.py" summarize \
  --request "$ROOT/tests/fixtures/summary_voicecall_request.json" \
  --response "$ROOT/tests/fixtures/summary_voicecall_response.json" \
  --out "$tmp/voice.txt"
cat "$tmp/voice.txt"
grep -q "VoiceCall" "$tmp/voice.txt"
grep -q "201111111111 called 201222222222" "$tmp/voice.txt"
grep -q "201999999999" "$tmp/voice.txt"
if grep -q "followed up" "$tmp/voice.txt"; then
  echo "depth wording should state the depth number" >&2
  exit 1
fi
grep -q "Depth: 1." "$tmp/voice.txt"

echo "=== summarize depth-2 fixture ==="
python3 "$ROOT/glc_graph_summary.py" summarize \
  --request "$ROOT/tests/fixtures/summary_depth2_request.json" \
  --response "$ROOT/tests/fixtures/summary_depth2_response.json" \
  --out "$tmp/depth2.txt"
cat "$tmp/depth2.txt"
grep -q "Depth: 2." "$tmp/depth2.txt"
grep -q "Depth 2: 2 nodes." "$tmp/depth2.txt"
grep -q "201100000004 is linked to 201100000003 (3 times) and 201100000002." "$tmp/depth2.txt"
grep -q "201100000005 is linked only to 201100000002." "$tmp/depth2.txt"
grep -q "They do not share an outside number among the starting list." "$tmp/depth2.txt"
if grep -q "followed up" "$tmp/depth2.txt"; then
  echo "depth 2 report still describes steps instead of the depth" >&2
  exit 1
fi

echo "=== wrapper --response path ==="
"$ROOT/glc_graph_summary.sh" \
  -i "$ROOT/tests/fixtures/summary_voicecall_request.json" \
  --response "$ROOT/tests/fixtures/summary_voicecall_response.json" \
  -o "$tmp/wrap.txt" \
  -d "$tmp/run" \
  > "$tmp/stdout.txt"
grep -q "VoiceCall" "$tmp/stdout.txt"
grep -q "VoiceCall" "$tmp/wrap.txt"

echo "=== GUI JS summarizer vs Python ==="
chmod 775 "$ROOT/tests/run_gui_summary_test.sh"
"$ROOT/tests/run_gui_summary_test.sh"

echo "summary_tests_ok"
