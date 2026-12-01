-- Partage : outils du format texte (échappement %XX, listes, champs, somme de contrôle, découpe en lignes).
-- Rien n'est jamais exécuté : le texte collé n'est que lu, morceau par morceau, et chaque valeur est vérifiée.
local _, ns = ...
local X = {}
ns.PartageFormat = X

local function cfg() return ns.donnees.reglages.partage end
X.cfg = cfg

function X.echapper(texte)
	return (string.gsub(tostring(texte or ""), cfg().a_echapper, function(c) return string.format("%%%02X", string.byte(c)) end))
end

function X.defaire(texte)
	return (string.gsub(texte or "", "%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

function X.liste(noms)
	local t = {}
	for i, n in ipairs(noms or {}) do t[i] = X.echapper(n) end
	return table.concat(t, cfg().separateur_liste)
end

function X.lireListe(texte)
	local res = {}
	for morceau in string.gmatch(texte or "", cfg().motif_liste) do res[#res + 1] = X.defaire(morceau) end
	return res
end

-- « type:champ=valeur;champ=valeur » (valeurs déjà échappées).
function X.ligne(type_, champs, ordre)
	local c = cfg()
	local morceaux = {}
	for _, k in ipairs(ordre) do
		if champs[k] ~= nil then morceaux[#morceaux + 1] = k .. c.egal .. champs[k] end
	end
	return type_ .. c.separateur_type .. table.concat(morceaux, c.separateur_champs)
end

-- Champs d'une ligne : table champ -> valeur brute (encore échappée), ou nil si un morceau est mal formé ou en double.
function X.champs(reste)
	local res = {}
	if reste == nil or reste == "" then return res end
	for morceau in string.gmatch(reste, cfg().motif_morceau) do
		local k, v = string.match(morceau, cfg().motif_champ_reglage)
		if not k or res[k] ~= nil then return nil end
		res[k] = v
	end
	return res
end

-- Somme de contrôle (détecte un texte coupé ou retouché) : 6 chiffres hexadécimaux.
function X.controle(texte)
	local m = cfg().modulo_controle
	local s = 0
	for i = 1, #texte do s = (s * 31 + string.byte(texte, i)) % m end
	return string.format(cfg().format_controle, s)
end

-- Lignes d'un texte collé (retours chariot retirés, espaces de bord retirés, lignes vides gardées vides).
function X.lignes(texte)
	local res = {}
	texte = string.gsub(texte or "", "\r", "")
	for ligne in string.gmatch(texte .. "\n", "([^\n]*)\n") do
		res[#res + 1] = (string.gsub(string.gsub(ligne, "^%s+", ""), "%s+$", ""))
	end
	return res
end

-- Extrait court d'une valeur pour l'aperçu.
function X.extrait(v)
	local max = ns.Reglages.lire("partage.extrait")
	v = string.gsub(tostring(v or ""), "\n", " ")
	if v == "" then return ns.T("partage.vide") end
	if #v > max then
		-- ne jamais couper un caractère accentué (UTF-8) en deux
		local fin = max
		while fin > 1 and (string.byte(v, fin + 1) or 0) >= 128 and (string.byte(v, fin + 1) or 0) < 192 do fin = fin - 1 end
		v = string.sub(v, 1, fin) .. cfg().suite
	end
	return v
end

-- Un nom de dossier d'add-on plausible (lettres, chiffres, _ - .).
function X.dossierValide(nom)
	return type(nom) == "string" and #nom > 0 and #nom <= cfg().dossier_max and string.find(nom, cfg().motif_dossier) ~= nil
end

-- Texte sans les codes d'affichage du jeu (|c, |T, |H…) : la barre est remplacée, les caractères de contrôle retirés.
function X.nettoyer(texte)
	texte = string.gsub(texte or "", "%" .. cfg().barre, cfg().barre_remplacee)
	texte = string.gsub(texte, "[%z\1-\9\11-\31\127]", "")
	return texte
end
