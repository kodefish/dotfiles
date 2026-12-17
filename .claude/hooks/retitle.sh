#!/bin/sh
# UserPromptSubmit hook: every 5th prompt, retitle the session from the recent prompts.
[ -n "$RETITLE_RUNNING" ] && exit 0
input=$(cat)
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
[ -f "$transcript" ] || exit 0

prompts=$(jq -r 'select(.type=="user" and .isMeta!=true and (.message.content|type)=="string"
  and (.message.content|startswith("<")|not)) | .message.content[0:500]' "$transcript")
count=$(jq -s '[.[] | select(.type=="user" and .isMeta!=true and (.message.content|type)=="string"
  and (.message.content|startswith("<")|not))] | length' "$transcript")
[ "$count" -gt 0 ] && [ $((count % 5)) -eq 0 ] || exit 0

title=$(printf '%s\n\n%s' "$prompts" "$(printf '%s' "$input" | jq -r '.prompt // empty' | cut -c1-500)" | tail -c 3000 |
  RETITLE_RUNNING=1 claude -p --model haiku --no-session-persistence \
    'These are the latest user prompts of a coding session. Reply with only a 3-6 word title for what the session is currently about. No quotes, no punctuation.' \
    2>/dev/null | head -1 | cut -c1-60)
[ -n "$title" ] || exit 0

jq -cn --arg t "$title" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", sessionTitle: $t}}'
