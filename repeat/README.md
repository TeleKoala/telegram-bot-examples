# 🔁 Repeat bot for groups

Posts the same message to a group every few hours, for example the rules, and removes the previous copy so the chat holds only one.

```python
TEXT = "📜 Reminder: be kind, no spam, and read the pinned rules."
EVERY_HOURS = 6
DELETE_PREVIOUS = True  # keep only the newest copy in the chat
```

| Language | Run it | Needs |
|---|---|---|
| [Python](bot.py) | `BOT_TOKEN=123:abc CHAT_ID=@yourgroup python3 bot.py` | Python 3.8+ |
| [JavaScript](bot.mjs) | `BOT_TOKEN=123:abc CHAT_ID=@yourgroup node bot.mjs` | Node.js 18+ |
| [Go](bot.go) | `BOT_TOKEN=123:abc CHAT_ID=@yourgroup go run bot.go` | Go 1.21+ |

None of them needs a package.

## Set up

1. Create a bot at [@BotFather](https://t.me/BotFather) with `/newbot` and copy its token.
2. Add the bot to your group. It can write as a normal member.
3. Start one of the files with the token in `BOT_TOKEN` and the group in `CHAT_ID`: `@yourgroup` for a public group, a number like `-1001234567890` for a private one.

## Good to know

- This is the shortest example here: it never calls `getUpdates`, because it does not listen. It only sends, sleeps and sends again.
- The first message goes out right when the bot starts for the first time.
- The bot keeps its last post and the time in `repeat-state.json` next to the file. After a restart it waits for the rest of the pause and still removes the old copy.
- It works in a channel too, if the bot is an admin there.

## Rather not host it?

The koala runs this for free: [@Koala_repeat_bot](https://t.me/Koala_repeat_bot?startgroup&admin=delete_messages) repeats your text; you set it with `/every 24 Your text` in the group. [All Koala bots](https://telekoala.com/en/koala-bots)
