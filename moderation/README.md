# 🧹 Moderation bot for groups

Keeps a group tidy: deletes messages with links and the "joined the group" / "left the group" lines. Four switches at the top of the file decide what it does.

```python
DELETE_LINKS = True            # remove messages that contain a link
ADMINS_MAY_POST_LINKS = True   # ...but leave the admins' links alone
DELETE_JOIN_MESSAGES = True    # remove "Anna joined the group"
DELETE_LEAVE_MESSAGES = True   # remove "Anna left the group"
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
3. Add the bot to your group as an admin with the right **Delete messages**. As an admin it sees every message; without that it sees only commands.

## What counts as a link

Telegram marks links itself, so the bot does not search the text. It deletes a message when Telegram has marked a typed address (`https://example.com`, `example.com`) or a link hidden behind words. Mentions like `@name`, hashtags and plain text stay.

Edited messages are checked as well, so nobody can add a link after the fact.

## Who may still post links

With `ADMINS_MAY_POST_LINKS` on, these are left alone:

- the owner and the admins of the group,
- admins who post anonymously in the group's name,
- posts of the linked channel that appear in the group automatically.

## Good to know

- Telegram no longer shows join and leave lines in very large groups, so there is nothing to delete there.
- The bot asks Telegram who is an admin for every message with a link. For a busy group, remember the answer for a few minutes.
- `TELEGRAM_API` is only for people who run their [own Bot API server](https://github.com/tdlib/telegram-bot-api); leave it unset otherwise.

## Rather not host it?

The koala runs these for free: [@Koala_nolinks_bot](https://t.me/Koala_nolinks_bot?startgroup&admin=delete_messages) deletes links and [@Koala_clean_bot](https://t.me/Koala_clean_bot?startgroup&admin=delete_messages) removes join and leave messages. [All Koala bots](https://telekoala.com/en/koala-bots)
