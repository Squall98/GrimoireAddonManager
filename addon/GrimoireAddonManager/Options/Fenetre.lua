-- Fenêtre d'options à part : le panneau d'options (Options/Panneau.lua) dans sa propre fenêtre, déplaçable par sa barre
-- du haut, fermée par la croix ou Échap. Elle s'ouvre posée à côté de la fenêtre principale (à droite, ou à gauche s'il
-- n'y a pas la place), qui reste visible et change en direct ; une fois déplacée, sa place est gardée (sauvegardes du
-- compte). Bouton « Aide (wiki) » : l'adresse de la page du wiki de l'onglet ouvert, prête à copier (un add-on ne peut
-- pas ouvrir le navigateur). Tailles et adresses : ns.donnees.reglages.interface.options.fenetre et .wiki.
local _, ns = ...
local O = ns.Options
local S = ns.Style

local function oc() return ns.donnees.reglages.interface.options end
local function cfg() return oc().fenetre end

------------------------------------------------------------------ place gardée
local function memoire()
	local c = ns.Reglages.compte
	local cle = cfg().cle_memoire
	c[cle] = c[cle] or {}
	return c[cle]
end
O.memoireFenetre = memoire

local function memoriserPosition()
	local point, _, relatif, x, y = O.fenetre:GetPoint(1)
	if point then memoire().position = { point = point, relatif = relatif, x = x, y = y } end
end

-- Place la fenêtre : celle gardée si on l'a déplacée, sinon à côté de la fenêtre principale (à droite s'il y a la
-- place, sinon à gauche, sinon du côté le plus large), sinon au milieu de l'écran. Renvoie le côté choisi.
function O.placerFenetre()
	local f, d = O.fenetre, cfg()
	f:ClearAllPoints()
	local p = memoire().position
	if p then
		f:SetPoint(p.point, UIParent, p.relatif, p.x, p.y)
		O.cote = "garde"
		return O.cote
	end
	local principale = ns.Fenetre.cadre
	local g, dr, h
	if principale and principale:IsShown() then
		g, dr, h = principale:GetLeft(), principale:GetRight(), principale:GetTop()
	end
	if type(g) ~= "number" or type(dr) ~= "number" or type(h) ~= "number" then
		local pd = d.position_defaut
		f:SetPoint(pd.point, UIParent, pd.point, pd.x, pd.y)
		O.cote = "milieu"
		return O.cote
	end
	local l, e, ecran = f:GetWidth(), d.ecart_principale, UIParent:GetWidth()
	local placeDroite, placeGauche = ecran - dr - e, g - e
	if placeDroite >= l or (placeGauche < l and placeDroite >= placeGauche) then
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", dr + e, h)
		O.cote = "droite"
	else
		f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", g - e, h)
		O.cote = "gauche"
	end
	return O.cote
end

-- Oublie la place gardée (bouton « Remettre la taille et la place des fenêtres »).
function O.reinitialiserFenetre()
	memoire().position = nil
	if O.fenetre and O.fenetre:IsShown() then O.placerFenetre() end
end

------------------------------------------------------------------ adresse du wiki
-- Adresse de la page d'options du wiki dans la langue affichée, avec l'ancre de l'onglet s'il en a une.
function O.adresseWiki(onglet, code)
	local w = oc().wiki
	code = code or ns.Langue.code()
	if not w.langues[code] then code = w.repli end
	local url = string.format(w.modele, w.base, w.langues[code], w.page)
	local ancre = w.ancres[code] and w.ancres[code][onglet or ""]
	if ancre then url = string.format(w.modele_ancre, url, ancre) end
	return url
end

-- Montre l'adresse du wiki de l'onglet ouvert dans un champ, déjà sélectionnée (Ctrl+C pour copier).
function O.montrerWiki()
	local z = O.zoneWiki
	z.adresse = O.adresseWiki(O.ongletActif)
	z.champ:SetText(z.adresse)
	z:Show()
	z.champ:SetFocus()
	z.champ:HighlightText()
end

function O.cacherWiki()
	if O.zoneWiki then O.zoneWiki:Hide() end
end

local function bulle(b, cle)
	b:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:ClearLines()
		GameTooltip:AddLine(ns.T(cle), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function construireWiki(f)
	local d, u = cfg(), ns.donnees.reglages.interface
	local z = S.creerCadre("Frame", nil, f)
	O.zoneWiki = z
	S.fond(z, "volet")
	z:SetHeight(d.hauteur_wiki)
	z:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", d.marge, d.marge)
	z:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -d.marge, d.marge)
	z:SetFrameLevel(f:GetFrameLevel() + oc().niveau_wiki)
	z:EnableMouse(true)
	z.titre = S.texte(z, "normal")
	z.titre:SetPoint("TOPLEFT", z, "TOPLEFT", d.marge, -d.marge / 2)
	z.titre:SetJustifyH("LEFT")
	S.peindre(function() S.couleurTexte(z.titre, "dore_clair") end)
	z.aide = S.texte(z, "petit")
	z.aide:SetPoint("TOPLEFT", z.titre, "BOTTOMLEFT", 0, -d.marge / 3)
	z.aide:SetPoint("RIGHT", z, "RIGHT", -d.marge, 0)
	z.aide:SetWordWrap(true)
	z.aide:SetJustifyH("LEFT")
	S.peindre(function() S.couleurTexte(z.aide, "texte_doux") end)
	local box = S.creerCadre("EditBox", nil, z)
	z.champ = box
	S.fond(box, "champ")
	box:SetAutoFocus(false)
	box:SetHeight(d.hauteur_bouton)
	box:SetTextInsets(6, 6, 0, 0)
	box:SetPoint("BOTTOMLEFT", z, "BOTTOMLEFT", d.marge, d.marge / 2)
	box:SetPoint("BOTTOMRIGHT", z, "BOTTOMRIGHT", -d.marge, d.marge / 2)
	S.peindre(function()
		box:SetFont(S.cheminPolice(u.police_repli), S.taille("normal"), u.contour_texte)
		pcall(box.SetFont, box, S.cheminPolice(), S.taille("normal"), u.contour_texte)
		box:SetTextColor(S.couleur("texte"))
	end)
	-- on peut copier l'adresse mais pas la changer
	box:SetScript("OnTextChanged", function(self, saisie)
		if saisie and z.adresse then
			self:SetText(z.adresse)
			self:HighlightText()
		end
	end)
	box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	box:SetScript("OnEscapePressed", function() z:Hide() end)
	z:SetScript("OnHide", function() box:ClearFocus() end)
	z:Hide()
end

------------------------------------------------------------------ construction
function O.construireFenetre()
	if O.fenetre then return O.fenetre end
	local d = cfg()
	local f = S.creerCadre("Frame", d.nom_cadre, UIParent)
	O.fenetre = f
	f:SetFrameStrata(d.strate)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetSize(d.largeur, d.hauteur)
	S.fond(f, "volet")
	table.insert(UISpecialFrames, d.nom_cadre)
	S.echapSeul(f)

	-- barre du haut : titre, bouton Aide (wiki), croix ; on la tient pour déplacer la fenêtre
	local entete = CreateFrame("Frame", nil, f)
	O.enteteFenetre = entete
	entete:SetHeight(d.hauteur_entete)
	entete:SetPoint("TOPLEFT", f, "TOPLEFT", d.marge, -d.marge)
	entete:SetPoint("TOPRIGHT", f, "TOPRIGHT", -d.marge, -d.marge)
	S.deplacable(entete, f, memoriserPosition)
	local filet = entete:CreateTexture(nil, "ARTWORK")
	filet:SetPoint("BOTTOMLEFT", entete, "BOTTOMLEFT", 0, 0)
	filet:SetPoint("BOTTOMRIGHT", entete, "BOTTOMRIGHT", 0, 0)
	filet:SetHeight(2)
	S.aplat(filet, "dore")
	f.titre = S.texte(entete, "titre")
	f.titre:SetPoint("LEFT", entete, "LEFT", 4, 0)
	S.peindre(function() S.couleurTexte(f.titre, "dore_clair") end)
	f.croix = S.bouton(entete, d.taille_croix, d.taille_croix)
	f.croix:SetPoint("RIGHT", entete, "RIGHT", 0, 0)
	f.croix:SetScript("OnClick", function() O.fermer() end)
	bulle(f.croix, "opt.fermer_aide")
	f.wiki = S.bouton(entete, d.largeur_bouton_wiki, d.hauteur_bouton)
	f.wiki:SetPoint("RIGHT", f.croix, "LEFT", -8, 0)
	f.wiki:SetScript("OnClick", function()
		if O.zoneWiki:IsShown() then O.cacherWiki() else O.montrerWiki() end
	end)
	bulle(f.wiki, "opt.wiki_aide")
	f.titre:SetPoint("RIGHT", f.wiki, "LEFT", -8, 0)
	f.titre:SetJustifyH("LEFT")

	local interieur = CreateFrame("Frame", nil, f)
	interieur:SetPoint("TOPLEFT", entete, "BOTTOMLEFT", 0, -d.marge / 2)
	interieur:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -d.marge, d.marge)
	construireWiki(f)
	O.inst = O.construire(interieur, function()
		f.titre:SetText(ns.T("opt.titre"))
		f.croix:Texte(ns.T("aide.bouton.croix"))
		f.wiki:Texte(ns.T("opt.wiki"))
		O.zoneWiki.titre:SetText(ns.T("opt.wiki_titre"))
		O.zoneWiki.aide:SetText(ns.T("opt.wiki_copier"))
	end)
	-- l'adresse montrée suit l'onglet choisi
	O.inst.surMontrer = function()
		if O.zoneWiki:IsShown() then O.montrerWiki() end
	end
	f:SetScript("OnShow", function() O.inst.rafraichir() end)
	f:SetScript("OnHide", function()
		ns.Deroulant.fermer()
		O.cacherWiki()
	end)
	f:Hide()
	return f
end

------------------------------------------------------------------ ouverture, fermeture
-- Ouvre la fenêtre d'options (la fenêtre principale n'est pas touchée : elle reste comme elle est).
function O.ouvrir()
	O.construireFenetre()
	if not O.fenetre:IsShown() then O.placerFenetre() end
	O.fenetre:Show()
	O.fenetre:Raise()
end

function O.fermer()
	if O.fenetre then O.fenetre:Hide() end
end

function O.estOuverte() return O.fenetre ~= nil and O.fenetre:IsShown() end

function O.basculer()
	if O.estOuverte() then O.fermer() else O.ouvrir() end
end
