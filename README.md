# ZenAI for Roblox

The ZenAI chat window for Roblox executors. It talks to your own Ollama
server (default port 11434), so your chats stay on your network.

## Files

```
loader.lua            run this in your executor (loads everything)
config.json           copy of the settings (the executor keeps its own copy in ZenAI/config.json)
src/main.lua          connects the window to the server, sends the chat requests
src/ui.lua            the window: responsive layout, drag, history column, light/dark, settings
src/chats.lua         chat history saved to ZenAI/chats.json
src/imagegen.lua      pictures from an Automatic1111 server (saved to ZenAI/images)
src/theme.lua         dark and light palettes (the same look as the ZenAI site)
src/ollama.lua        Ollama API: /api/tags (models) and /api/chat
src/http.lua          HTTP for executors: syn.request, http.request, request, fluxus.request
src/config.lua        reads and writes ZenAI/config.json in the executor workspace
src/assets.lua        downloads the logo and icons once, shows them with getcustomasset
src/icons.lua         icon names -> files
src/theme.lua         colours and fonts (the same dark look as the desktop app)
assets/logo.png       ZenAI logo
assets/icons/*.png    Remix Icon 4.9.1 converted to PNG (96 px)
assets/icons_svg/*.svg the original Remix Icon files (Apache-2.0 licence, see below)
```

## Set up

1. **Ollama on your PC.** Start Ollama and pull a model:
   `ollama pull llama3.2`. To reach Ollama from another device on your network,
   set `OLLAMA_HOST=0.0.0.0` before starting it (default port 11434).
2. **The GitHub repo** is `https://github.com/opensurr/zen` (public, so the raw links
   can download). Upload this folder there with the same file names.
3. **Run the loader in your executor:**
   ```lua
   loadstring(game:HttpGet("https://raw.githubusercontent.com/opensurr/zen/main/loader.lua"))()
   ```
   On the first run ZenAI creates `ZenAI/config.json` in your executor's workspace
   and downloads the logo and icons into `ZenAI/assets`.
4. **Configure** in the window: tap the model name at the bottom (or the
   settings icon). Set the server IP, port, model and persona, then **Save and test**.
   The values are written to `ZenAI/config.json`.

## config.json

```json
{
  "server": { "ip": "192.168.1.20", "port": 11434, "https": false },
  "model": "llama3.2",
  "persona": "helpful",
  "personas": {
    "helpful": { "name": "Helpful", "prompt": "..." },
    "coder":   { "name": "Coder",   "prompt": "..." }
  },
  "theme": "dark",
  "image": { "url": "http://127.0.0.1:7860", "steps": 10, "width": 1024, "height": 768, "cfgScale": 2.0, "negative": "..." },
  "assetsBaseUrl": "https://raw.githubusercontent.com/opensurr/zen/main/",
  "timeoutSeconds": 120
}
```

- `server.ip`: the computer that runs Ollama. Use `127.0.0.1` when Ollama runs on the same PC as Roblox.
- `server.port`: 11434 is Ollama's default.
- `persona`: which entry of `personas` is used. Add your own personas by copying an entry.

## Controls

- **Desktop and tablet:** the window floats. Drag the top bar to move it (it stays on screen).
  The history column sits on the left; the menu icon hides it.
- **Phone:** the window is full screen. The menu icon slides the history over the chat.
- Theme button (sun/moon): switches between dark and light. The choice is saved in config.json.
- Settings (gear icon): server, port, HTTPS, model, persona, image server, size, steps, negative prompt.
- New chat (+ icon). Tap a chat in the history to open it. The bin icon deletes it.
- Enter sends. Tap the "Chat / Image" pill to switch the composer. `/image a red fox` makes a picture directly.
- Right Shift shows or hides the window (keyboard).
- Copy icon under a reply copies it (needs `setclipboard`).
- Icons fill from the bottom when you point at them, and drain when you leave.
- While the model answers, a "Generating…" card fills and sweeps with a pulsing edge, the same
  animation as the desktop image generation. Roblox does not create pictures.

## Requirements and limits

- An executor that provides `syn.request`, `http.request`, `request` or `fluxus.request`,
  and file functions (`readfile`, `writefile`, `isfile`, `makefolder`) and
  `getcustomasset` for the icons. Without file functions the window still works, but
  the icons and the config are not saved.
- Roblox can only reach your Ollama server if the executor's HTTP function can reach the IP.
  Use a LAN address (for example `192.168.x.x`) for another device.
- **SSL connect error:** Ollama and Automatic1111 speak plain HTTP. Keep **HTTPS off** in Settings.
  If you paste `https://` into the server box, it is switched to HTTP for local addresses
  (192.168.x.x, 10.x.x.x, 172.16-31.x.x, 127.x.x.x, localhost) and the request is retried once.
- **Pictures** need Automatic1111 running with `--api` (default port 7860). Local Dream uses a
  different API and is not supported by this Roblox client yet.
- The window looks like the ZenAI site (dark and light, history column, the same heading and
  composer), but it is drawn with Roblox UI, so spacing and fonts differ slightly.
- Replies are not streamed, so long answers appear all at once after the model finishes.
- This is a Roblox client. It is not a local program: run it with an executor inside Roblox.

## Licences

Remix Icon is licensed under Apache-2.0 (https://github.com/Remix-Design/RemixIcon).

