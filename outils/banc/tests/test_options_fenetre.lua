-- Fenêtre d'options à part (retours de test en jeu) : fenêtre indépendante et déplaçable, bouton Options dans l'en-tête,
-- listes déroulantes pour les choix, curseurs pour les grands nombres, infobulle sur chaque ligne, bouton Aide (wiki).
local T = dofile((os.getenv("MAA_RACINE") or ".") .. "/outils/banc/test.lua")

local function ligne(ns, chemin)
	for _, l in ipairs(ns.Options.inst.lignes) do
		if l.el.chemin == chemin then return l end
	end
end

local function ligne_action(ns, action)
	for _, l in ipairs(ns.Options.inst.lignes) do
		if l.el.action == action then return l end
	end
end

local function dans_echap(nom)
	for _, n in ipairs(UISpecialFrames) do if n == nom then return true end end
	return false
end

-- Place la fenêtre principale contre un bord de l'écran (« LEFT » ou « RIGHT »).
local function poserPrincipale(ns, bord)
	ns.Fenetre.memoire().position = { point = bord, relatif = bord, x = 0, y = 0 }
	ns.Fenetre.appliquerPosition()
end

T.test("la fenêtre d'options est à part : la fenêtre principale reste ouverte, croix et Échap la ferment", function(B)
	local ns = B.demarrer()
	local O, F = ns.Options, ns.Fenetre
	F.ouvrir()
	F.boutonOptions:Click()
	T.sans_erreur()
	T.vrai(O.estOuverte(), "fenêtre d'options ouverte")
	T.vrai(F.estOuverte(), "fenêtre principale toujours ouverte")
	T.eq(O.fenetre:GetParent(), UIParent, "fenêtre indépendante (pas dans la fenêtre principale)")
	T.eq(O.fenetre:GetName(), ns.donnees.reglages.interface.options.fenetre.nom_cadre)
	T.vrai(dans_echap(O.fenetre:GetName()), "Échap la ferme (UISpecialFrames)")
	T.eq(O.fenetre.titre:GetText(), "Options de Grimoire Addon Manager")
	-- un réglage change la fenêtre principale en direct
	ns.Options.definir("fenetre.compact", true, "mini")
	T.eq(F.mode(), "mini", "la fenêtre principale suit")
	T.vrai(O.estOuverte() and F.estOuverte())
	-- re-clic sur Options : referme ; croix : ferme sans toucher à la principale
	F.boutonOptions:Click()
	T.faux(O.estOuverte(), "re-clic : fermée")
	F.boutonOptions:Click()
	O.fenetre.croix:Click()
	T.faux(O.estOuverte(), "croix : fermée")
	T.vrai(F.estOuverte(), "la principale reste")
	-- /maa options l'ouvre sans ouvrir la fenêtre principale ; /maa options jeu ouvre la page du jeu
	F.fermer()
	B.slash("/maa options")
	T.vrai(O.estOuverte(), "/maa options")
	T.faux(F.estOuverte(), "sans ouvrir la fenêtre principale")
	B.slash("/maa options jeu")
	T.eq(#B.parametres.ouvertures, 1, "/maa options jeu : page du jeu")
	T.sans_erreur()
end)

T.test("la fenêtre d'options s'ouvre à côté de la principale (droite, sinon gauche), et garde la place où on la pose", function(B)
	local ns = B.demarrer()
	local O, F = ns.Options, ns.Fenetre
	F.ouvrir()
	poserPrincipale(ns, "LEFT")
	O.ouvrir()
	T.eq(O.cote, "droite", "place à droite")
	local e = ns.donnees.reglages.interface.options.fenetre.ecart_principale
	T.eq(O.fenetre:GetLeft(), F.cadre:GetRight() + e, "collée à droite de la principale")
	T.eq(O.fenetre:GetTop(), F.cadre:GetTop(), "même hauteur")
	O.fermer()
	poserPrincipale(ns, "RIGHT")
	O.ouvrir()
	T.eq(O.cote, "gauche", "pas de place à droite : à gauche")
	T.eq(O.fenetre:GetRight(), F.cadre:GetLeft() - e, "collée à gauche de la principale")
	-- déplacée par sa barre du haut (clic maintenu) : la place est gardée dans les sauvegardes du compte
	local barre = O.enteteFenetre
	barre._scripts.OnMouseDown(barre, "LeftButton")
	T.vrai(O.fenetre._deplace, "la fenêtre suit la souris")
	O.fenetre:ClearAllPoints()
	O.fenetre:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 700)
	barre._scripts.OnMouseUp(barre, "LeftButton")
	T.faux(O.fenetre._deplace)
	local p = ns.Reglages.compte.options.position
	T.vrai(p and p.x == 100 and p.y == 700, "place gardée")
	ns = B.recharger()
	O = ns.Options
	ns.Fenetre.ouvrir()
	O.ouvrir()
	T.eq(O.cote, "garde", "après /reload : la place gardée")
	T.eq(O.fenetre:GetLeft(), 100)
	-- « Remettre la taille et la place des fenêtres » l'oublie
	ligne_action(ns, "reinit_tailles").bouton:Click()
	T.eq(ns.Reglages.compte.options.position, nil, "place oubliée")
	T.vrai(O.cote ~= "garde", "de nouveau à côté de la principale")
	T.sans_erreur()
end)

T.test("le bouton Options est dans l'en-tête, à côté de Profils, en version complète comme en version mini", function(B)
	local ns = B.demarrer()
	local F = ns.Fenetre
	F.ouvrir()
	T.eq(ns.Barre.options, nil, "plus dans la barre de recherche")
	local b = F.boutonOptions
	T.eq(b:GetParent(), F.entete, "dans l'en-tête")
	T.eq(b.etiquette:GetText(), "Options")
	local _, ancre = b:GetPoint(1)
	T.eq(ancre, F.boutonMode, "à gauche du bouton de mode")
	local _, ancreProfils = ns.ProfilsUI.bouton:GetPoint(1)
	T.eq(ancreProfils, b, "Profils juste à sa gauche")
	b._scripts.OnEnter(b)
	T.vrai(GameTooltip.lignes[1]:find("fenêtre à part", 1, true), "infobulle")
	F.definirMini(true)
	T.vrai(b:IsShown(), "visible en version mini")
	-- en mini, la barre garde la recherche et Filtre, collé à droite
	local point, rel = ns.Barre.filtreBouton:GetPoint(1)
	T.eq(point, "TOPRIGHT")
	T.eq(rel, ns.Barre.cadre)
	-- largeur : les boutons de l'en-tête tiennent dans la version mini
	local d = ns.donnees.reglages.interface
	local boutons = d.taille_croix + d.aide.taille_bouton_entete + d.largeur_bouton_langue + d.largeur_bouton_mode
		+ d.largeur_bouton_options + d.profils.largeur_bouton_entete + 5 * 8
	T.vrai(boutons + d.taille_embleme + 60 < d.taille_mini.l - 2 * d.marge, "place en version mini : " .. boutons)
	b:Click()
	T.vrai(ns.Options.estOuverte())
	T.sans_erreur()
end)

T.test("les options à choix sont des listes déroulantes : un clic choisit, applique la suite et referme", function(B)
	local ns = B.demarrer({ faction = "Horde" })
	local D, F = ns.Deroulant, ns.Fenetre
	F.ouvrir()
	ns.Options.ouvrir()
	for _, g in ipairs(ns.donnees.options.groupes) do
		for _, el in ipairs(g.elements) do
			if el.type == "choix" then
				local l = ligne(ns, el.chemin)
				T.vrai(l.bouton.fleche, "liste déroulante : " .. el.chemin)
				T.eq(#D.entrees(l.bouton), #el.choix, "un choix par valeur : " .. el.chemin)
			end
		end
	end
	local l = ligne(ns, "fenetre.theme")
	l.bouton:Click()
	T.vrai(D.ouvert(), "liste ouverte")
	local entrees = D.entrees(l.bouton)
	T.vrai(entrees[1].coche, "« auto » coché")
	T.eq(D.lignes[3].texte:GetText(), "alliance")
	D.lignes[3]:Click()
	T.faux(D.ouvert(), "liste refermée")
	T.eq(ns.Reglages.lire("fenetre.theme"), "alliance")
	T.eq(ns.Style.theme(), "alliance", "la suite (peindre) est appliquée")
	T.eq(l.bouton.etiquette:GetText(), "alliance", "le bouton montre le choix")
	-- taille de départ : la fenêtre principale change tout de suite
	l = ligne(ns, "fenetre.taille")
	l.bouton:Click()
	D.lignes[2]:Click()
	T.eq(F.cadre:GetWidth(), ns.donnees.reglages.interface.tailles.moyenne.l, "taille moyenne appliquée")
	-- re-clic sur le bouton : referme la liste sans rien changer
	l.bouton:Click()
	l.bouton:Click()
	T.faux(D.ouvert())
	T.eq(ns.Reglages.lire("fenetre.taille"), "moyenne")
	T.sans_erreur()
end)

T.test("curseurs : l'opacité va de 20 à 100 % par pas de 5, bornée, appliquée en direct ; la règle des grands nombres", function(B)
	local ns = B.demarrer()
	local O, F = ns.Options, ns.Fenetre
	F.ouvrir()
	O.ouvrir()
	local l = ligne(ns, "fenetre.opacite")
	T.vrai(l.curseur, "curseur pour l'opacité")
	T.faux(l.plus, "pas de − / +")
	T.eq(select(1, l.curseur:GetMinMaxValues()), 20)
	T.eq(select(2, l.curseur:GetMinMaxValues()), 100)
	T.eq(l.curseur:GetValue(), 100, "valeur sauvegardée")
	T.eq(l.valeur:GetText(), "100 %")
	local function alpha() return F.cadre._couleur_fond[4] end
	local plein = alpha()
	l.curseur:SetValue(63)
	T.eq(ns.Reglages.lire("fenetre.opacite"), 65, "ramenée sur un pas de 5")
	T.eq(l.valeur:GetText(), "65 %", "valeur affichée à côté")
	T.vrai(alpha() < plein, "le fond de la fenêtre principale devient transparent tout de suite")
	l.curseur:SetValue(5)
	T.eq(ns.Reglages.lire("fenetre.opacite"), 20, "minimum 20")
	l.curseur:SetValue(150)
	T.eq(ns.Reglages.lire("fenetre.opacite"), 100, "maximum 100")
	T.eq(alpha(), plein, "de nouveau opaque")
	-- ancienne valeur sauvegardée (choix 85 de la version d'avant) : gardée telle quelle
	ns.Reglages.ecrire("fenetre.opacite", 85)
	ns = B.recharger()
	T.eq(ns.Reglages.lire("fenetre.opacite"), 85)
	-- la règle : curseur au-delà de N pas (reglages.json), − / + en dessous, et le schéma peut forcer
	ns.Fenetre.ouvrir()
	ns.Options.ouvrir()
	T.vrai(ligne(ns, "acces.angle_minicarte").curseur, "angle : curseur")
	T.vrai(ligne(ns, "erreurs.memoire_seuil_total").curseur, "seuil mémoire : curseur")
	T.vrai(ligne(ns, "liste.badges_max").plus and not ligne(ns, "liste.badges_max").curseur, "petit nombre : − / +")
	T.vrai(ligne(ns, "liste.recherche.distance").plus, "distance : − / +")
	T.faux(ns.Options.aCurseur({ type = "nombre", min = 0, max = 100, pas = 1, curseur = false }), "forcé sans curseur")
	T.vrai(ns.Options.aCurseur({ type = "nombre", min = 0, max = 3, pas = 1, curseur = true }), "forcé avec curseur")
	T.sans_erreur()
end)

T.test("infobulle au survol de chaque ligne d'option et de chaque bouton d'action, en français et en anglais", function(B)
	local ns = B.demarrer()
	ns.Fenetre.ouvrir()
	ns.Options.ouvrir()
	local l = ligne(ns, "fenetre.theme")
	l._scripts.OnEnter(l)
	T.eq(GameTooltip.lignes[1], "Thème")
	T.eq(GameTooltip.lignes[2], ns.donnees.textes.frFR["opt.fenetre.theme.aide"])
	T.vrai(GameTooltip.lignes[2]:find("faction", 1, true))
	-- le contrôle de la ligne montre la même infobulle
	GameTooltip:ClearLines()
	l.bouton._scripts.OnEnter(l.bouton)
	T.eq(GameTooltip.lignes[1], "Thème", "au survol du bouton aussi")
	-- case à cocher, curseur avec sa plage, bouton d'action
	l = ligne(ns, "fenetre.compact")
	l.case._scripts.OnEnter(l.case)
	T.vrai(GameTooltip.lignes[2]:find("Ne garde que la liste", 1, true))
	l = ligne(ns, "fenetre.opacite")
	l.curseur._scripts.OnEnter(l.curseur)
	T.vrai(GameTooltip.lignes[2]:find("De 20 % à 100 %, par pas de 5.", 1, true), "plage : " .. GameTooltip.lignes[2])
	l = ligne_action(ns, "revoir_visite")
	l.bouton._scripts.OnEnter(l.bouton)
	T.eq(GameTooltip.lignes[1], "Revoir la visite guidée")
	T.eq(GameTooltip.lignes[2], "Rejoue la visite guidée.")
	-- chaque ligne a son infobulle (aucun texte manquant)
	for _, x in ipairs(ns.Options.inst.lignes) do
		x._scripts.OnEnter(x)
		T.vrai(#GameTooltip.lignes >= 2 and not GameTooltip.lignes[2]:find("^opt%."), "aide : " .. tostring(x.el.chemin or x.el.action))
	end
	-- en anglais
	ns.Options.definir("langue.choix", "enUS", "langue")
	l = ligne(ns, "fenetre.theme")
	l._scripts.OnEnter(l)
	T.eq(GameTooltip.lignes[1], "Theme")
	T.vrai(GameTooltip.lignes[2]:find("faction", 1, true) and GameTooltip.lignes[2]:find("Colours", 1, true), "anglais : " .. GameTooltip.lignes[2])
	l = ligne(ns, "fenetre.opacite")
	l._scripts.OnEnter(l)
	T.vrai(GameTooltip.lignes[2]:find("From 20% to 100%, in steps of 5.", 1, true), "plage en anglais : " .. GameTooltip.lignes[2])
	T.sans_erreur()
end)

T.test("le bouton Aide (wiki) donne l'adresse de la page de l'onglet ouvert, dans la langue, prête à copier", function(B)
	local ns = B.demarrer()
	local O = ns.Options
	local w = ns.donnees.reglages.interface.options.wiki
	O.ouvrir()
	O.inst.montrer("fenetre")
	T.eq(O.fenetre.wiki.etiquette:GetText(), "Aide (wiki)")
	T.faux(O.zoneWiki:IsShown(), "cachée au départ")
	O.fenetre.wiki:Click()
	T.vrai(O.zoneWiki:IsShown(), "adresse montrée")
	local box = O.zoneWiki.champ
	T.eq(box:GetText(), w.base .. "francais/options#fenetre", "page française, ancre de l'onglet")
	T.vrai(box._surligne and box:HasFocus(), "déjà sélectionnée")
	T.vrai(O.zoneWiki.aide:GetText():find("Ctrl+C", 1, true), "Ctrl+C pour copier")
	-- l'adresse suit l'onglet
	O.inst.montrer("erreurs")
	T.eq(box:GetText(), w.base .. "francais/options#erreurs")
	-- on ne peut pas la changer
	box:SetText("abc")
	box._scripts.OnTextChanged(box, true)
	T.eq(box:GetText(), w.base .. "francais/options#erreurs", "adresse non modifiable")
	-- Échap dans le champ referme la zone ; re-clic sur le bouton aussi
	box._scripts.OnEscapePressed(box)
	T.faux(O.zoneWiki:IsShown())
	-- en anglais : page anglaise et ancre anglaise
	O.definir("langue.choix", "enUS", "langue")
	O.inst.montrer("liste")
	O.fenetre.wiki:Click()
	T.eq(box:GetText(), w.base .. "english/options#list")
	T.eq(O.fenetre.wiki.etiquette:GetText(), "Help (wiki)")
	O.fenetre.wiki:Click()
	T.faux(O.zoneWiki:IsShown(), "re-clic : cachée")
	-- adresses : chaque onglet a son ancre dans chaque langue ; langue inconnue = repli
	for _, t in ipairs(ns.donnees.options.onglets) do
		for code in pairs(w.langues) do
			T.vrai(O.adresseWiki(t.id, code):find("#", 1, true), "ancre : " .. t.id .. " " .. code)
		end
	end
	T.eq(O.adresseWiki("profils", "deDE"), w.base .. "english/options#profiles")
	T.sans_erreur()
end)

T.fin()
