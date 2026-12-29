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
STATE = "repeat-state.json"  # the last post and its time, kept across restarts


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


try:
    with open(STATE) as file:
        state = json.load(file)  # {"message_id": the last post, "at": when it was sent}
except FileNotFoundError:
    state = {}

# No getUpdates here: this bot never listens, it only speaks.
while True:
    # After a restart the bot waits for what is left of the pause, instead of posting again at once.
    time.sleep(max(0, state.get("at", 0) + EVERY_HOURS * 3600 - time.time()))
    try:
        sent = call("sendMessage", chat_id=CHAT, text=TEXT)
        old, state = state.get("message_id"), {"message_id": sent["message_id"], "at": time.time()}
        with open(STATE + ".tmp", "w") as file:
            json.dump(state, file)
        os.replace(STATE + ".tmp", STATE)  # swap in one step, so a crash never leaves half a file
        if DELETE_PREVIOUS and old:
            call("deleteMessage", chat_id=CHAT, message_id=old)
    except Exception as error:
        print("could not post:", error)
        time.sleep(60)
