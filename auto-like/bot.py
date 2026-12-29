"""Auto like bot: leaves a reaction under every new post of the channels it is an admin of.

Run: BOT_TOKEN=123:abc python3 bot.py   (Python 3.8+, no packages needed)
"""
import json
import os
import random
import time
import urllib.request

TOKEN = os.environ["BOT_TOKEN"]  # from @BotFather; never write it into the code
API = os.environ.get("TELEGRAM_API", "https://api.telegram.org")  # change only for your own Bot API server
EMOJIS = ["👍", "❤", "🔥"]  # one of these, picked at random, per post


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


def react(post, emoji):
    call(
        "setMessageReaction",
        chat_id=post["chat"]["id"],
        message_id=post["message_id"],
        reaction=[{"type": "emoji", "emoji": emoji}],
    )


offset = 0
while True:
    try:
        # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
        updates = call("getUpdates", offset=offset, timeout=50, allowed_updates=["channel_post"])
    except Exception as error:
        print("getUpdates failed:", error)
        time.sleep(5)
        continue
    for update in updates:
        offset = update["update_id"] + 1
        post = update.get("channel_post")
        if not post:
            continue
        try:
            react(post, random.choice(EMOJIS))
        except Exception:
            try:
                react(post, "👍")  # a channel may allow only some reactions; the thumb is the one most keep
            except Exception as error:
                print("reaction failed:", error)
