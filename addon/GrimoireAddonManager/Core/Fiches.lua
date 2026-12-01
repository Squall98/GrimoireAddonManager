-- Accès aux fiches d'add-ons : fiches livrées (Donnees\Fiches.lua), recouvertes par les fiches importées
-- (sauvegardes du compte : compte.fiches.importees, voir Partage\Fiches.lua). Les modifications faites en jeu
-- (Fiche\Modele.lua) passent encore par-dessus.
local _, ns = ...
local F = {}
ns.Fiches = F

local function compter(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

F.cache = {} -- dossier -> fiche fusionnée (livrée + importée)

function F.vider() F.cache = {} end

-- Fiches importées du compte (table dossier -> { fr, en, curseforge, categories, utilite, verifie, date }) ou nil.
function F.importees()
	local c = ns.Reglages and ns.Reglages.compte
	return c and c.fiches and c.fiches.importees or nil
end

function F.livree(dossier) return ns.donnees.fiches[dossier] end

function F.importee(dossier)
	local i = F.importees()
	return i and i[dossier] or nil
end

function F.nombreImportees()
	local i = F.importees()
	return i and compter(i) or 0
end

-- Fiche à utiliser : la livrée, recouverte champ par champ par l'importée s'il y en a une.
function F.obtenir(dossier)
	local imp = F.importee(dossier)
	local base = ns.donnees.fiches[dossier]
	if not imp then return base end
	if F.cache[dossier] then return F.cache[dossier] end
	local cfg = ns.donnees.reglages.partage
	local f = base and ns.Reglages.copie(base) or ns.Reglages.copie(cfg.fiche_vide)
	for _, code in ipairs(cfg.langues_fiche) do
		if imp[code] then
			f[code] = f[code] or {}
			for champ, v in pairs(imp[code]) do f[code][champ] = v end
		end
	end
	for _, champ in ipairs(cfg.champs_simples) do
		if imp[champ] ~= nil then f[champ] = ns.Reglages.copie(imp[champ]) end
	end
	f.importee = true
	F.cache[dossier] = f
	return f
end

function F.nombre() return compter(ns.donnees.fiches) end
function F.nombreCategories() return compter(ns.donnees.categories) end
function F.nombreProfils() return compter(ns.donnees.profils) end

-- Texte de la fiche dans la langue courante : { resume, commandes, remarques } ou nil si pas de fiche.
function F.texte(dossier)
	local f = F.obtenir(dossier)
	if not f then return nil end
	return f[ns.Langue.codeFiche()] or f[ns.Langue.codeFiche(ns.donnees.reglages.langue.repli)]
end

-- Résumé affichable : le texte de la fiche, ou « pas encore de fiche » (2e valeur : false).
function F.resume(dossier)
	local t = F.texte(dossier)
	if t and t.resume and t.resume ~= "" then return t.resume, true end
	return ns.T("fiche.absente"), false
end

-- Nom d'affichage d'une catégorie dans la langue courante.
function F.nomCategorie(id)
	local c = ns.donnees.categories[id]
	if not c then return id end
	return c[ns.Langue.codeFiche()] or c.en or id
end
