// Captcha bot: newcomers are muted until they tap a button. Who does not tap in time is shown out.
//
// Run: BOT_TOKEN=123:abc node bot.mjs   (Node.js 18+, no packages needed)
// The bot must be an admin of the group with the rights to ban users and delete messages.

import { existsSync, readFileSync, renameSync, writeFileSync } from "node:fs";

// ---- Options -------------------------------------------------------------
const QUESTION = "Hi {name}! Tap the button within 2 minutes, so we know you are human.";
const BUTTON = "I am human 🙋";
const SECONDS = 120; // time to tap
// --------------------------------------------------------------------------

const TOKEN = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const API = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server

const STATE = "captcha-state.json"; // who still has to tap, kept across restarts

if (!TOKEN) throw new Error("Set BOT_TOKEN first");

// Everything a member may send again after the tap; the group's own limits still apply on top.
const FREE = Object.fromEntries(
  ["messages", "audios", "documents", "photos", "videos", "video_notes", "voice_notes", "polls", "other_messages"].map(
    (what) => [`can_send_${what}`, true],
  ),
);

// "chat:user" -> { chat, user, question, deadline }
const waiting = existsSync(STATE) ? JSON.parse(readFileSync(STATE, "utf8")) : {};

function save() {
  writeFileSync(STATE + ".tmp", JSON.stringify(waiting));
  renameSync(STATE + ".tmp", STATE); // swap in one step, so a crash never leaves half a file
}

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

async function ask(message) {
  const chat = message.chat.id;
  for (const member of message.new_chat_members) {
    if (member.is_bot) continue;
    await call("restrictChatMember", { chat_id: chat, user_id: member.id, permissions: { can_send_messages: false } });
    // The button carries the newcomer's id, so nobody else can tap for them.
    const question = await call("sendMessage", {
      chat_id: chat,
      text: QUESTION.replace("{name}", member.first_name),
      reply_markup: { inline_keyboard: [[{ text: BUTTON, callback_data: String(member.id) }]] },
    });
    waiting[`${chat}:${member.id}`] = { chat, user: member.id, question: question.message_id, deadline: Date.now() + SECONDS * 1000 };
    save();
  }
}

async function tapped(query) {
  const chat = query.message.chat.id;
  const user = query.from.id;
  if (query.data !== String(user)) {
    await call("answerCallbackQuery", { callback_query_id: query.id, text: "This button is for someone else." });
    return;
  }
  await call("restrictChatMember", { chat_id: chat, user_id: user, permissions: FREE });
  delete waiting[`${chat}:${user}`];
  save();
  await call("answerCallbackQuery", { callback_query_id: query.id, text: "Welcome!" });
  await call("deleteMessage", { chat_id: chat, message_id: query.message.message_id });
}

async function showOutTheSilent() {
  for (const [key, { chat, user, question, deadline }] of Object.entries(waiting)) {
    if (Date.now() < deadline) continue;
    delete waiting[key];
    save();
    try {
      // A ban for one minute is a kick: they can join again and try once more.
      await call("banChatMember", { chat_id: chat, user_id: user, until_date: Math.floor(Date.now() / 1000) + 60 });
      await call("deleteMessage", { chat_id: chat, message_id: question });
    } catch (error) {
      console.error("could not show out:", error.message);
    }
  }
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

let offset = 0;
while (true) {
  let updates;
  try {
    // A short wait of 10 seconds, so that the deadlines below are checked often enough.
    updates = await call("getUpdates", { offset, timeout: 10, allowed_updates: ["message", "callback_query"] });
  } catch (error) {
    console.error("getUpdates failed:", error.message);
    await sleep(5000);
    continue;
  }
  for (const update of updates) {
    offset = update.update_id + 1;
    try {
      if (update.message?.new_chat_members) await ask(update.message);
      else if (update.callback_query) await tapped(update.callback_query);
    } catch (error) {
      console.error("failed:", error.message); // most often: the bot is not an admin
    }
  }
  await showOutTheSilent();
}
