-- Sous-commande « comparer » : ouvre la vue Comparer (sans mot : la première paire ; avec un nom d'add-on : sa paire).
-- « comparer liste » écrit toutes les paires et leur conseil dans le chat.
local _, ns = ...

local function est(mot, cle)
	mot = string.lower(mot or "")
	for _, code in ipairs(ns.Langue.disponibles()) do
		local t = ns.Langue.texte(code, cle)
		if t and string.lower(t) == mot then return true end
	end
	return false
end

function ns.Commandes.sous.comparer(reste)
	local D = ns.Doublons
	local mot = string.match(reste or "", "^%s*(.-)%s*$") or ""
	if mot == "" then
		ns.Comparer.ouvrir()
		return
	end
	if est(mot, "arg.liste") then
		local paires = D.paires()
		if #paires == 0 then ns.dire(ns.T("comparer.aucune")) return end
		ns.dire(ns.T("comparer.liste_titre", #paires))
		for _, bloc in ipairs(paires) do
			ns.dire(ns.T("comparer.liste_ligne", D.titre(bloc.entre[1]), D.titre(bloc.entre[2]), D.phraseConseil(bloc)))
		end
		return
	end
	local e = ns.Actions and ns.Actions.trouver(mot)
	local nom = e and e.nom
	if not nom then
		ns.dire(ns.T("comparer.inconnu", mot))
		return
	end
	if #D.pairesDe(nom) == 0 then
		ns.dire(ns.T("comparer.sans_doublon", D.titre(nom)))
		return
	end
	ns.Comparer.ouvrir(nom)
end
