// Welcome bot: greets everyone who joins the group, by name.
//
// Run: BOT_TOKEN=123:abc node bot.mjs   (Node.js 18+, no packages needed)

import { existsSync, readFileSync, renameSync, writeFileSync } from "node:fs";

// ---- Options -------------------------------------------------------------
const WELCOME = "Welcome, {name}! 👋 Glad you are here."; // {name} becomes the first name
const DELETE_PREVIOUS = true; // keep only the newest welcome in the chat
// --------------------------------------------------------------------------

const TOKEN = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const API = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server

const STATE = "welcome-state.json"; // the newest welcome of each chat, kept across restarts

if (!TOKEN) throw new Error("Set BOT_TOKEN first");

async function call(method, params) {
  const response = await fetch(`${API}/bot${TOKEN}/${method}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(60_000),
  });
  const answer = await response.json();
  if (!answer.ok) throw new Error(answer.description);
  return answer.result;
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// chat id -> message id of our newest welcome there
const last = existsSync(STATE) ? JSON.parse(readFileSync(STATE, "utf8")) : {};

function save() {
  writeFileSync(STATE + ".tmp", JSON.stringify(last));
  renameSync(STATE + ".tmp", STATE); // swap in one step, so a crash never leaves half a file
}

let offset = 0;
while (true) {
  let updates;
  try {
    // Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
    updates = await call("getUpdates", { offset, timeout: 50, allowed_updates: ["message"] });
  } catch (error) {
    console.error("getUpdates failed:", error.message);
    await sleep(5000);
    continue;
  }
  for (const update of updates) {
    offset = update.update_id + 1;
    const message = update.message;
    // Several people can be added at once; other bots get no welcome.
    const names = (message?.new_chat_members ?? []).filter((member) => !member.is_bot).map((member) => member.first_name);
    if (!names.length) continue;
    const chat = message.chat.id;
    try {
      const sent = await call("sendMessage", { chat_id: chat, text: WELCOME.replace("{name}", names.join(", ")) });
      const previous = last[chat];
      last[chat] = sent.message_id;
      save();
      if (DELETE_PREVIOUS && previous) await call("deleteMessage", { chat_id: chat, message_id: previous });
    } catch (error) {
      console.error("welcome failed:", error.message);
    }
  }
}
