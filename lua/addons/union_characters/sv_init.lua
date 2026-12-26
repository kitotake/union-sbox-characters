UnionFramework.Modules.Initialize("union_characters", "server", function()
	local Characters = UnionFramework.Characters
	UnionFramework.Services.Register("union_characters", "characters", Characters)
	-- Characters stay in memory for a returning player; the selection does not.
	-- The hooks must return nothing, or the other hooks of the event would be skipped.
	for _, event in ipairs({ "PlayerDisconnected", "PlayerInitialSpawn" }) do
		hook.Add(event, "union_characters.deselect", function(ply)
			Characters.Deselect(ply)
		end)
	end
	Characters.RegisterEndpoints()
	UnionFramework.Log.Info("characters", "server service ready (in-memory, not persistent)")
end)
