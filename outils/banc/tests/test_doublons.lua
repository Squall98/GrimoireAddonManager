-- Idée 3 (v1.4.0) : doublons en jeu. Badge « Doublon » sur chaque add-on concerné, l'autre add-on nommé avec le conseil
-- (infobulle, fiche), vue Comparer côte à côte avec Activer / Désactiver / Garder seulement lui / Annuler / Recharger,
-- clic droit « Comparer avec… », /gam comparer. Rien n'est jamais supprimé.
local T = dofile((os.getenv("MAA_RACINE") or ".") .. "/outils/banc/test.lua")

local function ligne(ns, nom)
	for _, l in ipairs(ns.Vue.lignes) do
		if l.entree and l.entree.nom == nom and l:IsShown() then return l end
	end
end

local function tip_contient(morceau)
	for _, t in ipairs(GameTooltip.lignes) do
		if t:find(morceau, 1, true) then return true end
	end
	return false
end

local function a_badge(ns, nom, id)
	for _, b in ipairs(ns.Recherche.badges(ns.Liste.parNom(nom))) do if b == id then return true end end
	return false
end

local function ouvrir(B, opts)
	local ns = B.demarrer(opts)
	ns.Fenetre.ouvrir()
	return ns
end

T.test("données : 9 paires installées, chacune avec conseil, pourquoi et « en plus » dans les deux langues", function(B)
	local ns = B.demarrer()
	local D = ns.Doublons
	local paires = D.paires()
	T.eq(#paires, 9)
	for _, bloc in ipairs(paires) do
		T.vrai(D.phraseConseil(bloc) ~= "", "conseil " .. bloc.id)
		T.vrai(D.texte(bloc, "pourquoi") ~= "", "pourquoi " .. bloc.id)
		for _, n in ipairs(bloc.entre) do T.vrai(D.plus(bloc, n) ~= "", "en plus " .. n) end
	end
	T.eq(D.phraseConseil(D.parId("peche")), "Conseillé : FishyWashy")
	T.eq(D.phraseConseil(D.parId("guides")), "Au choix, un seul actif à la fois")
	T.eq(D.phraseConseil(D.parId("classe")), "Garder les deux (ils se complètent)")
	T.eq(D.phraseConseil(D.parId("spoken_books")):find("Spoken", 1, true) ~= nil, true)
	-- noms officiels (titres des .toc), jamais le dossier
	T.vrai(D.texte(D.parId("journal"), "pourquoi"):find("Naowh Forever: Dungeon Journal", 1, true))
	T.eq(D.titre("BetterFishing"), "Better Fishing")
	T.sans_erreur()
end)

T.test("badge : « Doublon » même quand l'autre est éteint, « Doublon actif » quand les deux sont allumés", function(B)
	local ns = ouvrir(B)
	T.vrai(a_badge(ns, "Auctionator", "doublon"), "les deux allumés")
	C_AddOns.DisableAddOn("NaowhForever_Market")
	T.faux(a_badge(ns, "Auctionator", "doublon"))
	T.vrai(a_badge(ns, "Auctionator", "doublon_connu"), "doublon connu : l'autre est installé mais éteint")
	T.vrai(a_badge(ns, "NaowhForever_Market", "doublon_connu"), "aussi sur l'add-on éteint")
	T.faux(a_badge(ns, "Questie", "doublon_connu"), "pas sur un add-on sans doublon")
	ns.Vue.rafraichirListe()
	local l = ligne(ns, "Auctionator")
	T.vrai(l.badges:GetText():find("UI-Dialog-Icon-AlertNew", 1, true), "marque ⚠ (texture du jeu) dans la liste")
	T.vrai(l.badges:GetText():find("Doublon", 1, true))
	T.sans_erreur()
end)

T.test("infobulle et fiche : l'autre add-on nommé, le conseil, pourquoi et le bouton Comparer", function(B)
	local ns = ouvrir(B)
	local l = ligne(ns, "BetterFishing")
	T.vrai(l, "ligne Better Fishing")
	l:GetScript("OnEnter")(l)
	T.vrai(tip_contient("Doublon avec FishyWashy"), "l'autre est nommé")
	T.vrai(tip_contient("Conseillé : FishyWashy"), "conseil")
	T.vrai(tip_contient("FishyWashy fait presque tout"), "pourquoi")
	T.vrai(tip_contient("Les deux sont activés"), "alerte : les deux allumés")
	T.vrai(tip_contient("Clic droit : Comparer"))
	l:GetScript("OnLeave")(l)
	l:Click()
	local f = ns.Vue.fiche
	T.eq(f.etDoublons:GetText(), "Doublons")
	T.vrai(f.doublons:GetText():find("Doublon avec FishyWashy", 1, true))
	T.vrai(f.doublons:GetText():find("Conseillé : FishyWashy", 1, true))
	T.vrai(ns.Parchemin.el("outilsDoublons").vu, "bouton Comparer visible")
	T.eq(ns.Parchemin.boutonComparer.etiquette:GetText(), "Comparer")
	ns.Parchemin.boutonComparer:Click()
	T.vrai(ns.Comparer.estOuverte(), "Comparer ouvert depuis la fiche")
	T.eq(ns.Comparer.bloc.id, "peche")
	-- un add-on sans doublon : pas de bouton
	ns.Comparer.fermer()
	ligne(ns, "Auctionator"):Click()
	T.vrai(ns.Parchemin.el("outilsDoublons").vu)
	T.sans_erreur()
end)

T.test("Comparer : côte à côte, activer l'un, l'autre ou les deux, garder seulement lui, annuler, recharger", function(B)
	local ns = ouvrir(B)
	local C = ns.Comparer
	C.ouvrir("FishyWashy")
	local f = C.fenetre
	T.eq(C.bloc.id, "peche")
	T.eq(f.conseil:GetText(), "Conseillé : FishyWashy")
	T.vrai(f.alerte:GetText():find("Les deux sont activés", 1, true))
	local g, d = C.cols[1], C.cols[2]
	T.eq(g.titre:GetText(), "Better Fishing")
	T.eq(d.titre:GetText(), "* FishyWashy", "marque du conseillé")
	T.vrai(d.etat:GetText():find("conseillé", 1, true))
	T.vrai(g.fait:GetText():find("Pêche", 1, true), "ce qu'il fait = sa fiche")
	T.vrai(g.plus:GetText():find("noms", 1, true), "ce qu'il a en plus")
	T.eq(g.commandes:GetText(), "/bf (ou /betterfishing)")
	T.eq(g.bouton.etiquette:GetText(), "Désactiver")
	T.faux(f.recharger.actif, "rien à recharger")
	-- désactiver Better Fishing
	g.bouton:Click()
	T.faux(ns.Liste.actif("BetterFishing"))
	T.eq(g.bouton.etiquette:GetText(), "Activer")
	T.vrai(g.etat:GetText():find("change au rechargement", 1, true))
	T.eq(f.alerte:GetText(), "")
	T.vrai(f.recharger.actif)
	T.eq(f.recharger.etiquette:GetText(), "Recharger (1)")
	-- les deux pour tester
	g.bouton:Click()
	T.vrai(ns.Liste.actif("BetterFishing") and ns.Liste.actif("FishyWashy"))
	-- garder seulement Better Fishing
	g.seul:Click()
	T.vrai(ns.Liste.actif("BetterFishing"))
	T.faux(ns.Liste.actif("FishyWashy"))
	-- annuler revient au geste d'avant
	f.annuler:Click()
	T.vrai(ns.Liste.actif("FishyWashy"))
	-- rien n'est supprimé : les deux restent dans la liste
	T.vrai(ns.Liste.parNom("BetterFishing") and ns.Liste.parNom("FishyWashy"))
	-- recharger
	g.bouton:Click()
	local avant = B.rechargements
	f.recharger:Click()
	T.eq(B.rechargements, avant + 1)
	T.sans_erreur()
end)

T.test("Comparer : un module active aussi son add-on principal ; paire suivante / précédente", function(B)
	local ns = ouvrir(B)
	local C = ns.Comparer
	C_AddOns.DisableAddOn("NaowhForever_Training")
	C_AddOns.DisableAddOn("NaowhForever")
	C.ouvrir("WhatsTraining")
	T.eq(C.bloc.id, "entrainement")
	T.eq(C.cols[2].titre:GetText(), "* Naowh Forever: Training Planner")
	C.cols[2].bouton:Click()
	T.vrai(ns.Liste.actif("NaowhForever_Training"))
	T.vrai(ns.Liste.actif("NaowhForever"), "le principal suit")
	local i = C.index
	C.fenetre.suivant:Click()
	T.eq(C.index, i + 1)
	C.fenetre.precedent:Click()
	T.eq(C.index, i)
	C.index = 1
	C.fenetre.precedent:Click()
	T.eq(C.index, #ns.Doublons.paires(), "fait le tour")
	T.eq(C.fenetre.compte:GetText(), #ns.Doublons.paires() .. " / " .. #ns.Doublons.paires())
	T.sans_erreur()
end)

T.test("clic droit « Comparer avec… » et /gam comparer (nom, liste, inconnu)", function(B)
	local ns = ouvrir(B)
	local entrees = ns.Menu.entrees(ns.Liste.parNom("NaowhForever_Training"))
	local vus = {}
	for _, it in ipairs(entrees) do
		if it.texte:find("Comparer avec", 1, true) then vus[#vus + 1] = it end
	end
	T.eq(#vus, 2, "deux paires : What's Training? et ForeverGuide")
	vus[2].action()
	T.vrai(ns.Comparer.estOuverte())
	T.eq(ns.Comparer.bloc.id, "classe")
	ns.Comparer.fermer()
	B.slash("/gam comparer Spoken")
	T.vrai(ns.Comparer.estOuverte())
	T.eq(ns.Comparer.bloc.id, "spoken_books")
	B.slash("/gam comparer liste")
	T.vrai(B.chat_contient("9 paires de doublons"))
	T.vrai(B.chat_contient("RestedXP Guides / Zygor Guide Viewer (Forever) : Au choix, un seul actif à la fois"))
	B.slash("/gam comparer Questie")
	T.vrai(B.chat_contient("n'a pas de doublon connu"))
	B.slash("/gam comparer zzzz")
	T.vrai(B.chat_contient("Add-on introuvable : zzzz"))
	T.sans_erreur()
end)

T.test("anglais : conseil, fenêtre et commande « compare »", function(B)
	local ns = ouvrir(B, { locale = "enUS" })
	local C = ns.Comparer
	C.ouvrir("RXPGuides")
	T.eq(C.fenetre.conseil:GetText(), "Your choice, only one enabled at a time")
	T.vrai(C.fenetre.pourquoi:GetText():find("Keep both to compare", 1, true))
	T.eq(C.cols[1].etFait:GetText(), "What it does")
	T.vrai(C.cols[2].plus:GetText():find("Zygor Elite", 1, true))
	C.fermer()
	B.slash("/gam compare FishyWashy")
	T.vrai(C.estOuverte())
	T.eq(C.fenetre.conseil:GetText(), "Recommended: FishyWashy")
	T.sans_erreur()
end)

T.test("fiche Zygor : abonnement Elite obligatoire, Zygor Client facultatif", function(B)
	local ns = B.demarrer()
	T.vrai(ns.FicheModele.champ("ZygorGuidesViewerForever", "resume"):find("Zygor Elite", 1, true))
	T.vrai(ns.FicheModele.champ("ZygorGuidesViewerForever", "remarques"):find("Zygor Client est facultatif", 1, true))
	T.sans_erreur()
end)

T.fin()
