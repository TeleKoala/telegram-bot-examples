// Welcome bot: greets everyone who joins the group, by name.
//
// Run: BOT_TOKEN=123:abc go run bot.go   (Go 1.21+, standard library only)
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"strings"
	"time"
)

// ---- Options -------------------------------------------------------------
const (
	welcome        = "Welcome, {name}! 👋 Glad you are here." // {name} becomes the first name
	deletePrevious = true                                    // keep only the newest welcome in the chat
)

// --------------------------------------------------------------------------

const state = "welcome-state.json" // the newest welcome of each chat, kept across restarts

var (
	token  = os.Getenv("BOT_TOKEN")    // from @BotFather; never write it into the code
	api    = os.Getenv("TELEGRAM_API") // set only for your own Bot API server
	client = &http.Client{Timeout: 60 * time.Second}
)

type message struct {
	MessageID int `json:"message_id"`
	Chat      struct {
		ID int64 `json:"id"`
	} `json:"chat"`
	NewChatMembers []struct {
		FirstName string `json:"first_name"`
		IsBot     bool   `json:"is_bot"`
	} `json:"new_chat_members"`
}

type update struct {
	UpdateID int      `json:"update_id"`
	Message  *message `json:"message"`
}

// call sends one request to the Bot API and stores the result in out, if out is not nil.
func call(method string, params map[string]any, out any) error {
	body, _ := json.Marshal(params)
	response, err := client.Post(api+"/bot"+token+"/"+method, "application/json", bytes.NewReader(body))
	if err != nil {
		return err
	}
	defer response.Body.Close()
	var answer struct {
		Ok          bool            `json:"ok"`
		Description string          `json:"description"`
		Result      json.RawMessage `json:"result"`
	}
	if err := json.NewDecoder(response.Body).Decode(&answer); err != nil {
		return err
	}
	if !answer.Ok {
		return errors.New(answer.Description)
	}
	if out == nil {
		return nil
	}
	return json.Unmarshal(answer.Result, out)
}

func main() {
	if token == "" {
		log.Fatal("Set BOT_TOKEN first")
	}
	if api == "" {
		api = "https://api.telegram.org"
	}
	last := map[int64]int{} // chat id -> message id of our newest welcome there
	if data, err := os.ReadFile(state); err == nil {
		json.Unmarshal(data, &last)
	}
	offset := 0
	for {
		var updates []update
		// Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
		err := call("getUpdates", map[string]any{"offset": offset, "timeout": 50, "allowed_updates": []string{"message"}}, &updates)
		if err != nil {
			log.Println("getUpdates failed:", err)
			time.Sleep(5 * time.Second)
			continue
		}
		for _, u := range updates {
			offset = u.UpdateID + 1
			if u.Message == nil {
				continue
			}
			// Several people can be added at once; other bots get no welcome.
			var names []string
			for _, member := range u.Message.NewChatMembers {
				if !member.IsBot {
					names = append(names, member.FirstName)
				}
			}
			if len(names) == 0 {
				continue
			}
			chat := u.Message.Chat.ID
			var sent message
			text := strings.Replace(welcome, "{name}", strings.Join(names, ", "), 1)
			if err := call("sendMessage", map[string]any{"chat_id": chat, "text": text}, &sent); err != nil {
				log.Println("welcome failed:", err)
				continue
			}
			previous := last[chat]
			last[chat] = sent.MessageID
			data, _ := json.Marshal(last)
			os.WriteFile(state+".tmp", data, 0o644)
			os.Rename(state+".tmp", state) // swap in one step, so a crash never leaves half a file
			if deletePrevious && previous != 0 {
				if err := call("deleteMessage", map[string]any{"chat_id": chat, "message_id": previous}, nil); err != nil {
					log.Println("could not delete the old welcome:", err)
				}
			}
		}
	}
}
