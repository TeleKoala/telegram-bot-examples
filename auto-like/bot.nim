# Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
#
# Run: BOT_TOKEN=123:abc nim r -d:ssl bot.nim   (Nim 2+, standard library only)
import std/[httpclient, json, os, random]

let
  token = getEnv("BOT_TOKEN") # from @BotFather; never write it into the code
  api = getEnv("TELEGRAM_API", "https://api.telegram.org") # change only for your own Bot API server
  emojis = ["👍", "❤", "🔥"] # one of these, picked at random, per post

if token == "": quit("Set BOT_TOKEN first")

proc call(name: string, params: JsonNode): JsonNode =
  let client = newHttpClient(timeout = 60_000, headers = newHttpHeaders({"Content-Type": "application/json"}))
  defer: client.close()
  let answer = parseJson(client.request(api & "/bot" & token & "/" & name, httpMethod = HttpPost, body = $params).body)
  if not answer{"ok"}.getBool:
    raise newException(IOError, answer{"description"}.getStr("no answer"))
  answer["result"]

proc react(post: JsonNode, emoji: string) =
  discard call("setMessageReaction", %*{
    "chat_id": post["chat"]["id"],
    "message_id": post["message_id"],
    "reaction": [{"type": "emoji", "emoji": emoji}]
  })

randomize()
var offset = 0
while true:
  var updates: JsonNode
  try:
    # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
    updates = call("getUpdates", %*{"offset": offset, "timeout": 50, "allowed_updates": ["channel_post"]})
  except CatchableError as error:
    echo "getUpdates failed: ", error.msg
    sleep(5000)
    continue
  for update in updates:
    offset = update["update_id"].getInt + 1
    let post = update{"channel_post"}
    if post.isNil: continue
    try:
      react(post, sample(emojis))
    except CatchableError:
      # A channel may allow only some reactions; the thumb is the one most keep.
      try:
        react(post, "👍")
      except CatchableError as error:
        echo "reaction failed: ", error.msg
