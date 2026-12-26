-- Run from the repository root: lua5.1 tests/characters_spec.lua
-- The game API is mocked: this is not an s&box test.
local path = "lua/addons/union_characters/"
local hooks, commands, receive, sent = {}, {}, nil, nil
local function load(latin1)
	UnionFramework = { Characters = {}, Log = { Info = function() end },
		Services = { Register = function() end },
		Modules = { Initialize = function(_, _, fn) fn() end } }
	for _, file in ipairs({ "sv_characters", "sv_commands", "sv_selftest", "sv_init" }) do
		local src = io.open(path .. file .. ".lua"):read("*a")
		if latin1 then -- one unit per character, as in a UTF-16 runtime
			src = src:gsub("\226\128\153", "'"):gsub("\195([\128-\191])", function(c) return string.char(c:byte() + 64) end)
		end
		assert(loadstring(src, file))()
	end
	return UnionFramework.Characters
end
hook = { Add = function(event, _, fn) hooks[event] = fn end }
concommand = { Add = function(name, fn) commands[name] = fn end }
net = { Receive = function(_, fn) receive = fn end, Send = function(_, _, data) sent = data end }
function IsValid(o) return o ~= nil and o:IsValid() end
local function player(id, bot)
	return { IsValid = function() return true end, IsBot = function() return bot == true end,
		SteamID = function() return id end, ChatPrint = function() end, IsListenServerHost = function() return true end }
end

local C = load()
assert(C.SelfTest(print))
local a, b = player("76561190000000001"), player("76561190000000002")
for _, bad in ipairs({ player(""), player("0"), player("bot_1"), player(76561190000000001) }) do
	assert(select(2, C.List(bad)) == "account_unavailable")
end
assert(select(2, C.List(player("1", true))) == "invalid_player" and select(2, C.List(nil)) == "invalid_player")

commands.union_char_create(a, "", { "Noé", "Martin", "1990-05-04" })
local id = C.List(a)[1].id
receive(b, { action = "select", characterId = id, requestId = 1, accountId = "76561190000000001" })
assert(sent.ok == false and sent.error == "not_found" and sent.requestId == 1)
receive(a, { action = "select", characterId = id })
assert(sent.ok and sent.data.accountId == nil)
receive(a, "garbage"); assert(sent.error == "invalid_request")
receive(a, { action = "drop" }); assert(sent.error == "unknown_action")

-- Disconnect, then reconnect with a new handle for the same account.
assert(hooks.PlayerDisconnected(a) == nil)
local again = player("76561190000000001")
hooks.PlayerInitialSpawn(again)
assert(#C.List(again) == 1 and select(2, C.GetActive(again)) == "none_selected")

assert(load(true).SelfTest(print))
print("OK")
