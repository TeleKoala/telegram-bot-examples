"""Welcome bot: greets everyone who joins the group, by name.

Run: BOT_TOKEN=123:abc python3 bot.py   (Python 3.8+, no packages needed)
"""
import json
import os
import time
import urllib.request

# ---- Options -------------------------------------------------------------
WELCOME = "Welcome, {name}! 👋 Glad you are here."  # {name} becomes the first name
DELETE_PREVIOUS = True  # keep only the newest welcome in the chat
# --------------------------------------------------------------------------

TOKEN = os.environ["BOT_TOKEN"]  # from @BotFather; never write it into the code
API = os.environ.get("TELEGRAM_API", "https://api.telegram.org")  # change only for your own Bot API server
STATE = "welcome-state.json"  # the newest welcome of each chat, kept across restarts


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


try:
    with open(STATE) as file:
        last = json.load(file)  # chat id -> message id of our newest welcome there
except FileNotFoundError:
    last = {}


def save():
    with open(STATE + ".tmp", "w") as file:
        json.dump(last, file)
    os.replace(STATE + ".tmp", STATE)  # swap in one step, so a crash never leaves half a file


offset = 0
while True:
    try:
        # Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
        updates = call("getUpdates", offset=offset, timeout=50, allowed_updates=["message"])
    except Exception as error:
        print("getUpdates failed:", error)
        time.sleep(5)
        continue
    for update in updates:
        offset = update["update_id"] + 1
        message = update.get("message", {})
        # Several people can be added at once; other bots get no welcome.
        names = [member["first_name"] for member in message.get("new_chat_members", []) if not member["is_bot"]]
        if not names:
            continue
        chat = message["chat"]["id"]
        key = str(chat)  # JSON keys are text
        try:
            sent = call("sendMessage", chat_id=chat, text=WELCOME.replace("{name}", ", ".join(names)))
            previous, last[key] = last.get(key), sent["message_id"]
            save()
            if DELETE_PREVIOUS and previous:
                call("deleteMessage", chat_id=chat, message_id=previous)
        except Exception as error:
            print("welcome failed:", error)
