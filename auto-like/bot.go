// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc go run bot.go   (Go 1.21+, standard library only)
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"log"
	"math/rand"
	"net/http"
	"os"
	"time"
)

var (
	token  = os.Getenv("BOT_TOKEN")    // from @BotFather; never write it into the code
	api    = os.Getenv("TELEGRAM_API") // set only for your own Bot API server
	emojis = []string{"👍", "❤", "🔥"}   // one of these, picked at random, per post
	client = &http.Client{Timeout: 60 * time.Second}
)

type post struct {
	MessageID int `json:"message_id"`
	Chat      struct {
		ID int64 `json:"id"`
	} `json:"chat"`
}

type update struct {
	UpdateID    int   `json:"update_id"`
	ChannelPost *post `json:"channel_post"`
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

func react(p *post, emoji string) error {
	return call("setMessageReaction", map[string]any{
		"chat_id":    p.Chat.ID,
		"message_id": p.MessageID,
		"reaction":   []map[string]string{{"type": "emoji", "emoji": emoji}},
	}, nil)
}

func main() {
	if token == "" {
		log.Fatal("Set BOT_TOKEN first")
	}
	if api == "" {
		api = "https://api.telegram.org"
	}
	offset := 0
	for {
		var updates []update
		// Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
		err := call("getUpdates", map[string]any{"offset": offset, "timeout": 50, "allowed_updates": []string{"channel_post"}}, &updates)
		if err != nil {
			log.Println("getUpdates failed:", err)
			time.Sleep(5 * time.Second)
			continue
		}
		for _, u := range updates {
			offset = u.UpdateID + 1
			if u.ChannelPost == nil {
				continue
			}
			if react(u.ChannelPost, emojis[rand.Intn(len(emojis))]) != nil {
				// A channel may allow only some reactions; the thumb is the one most keep.
				if err := react(u.ChannelPost, "👍"); err != nil {
					log.Println("reaction failed:", err)
				}
			}
		}
	}
}
