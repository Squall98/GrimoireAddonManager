-- Partage : export et import des réglages (profils, verrous, notes perso, étiquettes, utilité, « à désinstaller »,
-- favoris, options). Format : 1re ligne « ENTETE:version », une ligne par élément « type:champ=valeur;… » (valeurs
-- échappées %XX), dernière ligne « FIN:lignes=n;controle=xxxxxx ». À l'import : tout est vérifié avant de proposer
-- un plan ; rien n'est exécuté.
local _, ns = ...
local PR = {}
ns.PartageReglages = PR

local X = ns.PartageFormat
local PM = ns.Partage
local function cfg() return ns.donnees.reglages.partage end
local function ty() return cfg().types end

------------------------------------------------------------------ options partageables (celles du schéma des options)
local function elementsOptions()
	local res = {}
	for _, g in ipairs(ns.donnees.options.groupes) do
		for _, el in ipairs(g.elements) do
			if el.chemin then res[el.chemin] = el end
		end
	end
	return res
end
PR.elementsOptions = elementsOptions

local function egal(a, b)
	if type(a) == "table" and type(b) == "table" then
		if #a ~= #b then return false end
		for i = 1, #a do if a[i] ~= b[i] then return false end end
		return true
	end
	return a == b
end

local function lettreType(v)
	local l = cfg().lettres_type
	if type(v) == "boolean" then return l.boolean end
	if type(v) == "number" then return l.number end
	if type(v) == "table" then return l.table end
	return l.string
end

local function encoderValeur(v)
	if type(v) == "boolean" then return v and "1" or "0" end
	if type(v) == "table" then return X.liste(v) end
	return X.echapper(tostring(v))
end

------------------------------------------------------------------ export
local function trie(t)
	local res = {}
	for k in pairs(t or {}) do res[#res + 1] = k end
	table.sort(res)
	return res
end

-- opts.profils : { [id] = true } des profils à mettre (nil = tous) ; opts.perso : ajoute la sauvegarde perso
-- (profil actuel, verrous, notes, étiquettes, utilité, « à désinstaller », favoris, options changées).
-- Renvoie le texte et le nombre d'éléments, ou nil, 0 s'il n'y a rien à exporter.
function PR.exporter(opts)
	opts = opts or { perso = true }
	local c, T = cfg(), ty()
	local P = ns.Profils
	local corps = {}
	local function ajouter(l) corps[#corps + 1] = l end
	for _, id in ipairs(P.ids()) do
		if not opts.profils or opts.profils[id] then
			local p = P.obtenir(id)
			ajouter(X.ligne(T.profil, {
				nom = X.echapper(P.nom(p)), icone = X.echapper(P.icone(p)), couleur = X.echapper(P.couleur(p)),
				modules = p.modules and "1" or "0", note = X.echapper(P.note(p)), addons = X.liste(p.addons or {}),
			}, c.ordre.profil))
		end
	end
	if #corps == 0 and not opts.perso then return nil, 0 end
	if opts.perso then PR.exporterPerso(ajouter) end
	local donnees = table.concat(corps, "\n")
	local lignes = { c.entete_reglages .. c.separateur_type .. c.version_reglages }
	for _, l in ipairs(corps) do lignes[#lignes + 1] = l end
	lignes[#lignes + 1] = X.ligne(c.fin_reglages, { lignes = tostring(#corps), controle = X.controle(donnees) }, c.ordre.fin)
	ns.Journal.ecrire("info", "journal.partage_exporte", #corps)
	return table.concat(lignes, "\n"), #corps
end

function PR.exporterPerso(ajouter)
	local c, T = cfg(), ty()
	local P = ns.Profils
	local actuel = P.actuel()
	if actuel and not actuel.virtuel then ajouter(X.ligne(T.actuel, { nom = X.echapper(P.nom(actuel)) }, c.ordre.actuel)) end
	ajouter(X.ligne(T.verrous, { liste = X.liste(P.verrous()) }, c.ordre.liste))
	local fiches = ns.Reglages.compte.fiches or {}
	for _, nom in ipairs(trie(fiches.notes)) do
		if fiches.notes[nom] ~= "" then
			ajouter(X.ligne(T.note, { addon = X.echapper(nom), texte = X.echapper(fiches.notes[nom]) }, c.ordre.note))
		end
	end
	local st = ns.Reglages.compte.liste or {}
	for _, nom in ipairs(trie(st.etiquettes)) do
		ajouter(X.ligne(T.etiquettes, { addon = X.echapper(nom), liste = X.liste(st.etiquettes[nom]) }, c.ordre.etiquettes))
	end
	for _, nom in ipairs(trie(st.utilite)) do
		ajouter(X.ligne(T.utilite, { addon = X.echapper(nom), valeur = X.echapper(st.utilite[nom]) }, c.ordre.utilite))
	end
	ajouter(X.ligne(T.favoris, { liste = X.liste(trie(st.favoris)) }, c.ordre.liste))
	ajouter(X.ligne(T.desinstaller, { liste = X.liste(trie(st.desinstaller)) }, c.ordre.liste))
	local els = elementsOptions()
	for _, chemin in ipairs(trie(els)) do
		if not cfg().options_jamais[chemin] then
			local v = ns.Reglages.lire(chemin)
			local d = ns.Reglages.lireDefaut(chemin)
			if v ~= nil and not egal(v, d) then
				ajouter(X.ligne(T.option, { chemin = X.echapper(chemin), type = lettreType(v), valeur = encoderValeur(v) }, c.ordre.option))
			end
		end
	end
end

------------------------------------------------------------------ lecture stricte
-- Renvoie la liste des lignes de données { type, champs } ou nil + clé d'erreur + arguments.
local function lire(texte)
	local c = cfg()
	local lignes = {}
	for _, l in ipairs(X.lignes(texte)) do if l ~= "" then lignes[#lignes + 1] = l end end
	if #lignes == 0 then return nil, "partage.err.vide" end
	if #lignes > c.lignes_max then return nil, "partage.err.trop_long", c.lignes_max end
	local entete, version = string.match(lignes[1], c.motif_entete)
	if entete ~= c.entete_reglages then
		-- un bloc de fiches (IA), même entouré de texte : on dit dans quelle fenêtre le coller
		for _, l in ipairs(lignes) do
			if string.match(l, c.motif_entete) == c.entete_fiches then return nil, "partage.err.pas_reglages_mais_fiches" end
		end
		return nil, "partage.err.entete", c.entete_reglages
	end
	version = tonumber(version)
	if not version then return nil, "partage.err.entete", c.entete_reglages end
	if version > c.version_reglages then return nil, "partage.err.version", version, c.version_reglages end
	local fin_type, fin_reste = string.match(lignes[#lignes], c.motif_type)
	if fin_type ~= c.fin_reglages then return nil, "partage.err.fin" end
	local fin = X.champs(fin_reste)
	local corps = {}
	for i = 2, #lignes - 1 do corps[#corps + 1] = lignes[i] end
	if not fin or tonumber(fin.lignes) ~= #corps or fin.controle ~= X.controle(table.concat(corps, "\n")) then
		return nil, "partage.err.controle"
	end
	local connus = {}
	for _, t in pairs(ty()) do connus[t] = true end
	local res = {}
	for i, l in ipairs(corps) do
		local type_, reste = string.match(l, c.motif_type)
		if not type_ or not connus[type_] then return nil, "partage.err.ligne", i + 1 end
		local champs = X.champs(reste)
		if not champs then return nil, "partage.err.ligne", i + 1 end
		for k in pairs(champs) do
			local permis = false
			for _, o in ipairs(c.ordre[c.ordre_de[type_]]) do if o == k then permis = true end end
			if not permis then return nil, "partage.err.champ", i + 1, k end
		end
		res[#res + 1] = { type = type_, champs = champs, numero = i + 1 }
	end
	return res
end

------------------------------------------------------------------ analyse : du texte au plan (rien ne change ici)
local function dossiers(texte, numero)
	local res = {}
	for _, nom in ipairs(X.lireListe(texte)) do
		if not X.dossierValide(nom) then return nil, numero end
		res[#res + 1] = nom
	end
	return res
end

local function listeTexte(noms)
	local max = cfg().noms_apercu
	local t = {}
	for i, n in ipairs(noms) do
		if i > max then t[#t + 1] = cfg().suite break end
		t[#t + 1] = n
	end
	return table.concat(t, cfg().separateur_apercu)
end

local function valeurOption(el, lettre, brut, defaut)
	local l = cfg().lettres_type
	if lettre ~= lettreType(defaut) then return nil end
	if lettre == l.boolean then
		if brut ~= "1" and brut ~= "0" then return nil end
		return brut == "1"
	elseif lettre == l.number then
		local n = tonumber(X.defaire(brut))
		if not n then return nil end
		if (el.min and n < el.min) or (el.max and n > el.max) then return nil end
		return n
	elseif lettre == l.table then
		local liste = X.lireListe(brut)
		if #liste > cfg().liste_option_max then return nil end
		for _, m in ipairs(liste) do
			if el.type == cfg().type_commandes and not ns.Commandes.nom_valide(m) then return nil end
			if #m > cfg().valeur_option_max then return nil end
		end
		return liste
	end
	local v = X.nettoyer(X.defaire(brut))
	if #v > cfg().valeur_option_max then return nil end
	if el.choix then
		local ok = false
		for _, ch in ipairs(el.choix) do if ch == v then ok = true end end
		if not ok then return nil end
	end
	if el.motif and ns.donnees.reglages.interface.options["motif_" .. el.motif] then
		if not string.find(v, ns.donnees.reglages.interface.options["motif_" .. el.motif]) then return nil end
	end
	return v
end

local function texteValeur(v)
	if type(v) == "boolean" then return ns.T(v and "partage.oui" or "partage.non") end
	if type(v) == "table" then return table.concat(v, cfg().separateur_apercu) end
	return X.extrait(v)
end

-- Analyse un texte collé. Renvoie un plan, ou nil + clé d'erreur + arguments. Seuls les add-ons installés sont pris
-- pour les notes, étiquettes et utilité (les autres sont signalés « ignorés ») ; un profil peut citer un absent.
function PR.analyser(texte)
	local lus, err, a1, a2 = lire(texte)
	if not lus then return nil, err, a1, a2 end
	local c, T = cfg(), ty()
	local P, R = ns.Profils, ns.Recherche
	local plan = PM.nouveauPlan(c.genre_reglages)
	local compte = ns.Reglages.compte
	local pcfg = ns.donnees.reglages.profils
	local function installe(nom) return ns.Liste.parNom(nom) ~= nil end
	local vus_profils = {}
	for _, l in ipairs(lus) do
		local f, n = l.champs, l.numero
		if l.type == T.profil then
			local nom = string.sub(X.nettoyer(X.defaire(f.nom)), 1, pcfg.nom_max)
			if nom == "" then return nil, "partage.err.ligne", n end
			local addons = dossiers(f.addons, n)
			if not addons then return nil, "partage.err.ligne", n end
			if #addons > pcfg.addons_max then return nil, "partage.err.ligne", n end
			local couleur = X.defaire(f.couleur)
			if not string.find(couleur, pcfg.motif_couleur) then couleur = pcfg.couleur_defaut end
			local icone = X.defaire(f.icone)
			if not string.find(icone, c.motif_icone) then icone = pcfg.icone_defaut end
			local note = string.sub(X.nettoyer(X.defaire(f.note)), 1, ns.Reglages.lire("fiche.note_max"))
			local d = { nom = nom, icone = icone, couleur = couleur, modules = f.modules == "1", addons = addons,
				note = note ~= "" and note or nil }
			local cle = ns.Liste.cleTri(nom)
			if vus_profils[cle] then return nil, "partage.err.double", n, nom end
			vus_profils[cle] = true
			local section, libelle = c.prefixe_section_profil .. cle, ns.T("partage.section_profil", nom)
			local existant = P.trouver(nom)
			if existant and existant.virtuel then return nil, "partage.err.ligne", n end
			if existant then
				local pareil = egal(existant.addons or {}, addons) and P.icone(existant) == icone
					and P.couleur(existant) == couleur and (existant.modules == true) == d.modules and P.note(existant) == (note or "")
				if pareil then
					PM.identique(plan, section, libelle)
				else
					PM.changer(plan, section, "modif", ns.T("partage.ap.profil_modif", nom, #(existant.addons or {}), #addons), function()
						existant.addons, existant.icone, existant.couleur = addons, icone, couleur
						existant.modules, existant.note = d.modules, d.note
					end, libelle)
				end
			else
				PM.changer(plan, section, "ajout", ns.T("partage.ap.profil_ajout", nom, #addons), function() P.creer(nom, d) end, libelle)
			end
		elseif l.type == T.actuel then
			local nom = X.defaire(f.nom)
			PM.changer(plan, "actuel", "modif", ns.T("partage.ap.actuel", X.extrait(nom)), function()
				local p = P.trouver(nom)
				if p and not p.virtuel then compte.profils.actuel = p.id end
			end)
		elseif l.type == T.verrous or l.type == T.favoris or l.type == T.desinstaller then
			local noms = dossiers(f.liste, n)
			if not noms then return nil, "partage.err.ligne", n end
			local section, deja, faire, cle_ap
			if l.type == T.verrous then
				section, deja, faire = "verrous", P.verrou, function(nom) P.basculerVerrou(nom, true) end
				cle_ap = ns.T("partage.ap.verrous")
			elseif l.type == T.favoris then
				section, deja, faire = "favoris", R.favori, function(nom) R.basculerFavori(nom, true) end
				cle_ap = ns.T("partage.ap.favoris")
			else
				section, deja, faire = "classement", R.aDesinstaller, function(nom) R.basculerDesinstaller(nom, true) end
				cle_ap = ns.T("partage.ap.desinstaller")
			end
			local nouveaux = {}
			for _, nom in ipairs(noms) do
				if deja(nom) then PM.identique(plan, section) else nouveaux[#nouveaux + 1] = nom end
			end
			if #nouveaux > 0 then
				PM.changer(plan, section, "ajout", string.format(cle_ap, #nouveaux, listeTexte(nouveaux)), function()
					for _, nom in ipairs(nouveaux) do faire(nom) end
				end)
			end
		elseif l.type == T.note or l.type == T.etiquettes or l.type == T.utilite then
			local nom = X.defaire(f.addon)
			if not X.dossierValide(nom) then return nil, "partage.err.ligne", n end
			if not installe(nom) then
				PM.ignorer(plan, ns.T("partage.ap.absent", nom))
			elseif l.type == T.note then
				local texte_ = string.sub(X.nettoyer(X.defaire(f.texte)), 1, ns.Reglages.lire("fiche.note_max"))
				local ancien = ns.FicheModele.note(nom)
				if ancien == texte_ then
					PM.identique(plan, "notes")
				else
					PM.changer(plan, "notes", ancien == "" and "ajout" or "modif",
						ns.T("partage.ap.note", nom, X.extrait(ancien), X.extrait(texte_)), function() ns.FicheModele.definirNote(nom, texte_) end)
				end
			elseif l.type == T.etiquettes then
				local liste = R.analyserEtiquettes(table.concat(X.lireListe(f.liste), ns.donnees.reglages.interface.liste.separateur_liste))
				local ancien = R.etiquettes(nom)
				if egal(ancien, liste) then
					PM.identique(plan, "classement")
				else
					PM.changer(plan, "classement", #ancien == 0 and "ajout" or "modif",
						ns.T("partage.ap.etiquettes", nom, texteValeur(ancien), texteValeur(liste)), function() R.definirEtiquettes(nom, liste) end)
				end
			else
				local v = X.defaire(f.valeur)
				local ok = false
				for _, u in ipairs(ns.donnees.reglages.interface.liste.utilites) do if u == v then ok = true end end
				if not ok then return nil, "partage.err.ligne", n end
				local ancien = compte.liste and compte.liste.utilite and compte.liste.utilite[nom]
				if ancien == v then
					PM.identique(plan, "classement")
				else
					PM.changer(plan, "classement", ancien and "modif" or "ajout",
						ns.T("partage.ap.utilite", nom, ns.T("utilite." .. v)), function()
							compte.liste = compte.liste or {}
							compte.liste.utilite = compte.liste.utilite or {}
							compte.liste.utilite[nom] = v
						end)
				end
			end
		elseif l.type == T.option then
			local chemin = X.defaire(f.chemin)
			local el = elementsOptions()[chemin]
			if not el or cfg().options_jamais[chemin] then
				PM.ignorer(plan, ns.T("partage.ap.option_inconnue", X.extrait(chemin)))
			else
				local v = valeurOption(el, f.type, f.valeur or "", ns.Reglages.lire(chemin))
				if v == nil then return nil, "partage.err.option", n, chemin end
				local ancien = ns.Reglages.lire(chemin)
				if egal(ancien, v) then
					PM.identique(plan, "options")
				else
					PM.changer(plan, "options", "modif", ns.T("partage.ap.option", ns.T("opt." .. chemin), texteValeur(ancien), texteValeur(v)),
						function() ns.Reglages.ecrire(chemin, v) end)
				end
			end
		end
	end
	return plan
end
