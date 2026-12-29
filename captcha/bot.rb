# Captcha bot: newcomers are muted until they tap a button. Who does not tap in time is shown out.
#
# Run: BOT_TOKEN=123:abc ruby bot.rb   (Ruby 3.0+, no gems needed)
# The bot must be an admin of the group with the rights to ban users and delete messages.
require "json"
require "net/http"

# ---- Options -------------------------------------------------------------
QUESTION = "Hi {name}! Tap the button within 2 minutes, so we know you are human."
BUTTON = "I am human 🙋"
SECONDS = 120 # time to tap
# --------------------------------------------------------------------------

TOKEN = ENV.fetch("BOT_TOKEN") # from @BotFather; never write it into the code
API = ENV.fetch("TELEGRAM_API", "https://api.telegram.org") # change only for your own Bot API server
STATE = "captcha-state.json" # who still has to tap, kept across restarts

# Everything a member may send again after the tap; the group's own limits still apply on top.
FREE = %w[messages audios documents photos videos video_notes voice_notes polls other_messages].to_h { |what| ["can_send_#{what}", true] }

# "chat:user" => [chat id, user id, message id of the question, time when it runs out]
WAITING = File.exist?(STATE) ? JSON.parse(File.read(STATE)) : {}

def save
  File.write("#{STATE}.tmp", WAITING.to_json)
  File.rename("#{STATE}.tmp", STATE) # swap in one step, so a crash never leaves half a file
end

def call(method, **params)
  uri = URI("#{API}/bot#{TOKEN}/#{method}")
  answer = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 60) do |http|
    JSON.parse(http.post(uri.path, params.to_json, "Content-Type" => "application/json").body)
  end
  raise answer["description"].to_s unless answer["ok"]
  answer["result"]
end

def ask(message)
  chat = message["chat"]["id"]
  message["new_chat_members"].each do |member|
    next if member["is_bot"]
    call("restrictChatMember", chat_id: chat, user_id: member["id"], permissions: { can_send_messages: false })
    # The button carries the newcomer's id, so nobody else can tap for them.
    keyboard = { inline_keyboard: [[{ text: BUTTON, callback_data: member["id"].to_s }]] }
    question = call("sendMessage", chat_id: chat, text: QUESTION.sub("{name}") { member["first_name"] }, reply_markup: keyboard)
    WAITING["#{chat}:#{member["id"]}"] = [chat, member["id"], question["message_id"], Time.now.to_f + SECONDS]
    save
  end
end

def tapped(query)
  chat = query["message"]["chat"]["id"]
  user = query["from"]["id"]
  return call("answerCallbackQuery", callback_query_id: query["id"], text: "This button is for someone else.") if query["data"] != user.to_s
  call("restrictChatMember", chat_id: chat, user_id: user, permissions: FREE)
  WAITING.delete("#{chat}:#{user}")
  save
  call("answerCallbackQuery", callback_query_id: query["id"], text: "Welcome!")
  call("deleteMessage", chat_id: chat, message_id: query["message"]["message_id"])
end

def show_out_the_silent
  WAITING.select { |_, entry| Time.now.to_f >= entry.last }.each do |key, (chat, user, question, _)|
    WAITING.delete(key)
    save
    # A ban for one minute is a kick: they can join again and try once more.
    call("banChatMember", chat_id: chat, user_id: user, until_date: Time.now.to_i + 60)
    call("deleteMessage", chat_id: chat, message_id: question)
  rescue StandardError => error
    warn "could not show out: #{error.message}"
  end
end

offset = 0
loop do
  # A short wait of 10 seconds, so that the deadlines below are checked often enough.
  updates = call("getUpdates", offset: offset, timeout: 10, allowed_updates: %w[message callback_query])
  updates.each do |update|
    offset = update["update_id"] + 1
    if update.dig("message", "new_chat_members")
      ask(update["message"])
    elsif update["callback_query"]
      tapped(update["callback_query"])
    end
  rescue StandardError => error
    warn "failed: #{error.message}" # most often: the bot is not an admin
  end
  show_out_the_silent
rescue StandardError => error
  warn "getUpdates failed: #{error.message}"
  sleep 5
end
