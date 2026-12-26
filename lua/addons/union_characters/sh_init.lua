UnionFramework.Modules.Register("union_characters", {
	version = "0.1.0",
	apiVersion = UnionFramework.API_VERSION,
	dependencies = { "union_framework" },
})

UnionFramework.Characters = UnionFramework.Characters or {}

UnionFramework.Modules.Initialize("union_characters", "shared", function()
	UnionFramework.Log.Info("characters", "shared module ready")
end)
