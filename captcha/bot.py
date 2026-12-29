"""Captcha bot: newcomers are muted until they tap a button. Who does not tap in time is shown out.

Run: BOT_TOKEN=123:abc python3 bot.py   (Python 3.8+, no packages needed)
The bot must be an admin of the group with the rights to ban users and delete messages.
"""
import json
import os
import time
import urllib.request

# ---- Options -------------------------------------------------------------
QUESTION = "Hi {name}! Tap the button within 2 minutes, so we know you are human."
BUTTON = "I am human 🙋"
SECONDS = 120  # time to tap
# --------------------------------------------------------------------------

TOKEN = os.environ["BOT_TOKEN"]  # from @BotFather; never write it into the code
API = os.environ.get("TELEGRAM_API", "https://api.telegram.org")  # change only for your own Bot API server
STATE = "captcha-state.json"  # who still has to tap, kept across restarts

# Everything a member may send again after the tap; the group's own limits still apply on top.
FREE = {
    f"can_send_{what}": True
    for what in ("messages", "audios", "documents", "photos", "videos", "video_notes", "voice_notes", "polls", "other_messages")
}

try:
    with open(STATE) as file:
        waiting = json.load(file)  # "chat:user" -> [chat id, user id, message id of the question, time when it runs out]
except FileNotFoundError:
    waiting = {}


def save():
    with open(STATE + ".tmp", "w") as file:
        json.dump(waiting, file)
    os.replace(STATE + ".tmp", STATE)  # swap in one step, so a crash never leaves half a file


def call(method, **params):
    request = urllib.request.Request(
        f"{API}/bot{TOKEN}/{method}", json.dumps(params).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["result"]


def ask(message):
    chat = message["chat"]["id"]
    for member in message["new_chat_members"]:
        if member["is_bot"]:
            continue
        call("restrictChatMember", chat_id=chat, user_id=member["id"], permissions={"can_send_messages": False})
        # The button carries the newcomer's id, so nobody else can tap for them.
        keyboard = {"inline_keyboard": [[{"text": BUTTON, "callback_data": str(member["id"])}]]}
        question = call("sendMessage", chat_id=chat, text=QUESTION.replace("{name}", member["first_name"]), reply_markup=keyboard)
        waiting[f"{chat}:{member['id']}"] = [chat, member["id"], question["message_id"], time.time() + SECONDS]
        save()


def tapped(query):
    chat, user = query["message"]["chat"]["id"], query["from"]["id"]
    if query["data"] != str(user):
        call("answerCallbackQuery", callback_query_id=query["id"], text="This button is for someone else.")
        return
    call("restrictChatMember", chat_id=chat, user_id=user, permissions=FREE)
    waiting.pop(f"{chat}:{user}", None)
    save()
    call("answerCallbackQuery", callback_query_id=query["id"], text="Welcome!")
    call("deleteMessage", chat_id=chat, message_id=query["message"]["message_id"])


def show_out_the_silent():
    for key, (chat, user, question, deadline) in list(waiting.items()):
        if time.time() < deadline:
            continue
        del waiting[key]
        save()
        try:
            # A ban for one minute is a kick: they can join again and try once more.
            call("banChatMember", chat_id=chat, user_id=user, until_date=int(time.time()) + 60)
            call("deleteMessage", chat_id=chat, message_id=question)
        except Exception as error:
            print("could not show out:", error)


offset = 0
while True:
    try:
        # A short wait of 10 seconds, so that the deadlines below are checked often enough.
        updates = call("getUpdates", offset=offset, timeout=10, allowed_updates=["message", "callback_query"])
    except Exception as error:
        print("getUpdates failed:", error)
        time.sleep(5)
        continue
    for update in updates:
        offset = update["update_id"] + 1
        try:
            if "new_chat_members" in update.get("message", {}):
                ask(update["message"])
            elif "callback_query" in update:
                tapped(update["callback_query"])
        except Exception as error:
            print("failed:", error)  # most often: the bot is not an admin
    show_out_the_silent()
