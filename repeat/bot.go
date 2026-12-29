// Repeat bot: posts the same message to a group every few hours and removes the previous one.
//
// Run: BOT_TOKEN=123:abc CHAT_ID=@yourgroup go run bot.go   (Go 1.21+, standard library only)
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"time"
)

// ---- Options -------------------------------------------------------------
const (
	text           = "📜 Reminder: be kind, no spam, and read the pinned rules."
	every          = 6 * time.Hour
	deletePrevious = true // keep only the newest copy in the chat
)

// --------------------------------------------------------------------------

const stateFile = "repeat-state.json" // the last post and its time, kept across restarts

var (
	token  = os.Getenv("BOT_TOKEN")    // from @BotFather; never write it into the code
	chat   = os.Getenv("CHAT_ID")      // "@yourgroup", or a number like -1001234567890 for a private group
	api    = os.Getenv("TELEGRAM_API") // set only for your own Bot API server
	client = &http.Client{Timeout: 60 * time.Second}
)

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
	if token == "" || chat == "" {
		log.Fatal("Set BOT_TOKEN and CHAT_ID first")
	}
	if api == "" {
		api = "https://api.telegram.org"
	}
	var state struct {
		MessageID int   `json:"message_id"` // the last post
		At        int64 `json:"at"`         // when it was sent
	}
	if data, err := os.ReadFile(stateFile); err == nil {
		json.Unmarshal(data, &state)
	}
	// No getUpdates here: this bot never listens, it only speaks.
	for {
		// After a restart the bot waits for what is left of the pause, instead of posting again at once.
		time.Sleep(time.Until(time.Unix(state.At, 0).Add(every)))
		var sent struct {
			MessageID int `json:"message_id"`
		}
		if err := call("sendMessage", map[string]any{"chat_id": chat, "text": text}, &sent); err != nil {
			log.Println("could not post:", err)
			time.Sleep(time.Minute)
			continue
		}
		old := state.MessageID
		state.MessageID, state.At = sent.MessageID, time.Now().Unix()
		data, _ := json.Marshal(state)
		os.WriteFile(stateFile+".tmp", data, 0o644)
		os.Rename(stateFile+".tmp", stateFile) // swap in one step, so a crash never leaves half a file
		if deletePrevious && old != 0 {
			if err := call("deleteMessage", map[string]any{"chat_id": chat, "message_id": old}, nil); err != nil {
				log.Println("could not delete the old copy:", err)
			}
		}
	}
}
