-- Deux fenêtres bâties sur le même modèle (interface.partage.fenetres) :
--   « Partage » (ns.PartageFenetre) : choisir des profils (et sa sauvegarde perso) à donner à d'autres joueurs, coller
--   ceux qu'on reçoit ;
--   « Fiches par IA » (ns.FichesIA) : prompt pour une IA, coller le bloc de fiches qu'elle rend, fiches d'origine.
-- Actions à gauche, zone de texte (à copier ou à coller) en haut à droite, aperçu des changements en bas à droite avec
-- le choix des parties à importer, Appliquer / Abandonner. Rien ne change avant « Appliquer ».
local _, ns = ...

local S = ns.Style
local PM = ns.Partage
local function ui() return ns.donnees.reglages.interface end
local function cfg() return ui().partage end

------------------------------------------------------------------ petits outils
local function etiquette(parent, role, couleur)
	local t = S.texte(parent, role or "normal")
	t:SetJustifyH("LEFT")
	S.peindre(function() S.couleurTexte(t, couleur or "texte") end)
	return t
end

local function bulle(cadre, cle, ancre)
	cadre:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, ancre or "ANCHOR_RIGHT")
		GameTooltip:SetText(ns.T(cle), 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	cadre:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Zone de texte qui défile (ScrollFrame + EditBox multiligne + ascenseur). lecture_seule : on peut sélectionner et
-- copier, mais ce qu'on tape est défait.
local function zone(parent, lecture_seule)
	local d, u = cfg(), ui()
	local panneau = S.creerCadre("Frame", nil, parent)
	S.fond(panneau, "champ")
	local defile = CreateFrame("ScrollFrame", nil, panneau)
	defile:SetPoint("TOPLEFT", panneau, "TOPLEFT", 4, -4)
	defile:SetPoint("BOTTOMRIGHT", panneau, "BOTTOMRIGHT", -4 - u.largeur_barre, 4)
	local boite = S.creerCadre("EditBox", nil, defile)
	boite:SetMultiLine(true)
	boite:SetAutoFocus(false)
	boite:SetMaxLetters(0)
	boite:SetTextInsets(4, 4, 4, 4)
	boite:SetWidth(d.largeur_texte_min)
	defile:SetScrollChild(boite)
	local barre = CreateFrame("Slider", nil, panneau)
	barre:SetOrientation("VERTICAL")
	barre:SetWidth(u.largeur_barre)
	barre:SetPoint("TOPRIGHT", panneau, "TOPRIGHT", -2, -4)
	barre:SetPoint("BOTTOMRIGHT", panneau, "BOTTOMRIGHT", -2, 4)
	barre:SetThumbTexture(u.textures.ascenseur)
	barre:SetMinMaxValues(0, 0)
	barre:SetValueStep(1)
	barre:SetValue(0)
	barre:SetScript("OnValueChanged", function(_, v) defile:SetVerticalScroll(v) end)
	local function maj()
		local h = tonumber(boite:GetHeight()) or 0
		local portee = math.max(0, h - (tonumber(defile:GetHeight()) or 0))
		barre:SetMinMaxValues(0, portee)
		if barre:GetValue() > portee then barre:SetValue(portee) end
		if portee > 0 then barre:Show() else barre:Hide() end
	end
	defile:EnableMouseWheel(true)
	defile:SetScript("OnMouseWheel", function(_, delta)
		local mini, maxi = barre:GetMinMaxValues()
		barre:SetValue(math.max(mini, math.min(maxi, barre:GetValue() - delta * u.pas_molette)))
	end)
	defile:SetScript("OnSizeChanged", function(_, largeur)
		if largeur and largeur > 0 then boite:SetWidth(largeur) end
		maj()
	end)
	defile:EnableMouse(true)
	defile:SetScript("OnMouseDown", function() boite:SetFocus() end)
	boite:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	boite:SetScript("OnCursorChanged", function(_, _, y, _, hauteur)
		local haut = barre:GetValue()
		local vue = tonumber(defile:GetHeight()) or 0
		y = -(y or 0)
		if y < haut then barre:SetValue(y) elseif y + (hauteur or 0) > haut + vue then barre:SetValue(y + (hauteur or 0) - vue) end
	end)
	local z = { panneau = panneau, boite = boite, maj = maj, texte = "" }
	boite:SetScript("OnTextChanged", function(self, saisie)
		if lecture_seule and saisie and self:GetText() ~= z.texte then self:SetText(z.texte) end
		maj()
	end)
	S.peindre(function()
		local taille = S.taille("petit")
		boite:SetFont(S.cheminPolice(u.police_repli), taille, u.contour_texte)
		pcall(boite.SetFont, boite, S.cheminPolice(), taille, u.contour_texte)
		boite:SetTextColor(S.couleur("texte"))
	end)
	function z.definir(t)
		z.texte = t or ""
		boite:SetText(z.texte)
		barre:SetValue(0)
		maj()
	end
	return z
end

------------------------------------------------------------------ une fenêtre
local function creer(id)
	local W = { id = id }
	local function def() return cfg().fenetres[id] end
	W.plan = nil      -- plan en attente (rien n'est encore changé)
	W.choix = {}      -- section -> false si laissée de côté
	W.message = ""
	W.boutons = {}
	W.cases = {}
	W.coches = {}     -- (Partage) profil -> false s'il n'est pas coché
	W.decalage = 0    -- (Partage) premier profil montré dans la liste

	local function bouton(parent, bid, action, largeur)
		local b = S.bouton(parent, largeur or cfg().largeur_colonne, ui().hauteur_bouton)
		b:SetScript("OnClick", function() ns.Journal.proteger(action) end)
		bulle(b, (def().aides and def().aides[bid]) or ("partage.aide." .. bid))
		W.boutons[bid] = b
		return b
	end

	function W.dire(texte)
		W.message = texte or ""
		if W.messageTexte then W.messageTexte:SetText(W.message) end
	end

	------------------------------------------------------------------ actions communes
	function W.texte() return W.zoneTexte and W.zoneTexte.boite:GetText() or "" end

	function W.definirTexte(t)
		W.construire()
		W.zoneTexte.definir(t)
	end

	local function montrerSortie(texte)
		W.definirTexte(texte)
		W.zoneTexte.boite:SetFocus()
		W.zoneTexte.boite:HighlightText()
	end

	local function analyser(texte)
		if def().famille == cfg().famille_fiches then return ns.PartageFiches.analyser(texte) end
		return ns.PartageReglages.analyser(texte)
	end

	-- Lit le texte collé et prépare l'aperçu. Rien ne change avant « Appliquer ».
	function W.verifier()
		local plan, err, a1, a2 = analyser(W.texte())
		if not plan then
			W.plan = nil
			W.rafraichir()
			W.dire(ns.T("partage.msg.refuse", ns.T(err, a1, a2)))
			return false
		end
		W.plan, W.choix = plan, {}
		W.rafraichir()
		local n = PM.nombreChangements(plan)
		W.dire(ns.T(n > 0 and "partage.msg.apercu" or "partage.msg.rien", n))
		return true
	end

	function W.appliquer()
		if not W.plan then return 0 end
		local n = PM.appliquer(W.plan, W.choix)
		W.plan = nil
		W.zoneTexte.definir("")
		W.rafraichir()
		W.dire(ns.T(n > 0 and "partage.msg.applique" or "partage.msg.rien", n))
		return n
	end

	function W.abandonner(silencieux)
		W.plan, W.choix = nil, {}
		if W.cadre then W.rafraichir() end
		if not silencieux then W.dire(ns.T("partage.msg.abandon")) end
	end

	function W.vider()
		W.definirTexte("")
		W.abandonner(true)
	end

	-- Annule le dernier import de cette fenêtre (profils et réglages, ou fiches).
	function W.annuler()
		local a = PM.avant(def().famille)
		if not a then
			W.dire(ns.T("partage.msg.annuler_rien"))
			return false
		end
		PM.annuler(def().famille)
		W.plan = nil
		W.rafraichir()
		W.dire(ns.T("partage.msg.annule", ns.T("partage.genre." .. a.genre), a.date))
		return true
	end

	function W.basculerSection(sid)
		if not W.plan then return end
		W.choix[sid] = (W.choix[sid] == false)
		W.rafraichir()
	end

	------------------------------------------------------------------ liste à cocher : profils (Partage) ou add-ons (IA)
	-- Chaque fenêtre a sa source (def().liste) : ids() dans l'ordre affiché, nom(id), estCoche(id), cocher(id, oui).
	W.recherche = ""  -- (IA) texte qui filtre la liste des add-ons
	local sources = {
		profils = {
			ids = function() return ns.Profils.ids() end,
			nom = function(id) return ns.Profils.nom(ns.Profils.obtenir(id)) end,
			estCoche = function(id) return W.coches[id] ~= false end,
			cocher = function(id, oui) W.coches[id] = oui and true or false end,
		},
		addons = {
			ids = function()
				local res, voulu = {}, ns.Liste.cleTri(W.recherche)
				for _, e in ipairs(ns.PartageFiches.candidats()) do
					if voulu == "" or string.find(e.cle, voulu, 1, true) or string.find(ns.Liste.cleTri(e.nom), voulu, 1, true) then
						res[#res + 1] = e.nom
					end
				end
				return res
			end,
			nom = function(id)
				local e = ns.Liste.parNom(id)
				if not e then return id end
				if ns.FicheModele.aFiche(e) then return e.titre end
				return ns.T("ia.liste_sans_fiche", e.titre)
			end,
			estCoche = function(id) return ns.PartageFiches.coche(id) end,
			cocher = function(id, oui)
				ns.PartageFiches.cocher(id, oui)
				-- cocher un add-on, c'est vouloir un prompt sur la sélection
				if oui then ns.Reglages.ecrire("partage.ia_portee", ns.donnees.reglages.partage.portee_coches) end
			end,
		},
	}
	local function source() return sources[def().liste] end

	function W.estCoche(id) return source().estCoche(id) end

	function W.basculerLigne(id)
		source().cocher(id, not source().estCoche(id))
		W.rafraichir()
	end
	W.basculerProfil = W.basculerLigne

	-- Coche ou décoche tout ce que la liste montre (avec la recherche en cours, pour les add-ons).
	function W.tout(oui)
		for _, id in ipairs(source().ids()) do source().cocher(id, oui) end
		W.rafraichir()
	end

	-- Ne coche que ce profil (bouton « Partager » de la fenêtre des profils).
	function W.seulement(pid)
		W.coches = {}
		for _, autre in ipairs(ns.Profils.ids()) do W.coches[autre] = (autre == pid) end
	end

	function W.chercher(texte)
		W.recherche = texte or ""
		W.decalage = 0
		W.rafraichir()
	end

	function W.basculerPerso()
		ns.Reglages.ecrire("partage.sauvegarde_perso", not ns.Reglages.lire("partage.sauvegarde_perso"))
		W.rafraichir()
	end

	function W.exporter()
		local choisis, n_profils = {}, 0
		for _, pid in ipairs(ns.Profils.ids()) do
			if W.estCoche(pid) then
				choisis[pid] = true
				n_profils = n_profils + 1
			end
		end
		local texte, n = ns.PartageReglages.exporter({ profils = choisis, perso = ns.Reglages.lire("partage.sauvegarde_perso") })
		W.abandonner(true)
		if not texte then
			W.dire(ns.T("partage.msg.rien_coche"))
			return
		end
		montrerSortie(texte)
		W.dire(n_profils == 0 and ns.T("partage.msg.exporte_perso_seul", n) or ns.T("partage.msg.exporte", n))
	end

	------------------------------------------------------------------ Fiches par IA
	function W.prompt()
		local texte, n = ns.PartageFiches.prompt()
		W.abandonner(true)
		if n == 0 then
			W.dire(ns.T(ns.Reglages.lire("partage.ia_portee") == ns.donnees.reglages.partage.portee_coches and "ia.msg.rien_coche" or "ia.msg.aucun"))
			return
		end
		montrerSortie(texte)
		W.dire(ns.T("partage.msg.prompt", n, #texte))
	end

	function W.choisirPortee(p)
		ns.Reglages.ecrire("partage.ia_portee", p)
		W.rafraichir()
	end

	-- Entrées de la liste déroulante « Prompt : … ».
	function W.entreesPortee()
		local res, actuelle = {}, ns.Reglages.lire("partage.ia_portee")
		for _, p in ipairs(cfg().portees) do
			res[#res + 1] = { id = p, texte = ns.T(string.format(cfg().texte_portee, p)), coche = (p == actuelle),
				action = function() W.choisirPortee(p) end }
		end
		return res
	end

	-- Fermer la fenêtre IA oublie la sélection et la recherche : la prochaine ouverture repart de zéro.
	function W.reinitialiser()
		ns.PartageFiches.selection = {}
		W.recherche, W.decalage = "", 0
		if W.champRecherche then W.champRecherche:SetText("") end
	end

	function W.porteeSuivante()
		local liste = cfg().portees
		local actuelle = ns.Reglages.lire("partage.ia_portee")
		local suivante = liste[1]
		for i, p in ipairs(liste) do if p == actuelle then suivante = liste[i % #liste + 1] end end
		ns.Reglages.ecrire("partage.ia_portee", suivante)
		W.rafraichir()
	end

	function W.origine()
		local plan = ns.PartageFiches.planOrigine()
		if PM.nombreChangements(plan) == 0 then
			W.dire(ns.T("partage.msg.origine_rien"))
			return
		end
		W.plan, W.choix = plan, {}
		W.rafraichir()
		W.dire(ns.T("partage.msg.origine", PM.nombreChangements(plan)))
	end

	local actions = {
		exporter = function() W.exporter() end, prompt = function() W.prompt() end, verifier = function() W.verifier() end,
		annuler = function() W.annuler() end, origine = function() W.origine() end, portee = function() W.porteeSuivante() end,
		vider = function() W.vider() end,
	}

	------------------------------------------------------------------ construction
	local function construireListe(f, ancre)
		local d, fd = cfg(), def()
		local e = d.ecart
		W.titreProfils = etiquette(f, "normal", "dore_clair")
		W.titreProfils:SetPoint("TOPLEFT", ancre, "BOTTOMLEFT", 0, -2 * e)
		local haut = W.titreProfils
		if fd.recherche then
			local box = S.creerCadre("EditBox", nil, f)
			W.champRecherche = box
			S.fond(box, "champ")
			box:SetAutoFocus(false)
			box:SetSize(d.largeur_colonne, ui().hauteur_bouton)
			box:SetTextInsets(6, 6, 0, 0)
			box:SetPoint("TOPLEFT", W.titreProfils, "BOTTOMLEFT", 0, -e)
			S.peindre(function()
				box:SetFont(S.cheminPolice(ui().police_repli), S.taille("petit"), ui().contour_texte)
				pcall(box.SetFont, box, S.cheminPolice(), S.taille("petit"), ui().contour_texte)
				box:SetTextColor(S.couleur("texte"))
			end)
			box.indice = etiquette(box, "petit", "texte_doux")
			box.indice:SetPoint("LEFT", box, "LEFT", 6, 0)
			box:SetScript("OnTextChanged", function(self)
				local t = self:GetText() or ""
				if t == "" then self.indice:Show() else self.indice:Hide() end
				if t ~= W.recherche then W.chercher(t) end
			end)
			box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
			box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
			haut = box
		end
		local liste = S.creerCadre("Frame", nil, f)
		S.fond(liste, "panneau")
		liste:SetPoint("TOPLEFT", haut, "BOTTOMLEFT", 0, -e)
		liste:SetSize(d.largeur_colonne, fd.lignes * d.hauteur_ligne_profil + 2 * e)
		liste:EnableMouseWheel(true)
		liste:SetScript("OnMouseWheel", function(_, delta)
			local n = math.max(0, #source().ids() - fd.lignes)
			W.decalage = math.max(0, math.min(n, W.decalage - delta * d.pas_liste))
			W.rafraichir()
		end)
		W.lignesProfils = {}
		for i = 1, fd.lignes do
			local c = S.case(liste)
			c:SetPoint("TOPLEFT", liste, "TOPLEFT", e, -(e + (i - 1) * d.hauteur_ligne_profil))
			c.nom = etiquette(liste, "petit")
			c.nom:SetPoint("LEFT", c, "RIGHT", 2, 0)
			c.nom:SetPoint("RIGHT", liste, "RIGHT", -e, 0)
			c.nom:SetWordWrap(false)
			c:SetScript("OnClick", function(self) if self.profil then W.basculerLigne(self.profil) end end)
			W.lignesProfils[i] = c
		end
		W.compteListe = etiquette(f, "petit", "texte_doux")
		W.compteListe:SetPoint("TOPRIGHT", W.titreProfils, "TOPLEFT", d.largeur_colonne, 0)
		local moitie = (d.largeur_colonne - e) / 2
		W.boutonTout = bouton(f, "tout", function() W.tout(true) end, moitie)
		W.boutonTout:SetPoint("TOPLEFT", liste, "BOTTOMLEFT", 0, -e)
		W.boutonAucun = bouton(f, "aucun", function() W.tout(false) end, moitie)
		W.boutonAucun:SetPoint("LEFT", W.boutonTout, "RIGHT", e, 0)
		if not fd.perso then return W.boutonTout end
		W.casePerso = S.case(f)
		W.casePerso:SetPoint("TOPLEFT", W.boutonTout, "BOTTOMLEFT", 0, -e)
		W.casePerso:SetScript("OnClick", function() W.basculerPerso() end)
		bulle(W.casePerso, "partage.aide.perso")
		W.casePerso.texte = etiquette(f, "petit")
		W.casePerso.texte:SetPoint("LEFT", W.casePerso, "RIGHT", 2, 0)
		W.casePerso.texte:SetWidth(d.largeur_colonne - ui().taille_case - 4)
		W.casePerso.texte:SetWordWrap(true)
		return W.casePerso
	end

	function W.construire()
		if W.cadre then return W.cadre end
		local d, u, fd = cfg(), ui(), def()
		local f = S.creerCadre("Frame", fd.nom_cadre, UIParent)
		W.cadre = f
		f:SetFrameStrata(u.strate)
		f:SetToplevel(true)
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		f:SetSize(d.largeur, d.hauteur)
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		S.fond(f, "fenetre")
		S.deplacable(f, f)
		table.insert(UISpecialFrames, fd.nom_cadre)
		S.echapSeul(f)

		local m, e = d.marge, d.ecart
		W.titre = etiquette(f, "titre", "dore_clair")
		W.titre:SetPoint("TOPLEFT", f, "TOPLEFT", m + 4, -(m + 4))
		local croix = S.bouton(f, u.taille_croix, u.taille_croix)
		croix:SetPoint("TOPRIGHT", f, "TOPRIGHT", -m, -m)
		croix:Texte("x")
		croix:SetScript("OnClick", function() W.fermer() end)

		-- colonne de gauche : les actions, (la liste des profils), puis le message
		local haut = m + d.hauteur_titre
		local precedent
		for _, bid in ipairs(fd.boutons) do
			local b
			if bid == "portee" then
				b = ns.Deroulant.creer(f, d.largeur_colonne, ui().hauteur_bouton, W.entreesPortee, function() W.rafraichir() end)
				bulle(b, "partage.aide.portee")
				W.boutons.portee = b
			else
				b = bouton(f, bid, actions[bid])
			end
			if precedent then
				b:SetPoint("TOPLEFT", precedent, "BOTTOMLEFT", 0, -e)
			else
				b:SetPoint("TOPLEFT", f, "TOPLEFT", m, -haut)
			end
			precedent = b
		end
		if fd.liste then precedent = construireListe(f, precedent) end
		W.messageTexte = etiquette(f, "normal", "dore_clair")
		W.messageTexte:SetPoint("TOPLEFT", precedent, "BOTTOMLEFT", 0, -2 * e)
		W.messageTexte:SetWidth(d.largeur_colonne)
		W.messageTexte:SetWordWrap(true)
		W.aide = etiquette(f, "petit", "texte_doux")
		W.aide:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", m, m)
		W.aide:SetWidth(d.largeur_colonne)
		W.aide:SetWordWrap(true)

		-- à droite : zone de texte, puis aperçu, cases et boutons
		local gauche = m + d.largeur_colonne + 2 * e
		local rangs = math.ceil(d.cases_max / d.cases_par_ligne)
		W.titreTexte = etiquette(f, "normal", "dore_clair")
		W.titreTexte:SetPoint("TOPLEFT", f, "TOPLEFT", gauche, -haut)
		W.zoneTexte = zone(f, false)
		W.zoneTexte.panneau:SetPoint("TOPLEFT", W.titreTexte, "BOTTOMLEFT", 0, -e)
		W.zoneTexte.panneau:SetPoint("RIGHT", f, "RIGHT", -m, 0)
		W.zoneTexte.panneau:SetHeight(d.hauteur_texte)

		W.titreApercu = etiquette(f, "normal", "dore_clair")
		W.titreApercu:SetPoint("TOPLEFT", W.zoneTexte.panneau, "BOTTOMLEFT", 0, -e)
		W.zoneApercu = zone(f, true)
		W.zoneApercu.panneau:SetPoint("TOPLEFT", W.titreApercu, "BOTTOMLEFT", 0, -e)
		W.zoneApercu.panneau:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -m, m + u.hauteur_bouton + rangs * d.hauteur_case_ligne + 2 * e)

		for i = 1, d.cases_max do
			local c = S.case(f)
			local t = etiquette(f, "petit")
			t:SetPoint("LEFT", c, "RIGHT", 2, 0)
			t:SetWidth(d.largeur_case - ui().taille_case - 6)
			t:SetWordWrap(false)
			c.etiquette = t
			local col, rang = (i - 1) % d.cases_par_ligne, math.floor((i - 1) / d.cases_par_ligne)
			c:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", gauche + col * d.largeur_case,
				m + u.hauteur_bouton + e + (rangs - 1 - rang) * d.hauteur_case_ligne)
			c:SetScript("OnClick", function(self) if self.section then W.basculerSection(self.section) end end)
			c:Hide()
			t:Hide()
			W.cases[i] = c
		end

		local appliquer = bouton(f, "appliquer", function() W.appliquer() end, d.largeur_bouton)
		appliquer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -m, m)
		local abandonner = bouton(f, "abandonner", function() W.abandonner() end, d.largeur_bouton)
		abandonner:SetPoint("RIGHT", appliquer, "LEFT", -e, 0)

		f:SetScript("OnShow", function() W.rafraichir() end)
		if fd.oublier_en_fermant then f:SetScript("OnHide", function() W.reinitialiser() end) end
		S.peindre(function() if f:IsShown() then W.rafraichir() end end)
		f:Hide()
		return f
	end

	------------------------------------------------------------------ mise à jour
	local function rafraichirListe()
		local fd = def()
		local ids = source().ids()
		W.decalage = math.max(0, math.min(W.decalage, #ids - fd.lignes))
		W.titreProfils:SetText(ns.T(fd.textes.liste))
		local coches = 0
		for _, id in ipairs(ids) do if source().estCoche(id) then coches = coches + 1 end end
		W.compteListe:SetText(ns.T("partage.compte_liste", coches, #ids))
		if W.champRecherche then W.champRecherche.indice:SetText(ns.T("ia.chercher")) end
		for i, c in ipairs(W.lignesProfils) do
			local id = ids[i + W.decalage]
			if id then
				c.profil = id
				c:SetChecked(source().estCoche(id))
				c.nom:SetText(source().nom(id))
				c:Show()
				c.nom:Show()
			else
				c.profil = nil
				c:Hide()
				c.nom:Hide()
			end
		end
		W.boutonTout:Texte(ns.T("partage.bouton.tout"))
		W.boutonAucun:Texte(ns.T("partage.bouton.aucun"))
		if W.casePerso then
			W.casePerso:SetChecked(ns.Reglages.lire("partage.sauvegarde_perso") == true)
			W.casePerso.texte:SetText(ns.T("partage.case_perso"))
		end
	end

	function W.rafraichir()
		if not W.cadre then return end
		local d, fd = cfg(), def()
		W.titre:SetText(ns.T(fd.textes.titre))
		W.titreTexte:SetText(ns.T("partage.zone_texte"))
		W.titreApercu:SetText(ns.T("partage.zone_apercu"))
		W.aide:SetText(ns.T(fd.textes.aide_bas))
		for _, bid in ipairs(fd.boutons) do
			if bid == "portee" then
				W.boutons.portee:Texte(ns.T(string.format(d.texte_portee, ns.Reglages.lire("partage.ia_portee"))))
			else
				W.boutons[bid]:Texte(ns.T("partage.bouton." .. bid))
			end
		end
		if fd.liste then rafraichirListe() end
		W.boutons.appliquer:Texte(ns.T("partage.bouton.appliquer"))
		W.boutons.abandonner:Texte(ns.T("partage.bouton.abandonner"))
		W.boutons.annuler:Activer(PM.avant(fd.famille) ~= nil)
		if W.boutons.origine then W.boutons.origine:Activer(ns.Fiches.nombreImportees() > 0) end
		local plan = W.plan
		W.boutons.appliquer:Activer(plan ~= nil and PM.nombreChangements(plan, W.choix) > 0)
		W.boutons.abandonner:Activer(plan ~= nil)
		if plan then
			W.zoneApercu.definir(table.concat(PM.apercu(plan, W.choix), "\n"))
		else
			local a = PM.avant(fd.famille)
			W.zoneApercu.definir(a and ns.T("partage.apercu_avant", ns.T("partage.genre." .. a.genre), a.date) or ns.T(fd.textes.apercu_vide))
		end
		for i, c in ipairs(W.cases) do
			local s = plan and plan.sections[i]
			if s then
				c.section = s.id
				c:SetChecked(W.choix[s.id] ~= false)
				c.etiquette:SetText(PM.nomSection(s) .. " (" .. #s.changements .. ")")
				c:Show()
				c.etiquette:Show()
			else
				c.section = nil
				c:Hide()
				c.etiquette:Hide()
			end
		end
		W.messageTexte:SetText(W.message ~= "" and W.message or ns.T(fd.textes.depart))
	end

	-- opts.profil : ne cocher que ce profil (Partage) ; opts.addon : cocher cet add-on (IA, bouton de la fiche).
	function W.ouvrir(opts)
		W.construire()
		if opts and opts.profil then W.seulement(opts.profil) end
		if opts and opts.addon and ns.Liste.parNom(opts.addon) then
			-- l'add-on de la fiche : coché et tapé dans la recherche, pour qu'on le voie tout de suite
			if not W.cadre:IsShown() then W.reinitialiser() end
			sources.addons.cocher(opts.addon, true)
			local nom = ns.Liste.parNom(opts.addon).titre
			if W.champRecherche then W.champRecherche:SetText(nom) end
			W.chercher(nom)
		end
		W.cadre:Show()
		W.rafraichir()
	end

	function W.fermer()
		if W.cadre then W.cadre:Hide() end
	end

	function W.estOuverte() return W.cadre ~= nil and W.cadre:IsShown() end

	function W.basculer()
		if W.estOuverte() then W.fermer() else W.ouvrir() end
	end

	return W
end

ns.PartageFenetre = creer("partage")
ns.FichesIA = creer("ia")
