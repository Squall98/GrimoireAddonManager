-- Sous-commandes « partage » (profils à donner à d'autres joueurs : exporter, annuler) et « ia » (fiches par IA :
-- prompt, annuler, origine). Sans mot : la fenêtre s'ouvre. Les mots sont pris dans les textes (français et anglais).
local _, ns = ...

local function est(mot, cle)
	mot = string.lower(mot or "")
	for _, code in ipairs(ns.Langue.disponibles()) do
		local t = ns.Langue.texte(code, cle)
		if t and string.lower(t) == mot then return true end
	end
	return false
end

local function premierMot(reste) return string.match(reste or "", "^%s*(%S*)") end

function ns.Commandes.sous.partage(reste)
	local W = ns.PartageFenetre
	local mot = premierMot(reste)
	W.ouvrir()
	if mot == "" then return end
	if est(mot, "arg.exporter") then
		W.exporter()
	elseif est(mot, "arg.annuler_import") then
		if not W.annuler() then ns.dire(ns.T("partage.msg.annuler_rien")) end
	else
		ns.dire(ns.T("partage.usage", ns.Commandes.principale() or ""))
	end
end

function ns.Commandes.sous.ia(reste)
	local W = ns.FichesIA
	local mot = premierMot(reste)
	W.ouvrir()
	if mot == "" then return end
	if est(mot, "arg.prompt") then
		W.prompt()
	elseif est(mot, "arg.annuler_import") then
		if not W.annuler() then ns.dire(ns.T("partage.msg.annuler_rien")) end
	elseif est(mot, "arg.origine") then
		W.origine()
	else
		ns.dire(ns.T("ia.usage", ns.Commandes.principale() or ""))
	end
end
