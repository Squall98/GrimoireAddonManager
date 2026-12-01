-- Partage « pour IA » : un prompt prêt à coller dans une IA (add-ons installés + fiches actuelles + consignes et format),
-- puis l'import strict du bloc de fiches qu'elle rend. Format du bloc :
--   ENTETE:version / [Dossier] / langue.champ=texte (\n = retour à la ligne) / champ=valeur / FIN
-- Les lignes qui commencent par # et les clôtures ``` sont ignorées. Rien n'est exécuté : chaque valeur est vérifiée.
local _, ns = ...
local PF = {}
ns.PartageFiches = PF

local X = ns.PartageFormat
local PM = ns.Partage
local function cfg() return ns.donnees.reglages.partage end

local function stock()
	local c = ns.Reglages.compte
	c.fiches = c.fiches or {}
	return c.fiches
end

------------------------------------------------------------------ champs du bloc
-- Clés permises : « fr.resume », « en.commandes »… puis les champs simples (lien, catégories, utilité, date).
function PF.cles()
	local c = cfg()
	local res = {}
	for _, code in ipairs(c.langues_fiche) do
		for _, champ in ipairs(c.champs_texte) do
			res[#res + 1] = { cle = code .. c.point .. champ, langue = code, champ = champ, section = code }
		end
	end
	for _, champ in ipairs(c.champs_simples) do
		res[#res + 1] = { cle = champ, champ = champ, section = c.section_de[champ] }
	end
	return res
end

local function parCle()
	local res = {}
	for _, k in ipairs(PF.cles()) do res[k.cle] = k end
	return res
end

local function versBloc(v)
	return (string.gsub(tostring(v or ""), "\n", cfg().saut_ligne))
end

local function depuisBloc(v)
	return (string.gsub(v or "", "%" .. string.sub(cfg().saut_ligne, 1, 1) .. string.sub(cfg().saut_ligne, 2), "\n"))
end

-- Valeur actuelle d'une clé dans une fiche (texte, ou liste jointe pour les catégories).
local function valeurDe(fiche, k)
	if not fiche then return "" end
	local v
	if k.langue then
		v = fiche[k.langue] and fiche[k.langue][k.champ]
	else
		v = fiche[k.champ]
	end
	if type(v) == "table" then return table.concat(v, cfg().separateur_liste) end
	if v == nil then return "" end
	return tostring(v)
end

-- Texte modifié en jeu pour cette clé (langue + champ), ou nil.
local function persoDe(nom, k)
	if not k.langue then return nil end
	local perso = stock().textes and stock().textes[nom]
	local m = perso and perso[k.langue]
	return m and m[k.champ]
end

-- Retire un texte modifié en jeu (et ce qui reste vide autour).
local function retirerPerso(nom, k)
	local perso = stock().textes and stock().textes[nom]
	local m = perso and perso[k.langue]
	if not m then return end
	m[k.champ] = nil
	if not next(m) then perso[k.langue] = nil end
	if not next(perso) then stock().textes[nom] = nil end
end

-- Valeur à montrer : celle modifiée en jeu d'abord (même vidée), sinon celle de la fiche.
local function valeurActuelle(e, k)
	local p = persoDe(e.nom, k)
	if p ~= nil then return p end
	return valeurDe(e.fiche, k)
end

------------------------------------------------------------------ le prompt
PF.selection = {} -- add-ons cochés pour la portée « cochés » (non gardé au rechargement)

function PF.coche(nom) return PF.selection[nom] == true end

function PF.cocher(nom, oui)
	if oui then PF.selection[nom] = true else PF.selection[nom] = nil end
end

function PF.nombreCoches()
	local n = 0
	for nom in pairs(PF.selection) do if ns.Liste.parNom(nom) then n = n + 1 end end
	return n
end

-- Les add-ons que le prompt peut citer (tous sauf ce gestionnaire), triés par titre.
function PF.candidats()
	local res = {}
	for _, e in ipairs(ns.Liste.entrees()) do
		if not e.moi then res[#res + 1] = e end
	end
	table.sort(res, function(a, b) return a.cle < b.cle end)
	return res
end

local function entreesVoulues()
	local res = {}
	local portee = ns.Reglages.lire("partage.ia_portee")
	for _, e in ipairs(ns.Liste.entrees()) do
		local pris = true
		if portee == cfg().portee_sans_fiche then pris = not ns.FicheModele.aFiche(e) end
		if portee == cfg().portee_coches then pris = PF.coche(e.nom) end
		if not e.moi and pris then res[#res + 1] = e end
	end
	table.sort(res, function(a, b) return a.nom < b.nom end)
	return res
end
PF.entreesVoulues = entreesVoulues

function PF.prompt()
	local c = cfg()
	local version, _, _, interface = GetBuildInfo()
	local jour = date(c.format_date_verifie)
	local lignes = {}
	local function ajouter(t) lignes[#lignes + 1] = t end
	local entrees = entreesVoulues()
	ajouter(ns.T("partage.ia.intro", #entrees, version, interface))
	ajouter("")
	ajouter(ns.T("partage.ia.titre_regles"))
	local valeurs = {
		version = version, interface = tostring(interface), jour = jour, fin = c.fin_fiches, saut = c.saut_ligne,
		entete = c.entete_fiches .. c.separateur_type .. c.version_fiches, commentaire = c.commentaire,
	}
	for i, r in ipairs(c.ia_regles) do
		local args = {}
		for j, nom in ipairs(r.args) do args[j] = valeurs[nom] end
		ajouter(i .. c.puce_numero .. ns.T("partage.ia.regle." .. r.id, unpack(args)))
	end
	ajouter("")
	ajouter(ns.T("partage.ia.titre_format"))
	ajouter(c.cloture)
	ajouter(c.entete_fiches .. c.separateur_type .. c.version_fiches)
	ajouter(c.section_ouverte .. ns.T("partage.ia.exemple_dossier") .. c.section_fermee)
	for _, k in ipairs(PF.cles()) do ajouter(k.cle .. c.egal .. ns.T("partage.ia.decrit." .. (k.langue and k.champ or k.cle), k.langue and ns.T("partage.ia.langue." .. k.langue) or "")) end
	ajouter(c.fin_fiches)
	ajouter(c.cloture)
	ajouter("")
	ajouter(ns.T("partage.ia.titre_categories"))
	local ids = {}
	for id in pairs(ns.donnees.categories) do ids[#ids + 1] = id end
	table.sort(ids)
	local cats = {}
	for _, id in ipairs(ids) do cats[#cats + 1] = id .. c.egal_categorie .. (ns.donnees.categories[id].en or id) end
	ajouter(table.concat(cats, c.separateur_apercu))
	ajouter(ns.T("partage.ia.utilites", table.concat(ns.donnees.reglages.interface.liste.utilites, c.separateur_apercu)))
	ajouter("")
	ajouter(ns.T("partage.ia.titre_addons", #entrees))
	ajouter(c.cloture)
	ajouter(c.entete_fiches .. c.separateur_type .. c.version_fiches)
	local avec_fiches = ns.Reglages.lire("partage.ia_fiches")
	for _, e in ipairs(entrees) do
		ajouter(c.section_ouverte .. e.nom .. c.section_fermee)
		for _, m in ipairs(c.infos_toc) do
			local v = C_AddOns.GetAddOnMetadata(e.nom, m.meta)
			if m.meta == c.meta_titre then v = e.titre end
			if m.meta == c.meta_notes then v = e.notes end
			if v and v ~= "" then ajouter(c.commentaire .. ns.T("partage.ia.info." .. m.id, X.nettoyer(versBloc(v)))) end
		end
		if e.parent then ajouter(c.commentaire .. ns.T("partage.ia.info.module", e.parent.nom)) end
		if not ns.FicheModele.aFiche(e) then ajouter(c.commentaire .. ns.T("partage.ia.info.sans_fiche")) end
		if avec_fiches and e.fiche then
			for _, k in ipairs(PF.cles()) do
				local v = valeurActuelle(e, k)
				if v ~= "" then ajouter(k.cle .. c.egal .. versBloc(v)) end
			end
		end
	end
	ajouter(c.fin_fiches)
	ajouter(c.cloture)
	ajouter("")
	ajouter(ns.T("partage.ia.fin"))
	ns.Journal.ecrire("info", "journal.partage_prompt", #entrees)
	return table.concat(lignes, "\n"), #entrees
end

------------------------------------------------------------------ lecture stricte du bloc rendu par l'IA
local function valider(k, brut)
	local c = cfg()
	local v = X.nettoyer(depuisBloc(brut))
	v = string.gsub(string.gsub(v, "^%s+", ""), "%s+$", "")
	if v == "" then return nil, true end -- vide = rien à changer
	if k.langue then
		if #v > ns.Reglages.lire("fiche.texte_max") then return nil end
		return v
	elseif k.champ == c.champ_lien then
		for _, motif in ipairs(c.motifs_lien) do
			if string.find(v, motif) then return v end
		end
		return nil
	elseif k.champ == c.champ_categories then
		-- les catégories inconnues et celles en trop sont écartées (et signalées) ; les bonnes passent
		local res, vus, ecartees = {}, {}, {}
		for id in string.gmatch(v, c.motif_liste) do
			id = string.gsub(string.gsub(id, "^%s+", ""), "%s+$", "")
			if not ns.donnees.categories[id] or #res >= c.categories_max then
				ecartees[#ecartees + 1] = id
			elseif not vus[id] then
				vus[id] = true
				res[#res + 1] = id
			end
		end
		if #res == 0 then return nil end
		return res, nil, (#ecartees > 0) and table.concat(ecartees, c.separateur_apercu) or nil
	elseif k.champ == c.champ_utilite then
		for _, u in ipairs(ns.donnees.reglages.interface.liste.utilites) do
			if u == v then return v end
		end
		return nil
	elseif k.champ == c.champ_verifie then
		if string.find(v, c.motif_verifie) then return v end
		return nil
	end
	return nil
end

-- Renvoie { fiches = { [dossier] = { [cle] = valeur } }, ordre = { dossiers }, hors = n, ignores = { { ligne, cle, raison } } }
-- ou nil + clé d'erreur + arguments. Seul ce qui empêche de lire le bloc le fait refuser (en-tête, version, fin, taille) ;
-- une ligne fautive (champ inconnu, valeur refusée, en double…) est seulement écartée et signalée dans l'aperçu.
local function lire(texte)
	local c = cfg()
	local lignes = X.lignes(texte)
	if #lignes > c.lignes_max then return nil, "partage.err.trop_long", c.lignes_max end
	local debut, hors = nil, 0
	for i, l in ipairs(lignes) do
		local entete, version = string.match(l, c.motif_entete)
		if entete == c.entete_fiches then
			version = tonumber(version)
			if not version then return nil, "partage.err.entete", c.entete_fiches end
			if version > c.version_fiches then return nil, "partage.err.version", version, c.version_fiches end
			debut = i
			break
		elseif entete == c.entete_reglages then
			return nil, "partage.err.pas_fiches_mais_reglages"
		elseif l ~= "" and not string.find(l, c.motif_cloture) then
			hors = hors + 1
		end
	end
	if not debut then return nil, "partage.err.entete", c.entete_fiches end
	local cles = parCle()
	local res = { ordre = {}, fiches = {}, hors = hors, ignores = {} }
	local function ecarter(i, cle, raison, detail) res.ignores[#res.ignores + 1] = { ligne = i, cle = cle or "", raison = raison, detail = detail } end
	local actuel, fini = nil, false
	for i = debut + 1, #lignes do
		local l = lignes[i]
		if l == c.fin_fiches then
			fini = true
			for j = i + 1, #lignes do
				if lignes[j] ~= "" and not string.find(lignes[j], c.motif_cloture) then res.hors = res.hors + 1 end
			end
			break
		end
		if l == "" or string.find(l, c.motif_cloture) or string.sub(l, 1, #c.commentaire) == c.commentaire then
			-- rien : ligne vide, clôture ou information
		else
			local dossier = string.match(l, c.motif_section)
			if dossier then
				dossier = string.gsub(string.gsub(dossier, "^%s+", ""), "%s+$", "")
				if #res.ordre >= c.fiches_max then return nil, "partage.err.trop_fiches", c.fiches_max end
				if not X.dossierValide(dossier) then
					ecarter(i, dossier, "dossier")
					actuel = false
				elseif res.fiches[dossier] then
					ecarter(i, dossier, "double")
					actuel = false
				else
					res.fiches[dossier] = {}
					res.ordre[#res.ordre + 1] = dossier
					actuel = dossier
				end
			else
				local cle, brut = string.match(l, c.motif_champ_fiche)
				local k = cle and cles[cle]
				if not cle then
					ecarter(i, string.sub(l, 1, c.extrait_ligne), "ligne")
				elseif actuel == false then
					-- ligne d'une section écartée : déjà signalée avec sa section
				elseif not actuel then
					ecarter(i, cle, "sans_section")
				elseif not k then
					ecarter(i, cle, "champ")
				elseif res.fiches[actuel][cle] ~= nil then
					ecarter(i, cle, "double")
				else
					local v, vide, ecartees = valider(k, brut)
					if v == nil and not vide then
						ecarter(i, actuel .. c.point .. cle, "valeur")
					elseif v ~= nil then
						res.fiches[actuel][cle] = v
						if ecartees then ecarter(i, actuel .. c.point .. cle, "categories", ecartees) end
					end
				end
			end
		end
	end
	if not fini then return nil, "partage.err.fin_fiches", c.fin_fiches end
	if #res.ordre == 0 then return nil, "partage.err.aucune_fiche" end
	return res
end

------------------------------------------------------------------ analyse : du bloc au plan (rien ne change ici)
local function importer(dossier, k, v)
	local s = stock()
	s.importees = s.importees or {}
	local imp = s.importees[dossier] or {}
	s.importees[dossier] = imp
	imp.date = date(cfg().format_date)
	if k.langue then
		imp[k.langue] = imp[k.langue] or {}
		imp[k.langue][k.champ] = v
	else
		imp[k.champ] = ns.Reglages.copie(v)
	end
end

function PF.analyser(texte)
	local lus, err, a1, a2 = lire(texte)
	if not lus then return nil, err, a1, a2 end
	local c = cfg()
	local plan = PM.nouveauPlan(c.genre_fiches)
	for _, id in ipairs(c.sections_fiches) do PM.section(plan, id) end
	local cles = PF.cles()
	if lus.hors > 0 then PM.ignorer(plan, ns.T("partage.ap.hors_bloc", lus.hors)) end
	for _, e in ipairs(lus.ignores) do
		PM.ignorer(plan, ns.T("partage.ap.ligne_ecartee", e.ligne, e.cle, ns.T("partage.raison." .. e.raison, e.detail or "")))
	end
	local perso = stock().textes or {}
	for _, dossier in ipairs(lus.ordre) do
		local valeurs = lus.fiches[dossier]
		if not ns.Liste.parNom(dossier) then
			PM.ignorer(plan, ns.T("partage.ap.absent", dossier))
		elseif dossier == ns.nom then
			PM.ignorer(plan, ns.T("partage.ap.moi", dossier))
		else
			local e = ns.Liste.parNom(dossier)
			local garde = false
			for _, k in ipairs(cles) do
				local v = valeurs[k.cle]
				if v ~= nil then
					-- valeur affichée aujourd'hui (modifiée en jeu d'abord) ; une modification VIDE faite en jeu ne protège
					-- rien : l'import la remplace (elle est retirée en appliquant)
					local ancien = valeurActuelle(e, k)
					local vide_en_jeu = k.langue and ancien == "" and persoDe(dossier, k) ~= nil
					local nouveau = type(v) == "table" and table.concat(v, c.separateur_liste) or v
					if k.langue and not vide_en_jeu and persoDe(dossier, k) ~= nil then garde = true end
					if ancien == nouveau then
						PM.identique(plan, k.section)
					else
						PM.changer(plan, k.section, ancien == "" and "ajout" or "modif",
							ns.T("partage.ap.champ", dossier, k.cle, X.extrait(ancien), X.extrait(nouveau)),
							function()
								importer(dossier, k, v)
								if vide_en_jeu then retirerPerso(dossier, k) end
							end)
					end
				end
			end
			if garde then PM.ignorer(plan, ns.T("partage.ap.perso_garde", dossier)) end
		end
	end
	return plan
end

------------------------------------------------------------------ revenir aux fiches d'origine
function PF.planOrigine()
	local plan = PM.nouveauPlan(cfg().genre_origine)
	PM.section(plan, cfg().section_origine)
	local imp = stock().importees or {}
	local noms = {}
	for nom in pairs(imp) do noms[#noms + 1] = nom end
	table.sort(noms)
	for _, nom in ipairs(noms) do
		PM.changer(plan, cfg().section_origine, "retrait", ns.T("partage.ap.origine", nom, imp[nom].date or ""), function()
			stock().importees[nom] = nil
		end)
	end
	return plan
end
