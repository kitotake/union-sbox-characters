-- Server entry points. The player is always the one the runtime passes in, never a field of the request.
local Characters = UnionFramework.Characters

local function withoutAccount(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for k, v in pairs(value) do
		if k ~= "accountId" then out[k] = withoutAccount(v) end
	end
	return out
end

local ACTIONS = {
	list = function(ply) return Characters.List(ply) end,
	getActive = function(ply) return Characters.GetActive(ply) end,
	create = function(ply, q) return Characters.Create(ply, q.data) end,
	update = function(ply, q) return Characters.Update(ply, q.characterId, q.data) end,
	delete = function(ply, q) return Characters.Delete(ply, q.characterId) end,
	select = function(ply, q) return Characters.Select(ply, q.characterId) end,
	deselect = function(ply) return Characters.Deselect(ply) end,
}

-- Contract for a future UI: { action, requestId, characterId?, data? } -> { requestId, ok, data?, error? }
function Characters.HandleRequest(ply, request)
	if type(request) ~= "table" then return { ok = false, error = "invalid_request" } end
	local requestId = type(request.requestId) == "number" and request.requestId or nil
	local action = type(request.action) == "string" and ACTIONS[request.action]
	if not action then return { requestId = requestId, ok = false, error = "unknown_action" } end
	local result, err = action(ply, request)
	if not result then return { requestId = requestId, ok = false, error = err } end
	return { requestId = requestId, ok = true, data = withoutAccount(result) }
end

local function say(ply, text)
	if ply and IsValid(ply) then ply:ChatPrint(text) end
	print("[union_characters] " .. text)
end

local function show(ply, c)
	say(ply, c.id .. " : " .. c.firstName .. " " .. c.lastName .. " " .. c.birthDate .. " " .. c.description)
end

-- name -> function(ply, args) returning result, error
local COMMANDS = {
	list = function(ply) return Characters.List(ply) end,
	active = function(ply) return Characters.GetActive(ply) end,
	create = function(ply, a) return Characters.Create(ply, { firstName = a[1], lastName = a[2], birthDate = a[3] }) end,
	rename = function(ply, a) return Characters.Update(ply, a[1], { firstName = a[2], lastName = a[3] }) end,
	describe = function(ply, a) return Characters.Update(ply, a[1], { description = table.concat(a, " ", 2) }) end,
	select = function(ply, a) return Characters.Select(ply, a[1]) end,
	deselect = function(ply) return Characters.Deselect(ply) end,
	delete = function(ply, a) return Characters.Delete(ply, a[1]) end,
}

function Characters.RegisterEndpoints()
	for name, run in pairs(COMMANDS) do
		concommand.Add("union_char_" .. name, function(ply, _, args)
			local result, err = run(ply, args or {})
			if not result then say(ply, "Erreur : " .. tostring(err))
			elseif result == true then say(ply, "OK")
			elseif result.id then show(ply, result)
			else
				say(ply, #result .. " personnage(s)")
				for _, c in ipairs(result) do show(ply, c) end
			end
		end)
	end

	concommand.Add("union_char_whoami", function(ply)
		if not ply or not IsValid(ply) then return say(ply, "commande à lancer par un joueur") end
		local id = ply:SteamID()
		say(ply, "SteamID() = " .. tostring(id) .. " (" .. type(id) .. ")")
	end)

	concommand.Add("union_char_selftest", function(ply)
		if ply and IsValid(ply) and not ply:IsListenServerHost() then return say(ply, "réservé à l'hôte") end
		Characters.SelfTest(function(text) say(ply, text) end)
	end)

	net.Receive("union_characters.request", function(ply, request)
		net.Send("union_characters.response", ply, Characters.HandleRequest(ply, request))
	end, { burst = 5, rate = 2 })
end
