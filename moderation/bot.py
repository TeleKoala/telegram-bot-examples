"""Moderation bot for groups: deletes links and the "joined" / "left" messages.

Run: BOT_TOKEN=123:abc python3 bot.py   (Python 3.8+, no packages needed)
The bot must be an admin of the group with the right to delete messages.
"""
import json
import os
import time
import urllib.request

# ---- Options -------------------------------------------------------------
DELETE_LINKS = True            # remove messages that contain a link
ADMINS_MAY_POST_LINKS = True   # ...but leave the admins' links alone
DELETE_JOIN_MESSAGES = True    # remove "Anna joined the group"
DELETE_LEAVE_MESSAGES = True   # remove "Anna left the group"
# --------------------------------------------------------------------------

TOKEN = os.environ["BOT_TOKEN"]  # from @BotFather; never write it into the code
API = os.environ.get("TELEGRAM_API", "https://api.telegram.org")  # change only for your own Bot API server


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


def has_link(message):
    # Telegram marks links itself: "url" is a typed address, "text_link" a link hidden behind words.
    entities = message.get("entities", []) + message.get("caption_entities", [])
    return any(entity["type"] in ("url", "text_link") for entity in entities)


def is_admin(message):
    chat = message["chat"]
    # Posts of the linked channel and of anonymous admins come in the name of a chat, not of a person.
    if message.get("is_automatic_forward") or message.get("sender_chat", {}).get("id") == chat["id"]:
        return True
    member = call("getChatMember", chat_id=chat["id"], user_id=message["from"]["id"])
    return member["status"] in ("creator", "administrator")


def unwanted(message):
    if message["chat"]["type"] not in ("group", "supergroup"):
        return False
    if "new_chat_members" in message:
        return DELETE_JOIN_MESSAGES
    if "left_chat_member" in message:
        return DELETE_LEAVE_MESSAGES
    if DELETE_LINKS and has_link(message):
        return not (ADMINS_MAY_POST_LINKS and is_admin(message))
    return False


offset = 0
while True:
    try:
        # Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
        # Edited messages are checked too, or a link could be added after the fact.
        updates = call("getUpdates", offset=offset, timeout=50, allowed_updates=["message", "edited_message"])
    except Exception as error:
        print("getUpdates failed:", error)
        time.sleep(5)
        continue
    for update in updates:
        offset = update["update_id"] + 1
        message = update.get("message") or update.get("edited_message")
        try:
            if message and unwanted(message):
                call("deleteMessage", chat_id=message["chat"]["id"], message_id=message["message_id"])
        except Exception as error:
            print("could not delete:", error)  # most often: the bot is not an admin
