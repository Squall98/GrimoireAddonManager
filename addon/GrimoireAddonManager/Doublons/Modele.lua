-- Doublons : paires d'add-ons qui se recoupent (donnees/fiches/doublons.json), avec l'add-on conseillé (ou « au choix »,
-- ou « garder les deux »), pourquoi, et ce que chacun a en plus de l'autre. Seules les paires dont les deux add-ons sont
-- installés comptent. Activer / désactiver passe par la liste (Liste/Modele.lua) : rien n'est jamais supprimé.
local _, ns = ...
local D = {}
ns.Doublons = D

local function ui() return ns.donnees.reglages.interface.doublons end

-- Toutes les paires dont les deux add-ons sont installés, dans l'ordre du fichier.
function D.paires()
	local res = {}
	for _, bloc in ipairs(ns.donnees.doublons or {}) do
		local ok = #bloc.entre == 2
		for _, n in ipairs(bloc.entre) do
			if not ns.Liste.parNom(n) then ok = false end
		end
		if ok then res[#res + 1] = bloc end
	end
	return res
end

-- Paires où figure cet add-on (autre add-on installé).
function D.pairesDe(nom)
	local res = {}
	for _, bloc in ipairs(D.paires()) do
		if bloc.entre[1] == nom or bloc.entre[2] == nom then res[#res + 1] = bloc end
	end
	return res
end

function D.parId(id)
	for _, bloc in ipairs(D.paires()) do
		if bloc.id == id then return bloc end
	end
end

function D.autre(bloc, nom)
	if bloc.entre[1] == nom then return bloc.entre[2] end
	return bloc.entre[1]
end

-- Nom affiché d'un add-on (son titre officiel, lu dans son .toc).
function D.titre(nom)
	local e = ns.Liste.parNom(nom)
	return e and e.titre or nom
end

-- Un texte de la paire dans la langue des fiches (repli : anglais). champ = texte | pourquoi
function D.texte(bloc, champ)
	local code = ns.Langue.codeFiche()
	local t = bloc[code] or bloc.en or {}
	if type(t) ~= "table" then return t end
	return t[champ] or (bloc.en and bloc.en[champ]) or ""
end

-- Ce que cet add-on a en plus de l'autre.
function D.plus(bloc, nom)
	local code = ns.Langue.codeFiche()
	local t = (bloc[code] and bloc[code].plus) or (bloc.en and bloc.en.plus) or {}
	return t[nom] or ""
end

-- « choix », « les_deux » ou le dossier de l'add-on conseillé.
function D.conseil(bloc) return bloc.conseil or "choix" end

function D.estConseille(bloc, nom) return D.conseil(bloc) == nom end

-- Phrase courte du conseil : « Conseillé : X », « Au choix : un seul actif à la fois », « Garder les deux ».
function D.phraseConseil(bloc)
	local c = D.conseil(bloc)
	if c == "les_deux" then return ns.T("doublon.conseil.les_deux") end
	if c == "choix" then
		return ns.T(bloc.un_seul and "doublon.conseil.choix_un" or "doublon.conseil.choix")
	end
	return ns.T("doublon.conseil.addon", D.titre(c))
end

function D.lesDeuxActifs(bloc)
	return ns.Liste.actif(bloc.entre[1]) and ns.Liste.actif(bloc.entre[2])
end

-- Les deux sont activés alors qu'un seul devrait l'être.
function D.alerte(bloc)
	return bloc.un_seul and D.lesDeuxActifs(bloc) or false
end

-- Marque « ⚠ » (texture du jeu : la police n'a pas le caractère).
function D.marque() return ui().marque end

-- Ligne courte pour un add-on : « ⚠ Doublon avec X · Conseillé : Y ».
function D.ligneCourte(bloc, nom)
	return ns.T("doublon.avec", D.marque(), D.titre(D.autre(bloc, nom)), D.phraseConseil(bloc))
end

------------------------------------------------------------------ actions (jamais de suppression)
-- Active l'add-on et ce dont il a besoin (le principal d'un module) ; une seule entrée dans l'historique.
function D.activer(nom)
	local on = ns.Actions and ns.Actions.avecDependances({ nom }) or { nom }
	return ns.Liste.lot(on, {})
end

-- Désactive l'add-on (et ses modules s'il est principal).
function D.desactiver(nom) return ns.Liste.basculer(nom, false) end

function D.basculer(nom)
	if ns.Liste.actif(nom) then return D.desactiver(nom) end
	return D.activer(nom)
end

-- Garde seulement `nom` des deux (l'autre est désactivé) ; une seule entrée dans l'historique.
function D.seulement(bloc, nom)
	local on = ns.Actions and ns.Actions.avecDependances({ nom }) or { nom }
	return ns.Liste.lot(on, { D.autre(bloc, nom) })
end
