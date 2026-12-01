-- Fenêtre « Comparer » (ns.Comparer) : une paire de doublons côte à côte. En haut, le conseil (add-on conseillé, au
-- choix, ou garder les deux) et pourquoi ; puis une colonne par add-on : état, ce qu'il fait (sa fiche), ce qu'il a en
-- plus de l'autre, ses commandes, et un bouton Activer / Désactiver. En bas : « Garder seulement » chacun, Annuler,
-- Recharger (les changements ne prennent effet qu'au rechargement). Précédent / Suivant passent d'une paire à l'autre.
-- Rien n'est jamais supprimé. Tailles : ns.donnees.reglages.interface.doublons.fenetre.
local _, ns = ...
local C = {}
ns.Comparer = C

local S = ns.Style
local D = ns.Doublons
local function ui() return ns.donnees.reglages.interface end
local function cfg() return ui().doublons.fenetre end

C.index = 1
C.cols = {}

------------------------------------------------------------------ place gardée
local function memoire()
	local c = ns.Reglages.compte
	local cle = cfg().cle_memoire
	c[cle] = c[cle] or {}
	return c[cle]
end

local function memoriserPosition()
	local point, _, relatif, x, y = C.fenetre:GetPoint(1)
	if point then memoire().position = { point = point, relatif = relatif, x = x, y = y } end
end

local function placer()
	local f, p = C.fenetre, memoire().position
	f:ClearAllPoints()
	if p then
		f:SetPoint(p.point, UIParent, p.relatif, p.x, p.y)
	else
		local pd = cfg().position_defaut
		f:SetPoint(pd.point, UIParent, pd.point, pd.x, pd.y)
	end
end

------------------------------------------------------------------ petits outils
local function texte(parent, role, couleur)
	local t = S.texte(parent, role or "normal")
	t:SetJustifyH("LEFT")
	t:SetJustifyV("TOP")
	if t.SetWordWrap then t:SetWordWrap(true) end
	S.peindre(function() S.couleurTexte(t, couleur or "texte") end)
	return t
end

local function bulle(b, cle)
	b:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(ns.T(cle), 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Après chaque geste : la fenêtre principale suit (cases, badges, Recharger).
local function apres()
	C.rafraichir()
	if ns.Fenetre and ns.Fenetre.rafraichir then ns.Fenetre.rafraichir() end
end

------------------------------------------------------------------ une colonne
local function colonne(parent, i)
	local d = cfg()
	local col = S.creerCadre("Frame", nil, parent)
	S.fond(col, "panneau")
	local function sous(ancre, cle)
		local et = texte(col, "sous_titre", "dore")
		et:SetPoint("TOPLEFT", ancre, "BOTTOMLEFT", 0, -d.ecart)
		et:SetPoint("RIGHT", col, "RIGHT", -d.marge, 0)
		et.cle = cle
		local corps = texte(col, "normal", "texte")
		corps:SetPoint("TOPLEFT", et, "BOTTOMLEFT", 0, -d.ecart_titre)
		corps:SetPoint("RIGHT", col, "RIGHT", -d.marge, 0)
		return et, corps
	end
	col.titre = texte(col, "entete", "dore_clair")
	col.titre:SetPoint("TOPLEFT", col, "TOPLEFT", d.marge, -d.marge)
	col.titre:SetPoint("RIGHT", col, "RIGHT", -d.marge, 0)
	col.etat = texte(col, "petit", "texte_doux")
	col.etat:SetPoint("TOPLEFT", col.titre, "BOTTOMLEFT", 0, -d.ecart_titre)
	col.etat:SetPoint("RIGHT", col, "RIGHT", -d.marge, 0)
	col.etFait, col.fait = sous(col.etat, "comparer.fait")
	col.etPlus, col.plus = sous(col.fait, "comparer.plus")
	col.etCommandes, col.commandes = sous(col.plus, "comparer.commandes")
	col.bouton = S.bouton(col, d.largeur_bouton, d.hauteur_bouton)
	col.bouton:SetPoint("BOTTOMLEFT", col, "BOTTOMLEFT", d.marge, d.marge)
	col.bouton:SetScript("OnClick", function()
		ns.Journal.proteger(function()
			if col.nom then D.basculer(col.nom) apres() end
		end)
	end)
	col.seul = S.bouton(col, d.largeur_bouton_seul, d.hauteur_bouton)
	col.seul:SetPoint("LEFT", col.bouton, "RIGHT", d.ecart, 0)
	col.seul:SetScript("OnClick", function()
		ns.Journal.proteger(function()
			if col.nom and C.bloc then D.seulement(C.bloc, col.nom) apres() end
		end)
	end)
	bulle(col.seul, "comparer.seul_aide")
	C.cols[i] = col
	return col
end

------------------------------------------------------------------ construction
function C.construire()
	if C.fenetre then return C.fenetre end
	local d = cfg()
	local f = S.creerCadre("Frame", d.nom_cadre, UIParent)
	C.fenetre = f
	f:SetFrameStrata(d.strate)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetSize(d.largeur, d.hauteur)
	S.fond(f, "volet")
	table.insert(UISpecialFrames, d.nom_cadre)
	S.echapSeul(f)

	-- barre du haut : titre, n / total, Précédent, Suivant, croix ; on la tient pour déplacer la fenêtre
	local entete = CreateFrame("Frame", nil, f)
	entete:SetHeight(d.hauteur_entete)
	entete:SetPoint("TOPLEFT", f, "TOPLEFT", d.marge, -d.marge)
	entete:SetPoint("TOPRIGHT", f, "TOPRIGHT", -d.marge, -d.marge)
	S.deplacable(entete, f, memoriserPosition)
	local filet = entete:CreateTexture(nil, "ARTWORK")
	filet:SetPoint("BOTTOMLEFT", entete, "BOTTOMLEFT", 0, 0)
	filet:SetPoint("BOTTOMRIGHT", entete, "BOTTOMRIGHT", 0, 0)
	filet:SetHeight(2)
	S.aplat(filet, "dore")
	f.croix = S.bouton(entete, d.taille_croix, d.taille_croix)
	f.croix:SetPoint("RIGHT", entete, "RIGHT", 0, 0)
	f.croix:SetScript("OnClick", function() C.fermer() end)
	f.suivant = S.bouton(entete, d.largeur_fleche, d.hauteur_bouton)
	f.suivant:SetPoint("RIGHT", f.croix, "LEFT", -d.ecart, 0)
	f.suivant:SetScript("OnClick", function() C.aller(1) end)
	bulle(f.suivant, "comparer.suivant_aide")
	f.compte = texte(entete, "normal", "texte_doux")
	f.compte:SetJustifyH("CENTER")
	f.compte:SetPoint("RIGHT", f.suivant, "LEFT", -d.ecart, 0)
	f.compte:SetWidth(d.largeur_compte)
	f.precedent = S.bouton(entete, d.largeur_fleche, d.hauteur_bouton)
	f.precedent:SetPoint("RIGHT", f.compte, "LEFT", -d.ecart, 0)
	f.precedent:SetScript("OnClick", function() C.aller(-1) end)
	bulle(f.precedent, "comparer.precedent_aide")
	f.titre = texte(entete, "titre", "dore_clair")
	f.titre:SetPoint("LEFT", entete, "LEFT", 4, 0)
	f.titre:SetPoint("RIGHT", f.precedent, "LEFT", -d.ecart, 0)

	-- le conseil
	f.conseil = texte(f, "entete", "dore_clair")
	f.conseil:SetPoint("TOPLEFT", entete, "BOTTOMLEFT", 4, -d.ecart)
	f.conseil:SetPoint("RIGHT", f, "RIGHT", -d.marge - 4, 0)
	f.pourquoi = texte(f, "normal", "texte")
	f.pourquoi:SetPoint("TOPLEFT", f.conseil, "BOTTOMLEFT", 0, -d.ecart_titre)
	f.pourquoi:SetPoint("RIGHT", f, "RIGHT", -d.marge - 4, 0)
	f.alerte = texte(f, "normal", "accent")
	f.alerte:SetPoint("TOPLEFT", f.pourquoi, "BOTTOMLEFT", 0, -d.ecart_titre)
	f.alerte:SetPoint("RIGHT", f, "RIGHT", -d.marge - 4, 0)

	-- pied : Annuler, Recharger
	f.recharger = S.bouton(f, d.largeur_bouton, d.hauteur_bouton)
	f.recharger:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -d.marge, d.marge)
	f.recharger:SetScript("OnClick", function() ns.Journal.proteger(ns.Liste.recharger) end)
	bulle(f.recharger, "comparer.recharger_aide")
	f.annuler = S.bouton(f, d.largeur_bouton, d.hauteur_bouton)
	f.annuler:SetPoint("RIGHT", f.recharger, "LEFT", -d.ecart, 0)
	f.annuler:SetScript("OnClick", function()
		ns.Journal.proteger(function() ns.Liste.annuler() apres() end)
	end)
	f.pied = texte(f, "petit", "texte_eteint")
	f.pied:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", d.marge + 4, d.marge + 4)
	f.pied:SetPoint("RIGHT", f.annuler, "LEFT", -d.ecart, 0)

	-- deux colonnes
	local haut = d.marge + d.hauteur_entete + d.hauteur_conseil
	local bas = d.marge * 2 + d.hauteur_bouton
	local g = colonne(f, 1)
	g:SetPoint("TOPLEFT", f, "TOPLEFT", d.marge, -haut)
	g:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -d.ecart / 2, bas)
	local dr = colonne(f, 2)
	dr:SetPoint("TOPLEFT", f, "TOP", d.ecart / 2, -haut)
	dr:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -d.marge, bas)

	f:SetScript("OnShow", function() C.rafraichir() end)
	f:Hide()
	return f
end

------------------------------------------------------------------ remplissage
local function remplirColonne(col, bloc, nom)
	col.nom = nom
	local e = ns.Liste.parNom(nom)
	local etat = ns.T(ns.Liste.actif(nom) and "comparer.etat.actif" or "comparer.etat.inactif")
	if D.estConseille(bloc, nom) then etat = etat .. ui().separateur_info .. ns.T("comparer.etat.conseille") end
	if ns.Liste.modifie(nom) then etat = etat .. ui().separateur_info .. ns.T("comparer.etat.attente") end
	col.titre:SetText((D.estConseille(bloc, nom) and (ns.T("comparer.marque_conseil") .. " ") or "") .. D.titre(nom))
	col.etat:SetText(etat)
	for _, et in ipairs({ col.etFait, col.etPlus, col.etCommandes }) do et:SetText(ns.T(et.cle)) end
	local resume = e and ns.FicheModele.resume(e) or ""
	col.fait:SetText(resume)
	local plus = D.plus(bloc, nom)
	col.plus:SetText(plus ~= "" and plus or ns.T("comparer.rien"))
	local cmd = ns.FicheModele.champ(nom, "commandes")
	col.commandes:SetText(cmd ~= "" and cmd or ns.T("comparer.aucune_commande"))
	col.bouton:Texte(ns.T(ns.Liste.actif(nom) and "comparer.desactiver" or "comparer.activer"))
	col.bouton:Activer(not (e and e.moi))
	col.seul:Texte(ns.T("comparer.seul"))
	local autre = D.autre(bloc, nom)
	col.seul:Activer(not (ns.Liste.actif(nom) and not ns.Liste.actif(autre)))
end

function C.rafraichir()
	local f = C.fenetre
	if not f then return end
	local paires = D.paires()
	f.titre:SetText(ns.T("comparer.titre"))
	f.croix:Texte(ns.T("aide.bouton.croix"))
	f.precedent:Texte(ns.T("comparer.precedent"))
	f.suivant:Texte(ns.T("comparer.suivant"))
	f.annuler:Texte(ns.T("comparer.annuler"))
	local attente = ns.Liste.enAttente()
	f.recharger:Texte(attente > 0 and ns.T("comparer.recharger_n", attente) or ns.T("comparer.recharger"))
	f.recharger:Activer(attente > 0)
	f.annuler:Activer(ns.Liste.nombreAnnulations() > 0)
	f.pied:SetText(ns.T("comparer.pied"))
	if #paires == 0 then
		C.bloc = nil
		f.compte:SetText("")
		f.conseil:SetText(ns.T("comparer.aucune"))
		f.pourquoi:SetText("")
		f.alerte:SetText("")
		for _, col in ipairs(C.cols) do col:Hide() end
		f.precedent:Activer(false)
		f.suivant:Activer(false)
		return
	end
	if C.index > #paires then C.index = 1 end
	if C.index < 1 then C.index = #paires end
	local bloc = paires[C.index]
	C.bloc = bloc
	f.compte:SetText(ns.T("comparer.compte", C.index, #paires))
	f.precedent:Activer(#paires > 1)
	f.suivant:Activer(#paires > 1)
	f.conseil:SetText(D.phraseConseil(bloc))
	f.pourquoi:SetText(D.texte(bloc, "pourquoi"))
	f.alerte:SetText(D.alerte(bloc) and ns.T("doublon.alerte") or "")
	for i, col in ipairs(C.cols) do
		col:Show()
		remplirColonne(col, bloc, bloc.entre[i])
	end
end

------------------------------------------------------------------ ouverture
-- Ouvre sur la paire `id`, sinon la première paire de `nom`, sinon la paire déjà montrée.
function C.ouvrir(nom, id)
	C.construire()
	local paires = D.paires()
	local cible
	for i, bloc in ipairs(paires) do
		if (id and bloc.id == id) or (not id and nom and (bloc.entre[1] == nom or bloc.entre[2] == nom)) then
			cible = cible or i
		end
	end
	if cible then C.index = cible end
	if not C.fenetre:IsShown() then placer() end
	C.fenetre:Show()
	C.fenetre:Raise()
	C.rafraichir()
	return cible ~= nil or (not nom and not id)
end

function C.aller(delta)
	C.index = C.index + delta
	C.rafraichir()
end

function C.fermer()
	if C.fenetre then C.fenetre:Hide() end
end

function C.estOuverte() return C.fenetre ~= nil and C.fenetre:IsShown() end

-- Oublie la place gardée.
function C.reinitialiser()
	memoire().position = nil
	if C.estOuverte() then placer() end
end
