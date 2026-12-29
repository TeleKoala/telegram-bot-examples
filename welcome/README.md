# 👋 Welcome bot for groups

Greets everyone who joins the group, by first name. Two options at the top of the file:

```python
WELCOME = "Welcome, {name}! 👋 Glad you are here."  # {name} becomes the first name
DELETE_PREVIOUS = True  # keep only the newest welcome in the chat
```

| Language | Run it | Needs |
|---|---|---|
| [Python](bot.py) | `BOT_TOKEN=123:abc python3 bot.py` | Python 3.8+ |
| [JavaScript](bot.mjs) | `BOT_TOKEN=123:abc node bot.mjs` | Node.js 18+ |
| [TypeScript](bot.ts) | `BOT_TOKEN=123:abc deno run --allow-net --allow-env --allow-read --allow-write bot.ts` | Deno 2+ |
| [Ruby](bot.rb) | `BOT_TOKEN=123:abc ruby bot.rb` | Ruby 3.0+ |
| [Go](bot.go) | `BOT_TOKEN=123:abc go run bot.go` | Go 1.21+ |

None of them needs a package.

## Set up

1. Create a bot at [@BotFather](https://t.me/BotFather) with `/newbot` and copy its token.
2. Start one of the files with the token in `BOT_TOKEN`.
3. Add the bot to your group as an admin. As an admin it sees who joins.

## Good to know

- When several people are added at once, they share one welcome: "Welcome, Bo, Cy!".
- Other bots get no welcome.
- With `DELETE_PREVIOUS` on, the chat never fills up with greetings: each new one replaces the last.
- The bot remembers its last welcome per group in `welcome-state.json` next to the file, so this also works after a restart.
- Telegram no longer reports who joins in very large groups, so the bot stays quiet there.

## Rather not host it?

The koala runs this for free: [@Koala_welcome_bot](https://t.me/Koala_welcome_bot?startgroup&admin=delete_messages) greets new members, and you set your own text with `/welcome`. [All Koala bots](https://telekoala.com/en/koala-bots)
