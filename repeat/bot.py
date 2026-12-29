"""Repeat bot: posts the same message to a group every few hours and removes the previous one.

Run: BOT_TOKEN=123:abc CHAT_ID=@yourgroup python3 bot.py   (Python 3.8+, no packages needed)
"""
import json
import os
import time
import urllib.request

# ---- Options -------------------------------------------------------------
TEXT = "📜 Reminder: be kind, no spam, and read the pinned rules."
EVERY_HOURS = 6
DELETE_PREVIOUS = True  # keep only the newest copy in the chat
# --------------------------------------------------------------------------

TOKEN = os.environ["BOT_TOKEN"]  # from @BotFather; never write it into the code
CHAT = os.environ["CHAT_ID"]  # "@yourgroup", or a number like -1001234567890 for a private group
API = os.environ.get("TELEGRAM_API", "https://api.telegram.org")  # change only for your own Bot API server


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


# No getUpdates here: this bot never listens, it only speaks.
previous = None
while True:
    try:
        sent = call("sendMessage", chat_id=CHAT, text=TEXT)
        old, previous = previous, sent["message_id"]
        if DELETE_PREVIOUS and old:
            call("deleteMessage", chat_id=CHAT, message_id=old)
    except Exception as error:
        print("could not post:", error)
    time.sleep(EVERY_HOURS * 3600)
