# 🛡️ Captcha bot for groups

Stops spam accounts at the door: a newcomer is muted until they tap a button. Who does not tap in time is removed and can join again later.

```python
QUESTION = "Hi {name}! Tap the button within 2 minutes, so we know you are human."
BUTTON = "I am human 🙋"
SECONDS = 120  # time to tap
```

| Language | Run it | Needs |
|---|---|---|
| [Python](bot.py) | `BOT_TOKEN=123:abc python3 bot.py` | Python 3.8+ |
| [JavaScript](bot.mjs) | `BOT_TOKEN=123:abc node bot.mjs` | Node.js 18+ |
| [Ruby](bot.rb) | `BOT_TOKEN=123:abc ruby bot.rb` | Ruby 3.0+ |

None of them needs a package.

## Set up

1. Create a bot at [@BotFather](https://t.me/BotFather) with `/newbot` and copy its token.
2. Start one of the files with the token in `BOT_TOKEN`.
3. Add the bot to your group as an admin with the rights **Ban users** and **Delete messages**.

It works in supergroups. Telegram turns a group into one as soon as it gets a public link or a few other settings change.

## How it works

1. Someone joins. The bot takes away their right to write with `restrictChatMember` and posts the question with one button.
2. The button carries the newcomer's id. When someone taps, Telegram sends a `callback_query`; the bot compares the two ids, so nobody can tap for somebody else.
3. The right person taps: the bot gives the rights back and deletes its question.
4. Nobody taps in time: the bot bans the account for one minute, which works as a kick, and deletes its question.

## Good to know

- The list of people who still have to tap is kept in `captcha-state.json` next to the file. After a restart the bot carries on where it stopped: buttons still work, and whoever ran out of time meanwhile is removed.
- One small file is enough for normal groups. For a very busy one, move the list to SQLite.
- After the tap the bot allows everything; the limits you set for the whole group still apply on top.
- One button stops simple spam scripts, not a person who wants in.

## Rather not host it?

The koala runs this for free: [@Koala_guard_bot](https://t.me/Koala_guard_bot?startgroup&admin=restrict_members+delete_messages) asks every newcomer to tap. [All Koala bots](https://telekoala.com/en/koala-bots)
