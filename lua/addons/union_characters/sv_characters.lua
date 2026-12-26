-- Server-only, in-memory character service. Nothing survives a restart or Lua reload.
-- Every function takes the server's player handle: the owner is never read from input.
local Characters = UnionFramework.Characters

Characters.Config = Characters.Config or {}
local Config = Characters.Config
Config.maxPerAccount = Config.maxPerAccount or 3
Config.minBirthYear = Config.minBirthYear or 1900
Config.maxBirthYear = Config.maxBirthYear or 2010

local MIN_NAME, MAX_NAME = 2, 24
local MAX_DESCRIPTION = 300

-- The runtime's string encoding is undocumented: UTF-8 bytes, or one unit per character.
local IS_UTF8 = #"é" == 2

local function codepoints(s)
	local out, i = {}, 1
	while i <= #s do
		local c, size = s:byte(i), 1
		if IS_UTF8 and c >= 128 then
			if c >= 194 and c <= 223 then size, c = 2, c - 192
			elseif c >= 224 and c <= 239 then size, c = 3, c - 224
			else return nil end
			for j = i + 1, i + size - 1 do
				local b = s:byte(j)
				if not b or b < 128 or b > 191 then return nil end
				c = c * 64 + b - 128
			end
		end
		out[#out + 1] = c
		i = i + size
	end
	return out
end

local function isLetter(c)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122)
		or (c >= 192 and c <= 255 and c ~= 215 and c ~= 247) -- Latin-1 letters
		or c == 338 or c == 339 or c == 376 -- OE, oe, Y diaeresis
end

local SEPARATORS = { [32] = true, [39] = true, [45] = true, [8217] = true } -- space ' - ’

local function cleanName(raw)
	if type(raw) ~= "string" or #raw > 200 then return nil end
	local name = raw:gsub("^ +", ""):gsub(" +$", "")
	local cps = codepoints(name)
	if not cps or #cps < MIN_NAME or #cps > MAX_NAME then return nil end
	local previousIsLetter = false
	for _, c in ipairs(cps) do
		if isLetter(c) then previousIsLetter = true
		elseif SEPARATORS[c] and previousIsLetter then previousIsLetter = false
		else return nil end
	end
	if not previousIsLetter then return nil end
	return name
end

-- "" clears the field.
local function cleanBirthDate(raw)
	if raw == "" then return "" end
	if type(raw) ~= "string" or #raw ~= 10 then return nil end
	local y, m, d = raw:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	y, m, d = tonumber(y), tonumber(m), tonumber(d)
	if not y or y < Config.minBirthYear or y > Config.maxBirthYear or m < 1 or m > 12 then return nil end
	local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
	local days = { 31, leap and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
	if d < 1 or d > days[m] then return nil end
	return raw
end

local function cleanDescription(raw)
	if type(raw) ~= "string" or #raw > MAX_DESCRIPTION * 3 then return nil end
	local cps = codepoints(raw)
	if not cps or #cps > MAX_DESCRIPTION then return nil end
	for _, c in ipairs(cps) do
		if c < 32 or c == 127 or (c >= 55296 and c <= 57343) then return nil end
	end
	return raw
end

local FIELDS = {
	{ "firstName", cleanName, "invalid_first_name", true },
	{ "lastName", cleanName, "invalid_last_name", true },
	{ "birthDate", cleanBirthDate, "invalid_birth_date" },
	{ "description", cleanDescription, "invalid_description" },
}

-- Whitelists and validates fields. Anything else in the input (id, accountId...) is ignored.
local function readFields(data, creating)
	if type(data) ~= "table" then return nil, "invalid_request" end
	local out = {}
	for _, field in ipairs(FIELDS) do
		local key, clean, code, required = field[1], field[2], field[3], field[4]
		local raw = data[key]
		if raw == nil and creating then
			if required then return nil, code end
			raw = ""
		end
		if raw ~= nil then
			out[key] = clean(raw)
			if not out[key] then return nil, code end
		end
	end
	return out
end

local function accountOf(ply)
	if not ply or not IsValid(ply) or (ply.IsBot and ply:IsBot()) then return nil, "invalid_player" end
	local getter = ply.SteamID or ply.SteamID64
	local id = getter and getter(ply)
	-- Only a string: a 17-digit number would lose precision.
	if type(id) ~= "string" or #id > 64 or not id:match("^[%w_:%[%]]+$")
		or id == "0" or id:match("^bot_") or id:match("^STEAM_ID") then
		return nil, "account_unavailable"
	end
	return id
end

local function copy(r)
	return { id = r.id, accountId = r.accountId, firstName = r.firstName, lastName = r.lastName,
		birthDate = r.birthDate, description = r.description }
end

-- One isolated in-memory store. The live one is below; the self-test makes its own.
local function newService(resolveAccount)
	local S, records, active, lastId = {}, {}, {}, 0

	local function ownedBy(accountId, characterId)
		local r = type(characterId) == "string" and records[characterId]
		if r and r.accountId == accountId then return r end
	end

	local function listFor(accountId)
		local found = {}
		for _, r in pairs(records) do
			if r.accountId == accountId then found[#found + 1] = r end
		end
		table.sort(found, function(a, b) return a.order < b.order end)
		for i, r in ipairs(found) do found[i] = copy(r) end
		return found
	end

	-- Resolves the owner from the server handle before every operation.
	local function guarded(failure, fn)
		return function(ply, ...)
			local accountId, err = resolveAccount(ply)
			if not accountId then return failure, err end
			return fn(accountId, ...)
		end
	end

	-- Same answer for "missing" and "someone else's", so ids cannot be probed.
	local function owned(failure, fn)
		return guarded(failure, function(accountId, characterId, ...)
			local r = ownedBy(accountId, characterId)
			if not r then return failure, "not_found" end
			return fn(accountId, r, ...)
		end)
	end

	S.Create = guarded(nil, function(accountId, data)
		local fields, err = readFields(data, true)
		if not fields then return nil, err end
		if #listFor(accountId) >= Config.maxPerAccount then return nil, "limit_reached" end
		lastId = lastId + 1
		fields.id, fields.order, fields.accountId = "mem-" .. lastId, lastId, accountId
		records[fields.id] = fields
		return copy(fields)
	end)

	S.List = guarded(nil, listFor)
	S.Get = owned(nil, function(_, r) return copy(r) end)

	S.Update = owned(nil, function(_, r, data)
		local fields, err = readFields(data, false) -- all or nothing
		if not fields then return nil, err end
		for key, value in pairs(fields) do r[key] = value end
		return copy(r)
	end)

	S.Select = owned(nil, function(accountId, r)
		active[accountId] = r.id
		return copy(r)
	end)

	S.Delete = owned(false, function(accountId, r)
		records[r.id] = nil
		if active[accountId] == r.id then active[accountId] = nil end
		return true
	end)

	S.Deselect = guarded(false, function(accountId)
		if not active[accountId] then return false, "none_selected" end
		active[accountId] = nil
		return true
	end)

	S.GetActive = guarded(nil, function(accountId)
		local r = ownedBy(accountId, active[accountId])
		if not r then return nil, "none_selected" end
		return copy(r)
	end)

	return S
end

Characters._newService = newService
for name, fn in pairs(newService(accountOf)) do Characters[name] = fn end
