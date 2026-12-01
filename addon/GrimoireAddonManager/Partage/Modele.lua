-- Partage : ce qui est commun aux imports (plan de changements, aperçu, application, copie d'avant et annulation).
-- Un plan = { genre, sections = { { id, changements = { { sorte, texte, faire } }, identiques } }, ignores = { textes } }.
-- Rien ne change avant « appliquer » ; appliquer garde d'abord une copie de l'état d'avant (compte.partage.avant).
local _, ns = ...
local PM = {}
ns.Partage = PM

local function cfg() return ns.donnees.reglages.partage end

local function stock()
	local c = ns.Reglages.compte
	c.partage = c.partage or {}
	return c.partage
end

------------------------------------------------------------------ plan
function PM.nouveauPlan(genre)
	return { genre = genre, sections = {}, ignores = {}, par_id = {} }
end

-- Section du plan (créée au besoin, dans l'ordre donné par `ordre`).
function PM.section(plan, id, libelle)
	if not plan.par_id[id] then
		local s = { id = id, changements = {}, identiques = 0, libelle = libelle }
		plan.par_id[id] = s
		plan.sections[#plan.sections + 1] = s
	end
	return plan.par_id[id]
end

-- Nom d'une section dans l'aperçu et sur sa case.
function PM.nomSection(s) return s.libelle or ns.T("partage.section." .. s.id) end

-- sorte : "ajout", "modif" ou "retrait" ; texte : ligne d'aperçu ; faire : fonction qui applique.
function PM.changer(plan, id, sorte, texte, faire, libelle)
	local s = PM.section(plan, id, libelle)
	s.changements[#s.changements + 1] = { sorte = sorte, texte = texte, faire = faire }
end

function PM.identique(plan, id, libelle)
	local s = PM.section(plan, id, libelle)
	s.identiques = s.identiques + 1
end

function PM.ignorer(plan, texte)
	plan.ignores[#plan.ignores + 1] = texte
end

local function compter(s)
	local n = { ajout = 0, modif = 0, retrait = 0 }
	for _, c in ipairs(s.changements) do n[c.sorte] = n[c.sorte] + 1 end
	return n
end

function PM.nombreChangements(plan, choix)
	local n = 0
	for _, s in ipairs(plan.sections) do
		if not choix or choix[s.id] ~= false then n = n + #s.changements end
	end
	return n
end

-- Lignes de l'aperçu (au plus `partage.apercu_max`) : une en-tête par section, puis ses changements.
function PM.apercu(plan, choix)
	local res = {}
	local max = ns.Reglages.lire("partage.apercu_max")
	local coupe = 0
	local function ajouter(t)
		if #res < max then res[#res + 1] = t else coupe = coupe + 1 end
	end
	if #plan.sections == 0 then ajouter(ns.T("partage.apercu_rien")) end
	for _, s in ipairs(plan.sections) do
		local n = compter(s)
		local pris = not choix or choix[s.id] ~= false
		ajouter(ns.T(pris and "partage.apercu_section" or "partage.apercu_section_off",
			PM.nomSection(s), n.ajout, n.modif, n.retrait, s.identiques))
		if pris then
			for _, c in ipairs(s.changements) do ajouter(ns.T("partage.sorte." .. c.sorte) .. " " .. c.texte) end
		end
	end
	for _, t in ipairs(plan.ignores) do ajouter(ns.T("partage.ignore", t)) end
	if coupe > 0 then res[#res + 1] = ns.T("partage.apercu_coupe", coupe) end
	return res
end

------------------------------------------------------------------ copie d'avant, annulation
-- Une copie par famille (réglages / fiches) : annuler un import de fiches ne défait pas un import de profils fait
-- après, et l'inverse. Chaque famille ne copie que les parties qu'elle touche (chemins « a.b » du compte).
local function famille(genre) return cfg().famille_de[genre] end
PM.famille = famille

local function lireChemin(racine, chemin)
	local n = racine
	for cle in string.gmatch(chemin, "[^%.]+") do
		if type(n) ~= "table" then return nil end
		n = n[cle]
	end
	return n
end

local function ecrireChemin(racine, chemin, valeur)
	local morceaux = {}
	for cle in string.gmatch(chemin, "[^%.]+") do morceaux[#morceaux + 1] = cle end
	local n = racine
	for i = 1, #morceaux - 1 do
		n[morceaux[i]] = n[morceaux[i]] or {}
		n = n[morceaux[i]]
	end
	n[morceaux[#morceaux]] = valeur
end

local function copies()
	local s = stock()
	-- sauvegarde de la v1.3.0 (une seule copie de tout) : abandonnée, elle ne sait pas se défaire par famille
	if s.avant and s.avant.donnees then s.avant = nil end
	s.avant = s.avant or {}
	return s.avant
end

function PM.garderAvant(genre)
	local fam = famille(genre)
	local c = ns.Reglages.compte
	local parties = {}
	for i, chemin in ipairs(cfg().familles[fam]) do
		parties[i] = { chemin = chemin, valeur = ns.Reglages.copie(lireChemin(c, chemin)) }
	end
	copies()[fam] = { genre = genre, date = date(cfg().format_date), parties = parties }
end

-- Copie d'avant de la famille donnée (« reglages » ou « fiches »), ou nil.
function PM.avant(fam) return copies()[fam] end

-- Remet l'état d'avant le dernier import de cette famille. Renvoie vrai, ou faux s'il n'y a rien à annuler.
function PM.annuler(fam)
	local a = copies()[fam]
	if not a then return false end
	local c = ns.Reglages.compte
	for _, p in ipairs(a.parties) do ecrireChemin(c, p.chemin, ns.Reglages.copie(p.valeur)) end
	copies()[fam] = nil
	ns.Reglages.init()
	ns.Journal.ecrire("info", "journal.partage_annule", ns.T("partage.genre." .. a.genre), a.date)
	PM.apresChangement(true)
	return true
end

-- Applique les sections choisies (choix[id] == false = laissée de côté). Renvoie le nombre de changements faits.
function PM.appliquer(plan, choix)
	local n = PM.nombreChangements(plan, choix)
	if n == 0 then return 0 end
	PM.garderAvant(plan.genre)
	local options = false
	for _, s in ipairs(plan.sections) do
		if not choix or choix[s.id] ~= false then
			for _, ch in ipairs(s.changements) do ch.faire() end
			if s.id == cfg().section_options then options = true end
		end
	end
	ns.Journal.ecrire("info", "journal.partage_applique", ns.T("partage.genre." .. plan.genre), n)
	PM.apresChangement(options)
	return n
end

-- Tout ce qui dépend des sauvegardes est remis à jour (fiches, liste, profils, options, fenêtres ouvertes).
function PM.apresChangement(options)
	if ns.Fiches.vider then ns.Fiches.vider() end
	if ns.Liste.majFiches then ns.Liste.majFiches() end
	if options and ns.Options then
		for _, apres in ipairs(cfg().suites_options) do ns.Options.suite(apres) end
	end
	if ns.Options then ns.Options.toutRafraichir() end
	if ns.ProfilsUI then ns.ProfilsUI.surChangement() end
end
