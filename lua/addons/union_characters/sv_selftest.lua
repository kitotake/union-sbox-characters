-- Scenarios run in the real runtime (rp union_char_selftest) on an isolated store with fake accounts.
local Characters = UnionFramework.Characters

function Characters.SelfTest(report)
	local S = Characters._newService(function(p) return p.account end)
	local a, b = { account = "test-a" }, { account = "test-b" }
	local passed, failed = 0, 0
	local function check(label, ok)
		if ok then passed = passed + 1 else failed = failed + 1; report("ÉCHEC : " .. label) end
	end
	local function err(_, e) return e end

	local one = S.Create(a, { firstName = " Éloïse ", lastName = "O’Brien", accountId = "test-b" })
	check("création avec accents", one and one.firstName == "Éloïse" and one.accountId == "test-a")
	if not one then return false, report("arrêt : création impossible") end
	for _, bad in ipairs({ "A", "R2D2", "Jean--Luc", "-Paul", "Paul-", string.rep("a", 25), 12 }) do
		check("prénom refusé " .. tostring(bad), err(S.Create(a, { firstName = bad, lastName = "Martin" })) == "invalid_first_name")
	end
	check("requête absente", err(S.Create(a, nil)) == "invalid_request")
	check("date impossible", err(S.Update(a, one.id, { birthDate = "2001-02-29" })) == "invalid_birth_date")
	check("date bissextile", S.Update(a, one.id, { birthDate = "2000-02-29" }) ~= nil)
	check("description trop longue", err(S.Update(a, one.id, { description = string.rep("é", 301) })) == "invalid_description")
	check("modification atomique", S.Update(a, one.id, { firstName = "Zoé", lastName = "4" }) == nil
		and S.Get(a, one.id).firstName == "Éloïse")
	for _, op in ipairs({ "Get", "Select", "Delete", "Update" }) do
		check(op .. " par un autre joueur", err(S[op](b, one.id, { firstName = "Vol" })) == "not_found")
	end
	check("listes séparées", #S.List(a) == 1 and #S.List(b) == 0)
	S.List(a)[1].firstName = "Modifié"
	check("copies", S.Get(a, one.id).firstName == "Éloïse")
	local two = S.Create(a, { firstName = "Jean", lastName = "de La Tour" })
	check("sélection", S.Select(a, one.id) and S.GetActive(a).id == one.id)
	check("changement", S.Select(a, two.id) and S.GetActive(a).id == two.id)
	check("désélection", S.Deselect(a) and err(S.GetActive(a)) == "none_selected")
	S.Select(a, two.id)
	check("suppression de l'actif", S.Delete(a, two.id) and err(S.GetActive(a)) == "none_selected" and #S.List(a) == 1)
	S.Create(a, { firstName = "Ana", lastName = "Deux" })
	S.Create(a, { firstName = "Ana", lastName = "Trois" })
	check("limite", err(S.Create(a, { firstName = "Ana", lastName = "Trop" })) == "limit_reached")

	report("auto-test : " .. passed .. " réussis, " .. failed .. " échecs")
	return failed == 0
end
