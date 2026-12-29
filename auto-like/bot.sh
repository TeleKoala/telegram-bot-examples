#!/usr/bin/env bash
# Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
#
# Run: BOT_TOKEN=123:abc bash bot.sh   (needs curl and jq)
set -u

: "${BOT_TOKEN:?Set BOT_TOKEN first}" # from @BotFather; never write it into the code
API="${TELEGRAM_API:-https://api.telegram.org}/bot$BOT_TOKEN" # TELEGRAM_API: only for your own Bot API server
EMOJIS=("👍" "❤" "🔥") # one of these, picked at random, per post

# call <method> <json>: prints Telegram's answer, fails when Telegram says no.
call() {
  curl --silent --fail --max-time 60 --header 'Content-Type: application/json' --data "$2" "$API/$1"
}

react() { # <chat id> <message id> <emoji>
  call setMessageReaction "$(jq --null-input --compact-output --argjson chat "$1" --argjson message "$2" --arg emoji "$3" \
    '{chat_id: $chat, message_id: $message, reaction: [{type: "emoji", emoji: $emoji}]}')" >/dev/null
}

offset=0
while true; do
  # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
  if ! updates=$(call getUpdates "{\"offset\": $offset, \"timeout\": 50, \"allowed_updates\": [\"channel_post\"]}"); then
    echo "getUpdates failed" >&2
    sleep 5
    continue
  fi
  while read -r update chat message; do
    offset=$((update + 1))
    [ "$chat" = null ] && continue
    # A channel may allow only some reactions; the thumb is the one most keep.
    react "$chat" "$message" "${EMOJIS[RANDOM % ${#EMOJIS[@]}]}" ||
      react "$chat" "$message" "👍" ||
      echo "reaction failed" >&2
  done < <(jq --raw-output '.result[] | "\(.update_id) \(.channel_post.chat.id) \(.channel_post.message_id)"' <<<"$updates")
done
