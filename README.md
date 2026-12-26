# Union s&box Characters

Character identity and lifecycle for Union-RP (Roleplay Lua framework for s&box).

## Status

Server logic and standalone tests are included, but they have not been run in this session. It is **not validated in game**: see the checklist below. Storage is **in memory only**: a server restart or Lua reload loses everything, and ids (`mem-1`, ...) are reused.

## Installation

1. Have `union_framework` (API `0.1.x`) installed as `roleplay/lua/addons/union_framework/` in the server data folder.
2. Copy `lua/addons/union_characters/` to `roleplay/lua/addons/union_characters/`.
3. Start the `unionrp` gamemode. `rp_addons` shows whether the add-on loaded, and why not.

## Integration

- Add-on id `union_characters`, namespace `UnionFramework.Characters`, gamemode `unionrp`.
- Server service id `characters`, available through `UnionFramework.Services.Get("characters")` after initialization.
- Account key: `ply:SteamID()` (`SteamID64()` only if the former is missing). No separate authentication.
- Keep account identity, character identity, and character-owned state distinct.

## Server API

| Function | Success | Failure |
| --- | --- | --- |
| `Create(ply, data)` | character | `nil, reason` |
| `Update(ply, id, changes)` | character, all or nothing | `nil, reason` |
| `List(ply)` | characters, oldest first | `nil, reason` |
| `Get(ply, id)` | character | `nil, reason` |
| `Select(ply, id)` | character (replaces the selection) | `nil, reason` |
| `GetActive(ply)` | character | `nil, reason` |
| `Deselect(ply)` | `true` | `false, reason` |
| `Delete(ply, id)` | `true` | `false, reason` |

A character is a copy: `{ id, accountId, firstName, lastName, birthDate, description }`.

```lua
local Characters = UnionFramework.Characters
local c, reason = Characters.Create(ply, { firstName = "Éloïse", lastName = "Martin", birthDate = "1990-05-04" })
if not c then return ply:ChatPrint(reason) end
Characters.Select(ply, c.id)
Characters.Update(ply, c.id, { description = "Mécanicienne", birthDate = "" }) -- "" clears
```

Reasons: `invalid_player` (bots included), `account_unavailable`, `invalid_request`, `invalid_first_name`, `invalid_last_name`, `invalid_birth_date`, `invalid_description`, `limit_reached`, `not_found` (also another player's character), `none_selected`, `unknown_action`.

## Console commands (in-game testing)

```
rp union_char_selftest            (host or server console: runs scenarios on an isolated store)
rp union_char_whoami
rp union_char_create Éloïse Martin 1990-05-04
rp union_char_list
rp union_char_select mem-1
rp union_char_active
rp union_char_rename mem-1 Zoé Martin
rp union_char_describe mem-1 Mécanicienne au port
rp union_char_deselect
rp union_char_delete mem-1
```

## Request contract (future UI)

`Characters.HandleRequest(ply, { action, requestId, characterId, data })` returns `{ requestId, ok, data, error }`; actions: `list`, `create`, `update`, `delete`, `select`, `deselect`, `getActive`. It is exposed on the net message `union_characters.request` (burst 5, rate 2), answered on `union_characters.response`. `ply` comes from `net.Receive`; `accountId` is never sent back. No client sender is written yet.

## Rules and limits

- 3 characters per account (`Characters.Config.maxPerAccount`).
- Names: 2 to 24 characters; Latin letters with French accents, single spaces, apostrophes or hyphens between letters. Decomposed (non-NFC) accents are rejected.
- Birth date: optional `YYYY-MM-DD`, years 1900 to 2010 (`minBirthYear`, `maxBirthYear`).
- Description: optional, 300 characters, no line breaks or emoji.
- No name uniqueness or word filter.
- Disconnecting clears the selection; the characters are kept for the same account until restart.

## React demo (`ui-demo/`)

Standalone browser demo with fictional data, **not connected to the game**. `src/services/characterService.ts` is the interface a future bridge would implement. Node.js 20.19+ or 22.12+:

```sh
cd ui-demo
npm install
npm run dev
npm run build
```

Whether the game runtime can display a web page is unconfirmed; its documentation describes Lua panels and CSS.

## Tests

`lua5.1 tests/characters_spec.lua`

## In-game validation checklist (all pending)

- [ ] `rp_addons` shows `union_characters` loaded; the `union_framework` calls used (`Modules.Register`, `Modules.Initialize`, `Log.Info`, `API_VERSION`) exist.
- [ ] `rp union_char_selftest` reports 0 failures.
- [ ] `rp union_char_whoami` shows a stable string, identical after reconnecting.
- [ ] Commands work from a joined client, not only the host; accents and `’` survive the console.
- [ ] Two real players cannot read or change each other's characters.
- [ ] Disconnect and reconnect: list kept, `active` returns `none_selected`.
- [ ] A client net request is received as a table and answered (needs a small client sender).

References: https://sboxroleplaydev.github.io/Documentation/
