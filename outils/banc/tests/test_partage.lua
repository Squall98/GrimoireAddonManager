-- Partage (v1.3.0) : export / import des réglages, prompt « pour IA » et import des fiches, refus des textes invalides,
-- aperçu, choix des parties, annulation, retour aux fiches d'origine, fenêtre et commande.
local T = dofile((os.getenv("MAA_RACINE") or ".") .. "/outils/banc/test.lua")

local function plusieurs(texte, morceau)
	return select(2, string.gsub(texte, morceau:gsub("%p", "%%%0"), "")) or 0
end

local function lignes(texte)
	local res = {}
	for l in (texte .. "\n"):gmatch("([^\n]*)\n") do res[#res + 1] = l end
	return res
end

-- Un état de départ bien rempli : profil perso, verrou, note, étiquettes, utilité, favori, « à désinstaller », options.
local function remplir(ns)
	ns.Profils.creer("Raid du jeudi", { addons = { "DBM-Core", "Details" }, couleur = "#2196F3", note = "pour le raid" })
	ns.Profils.basculerVerrou("Questie", true)
	ns.FicheModele.definirNote("Details", "regarder les dégâts ; avec = et , dedans")
	ns.Recherche.definirEtiquettes("Details", { "pvp", "raid" })
	ns.Recherche.basculerFavori("Questie", true)
	ns.Recherche.basculerDesinstaller("Details", true)
	ns.Recherche.utiliteSuivante("Questie")
	ns.Options.definir("fenetre.theme", "alliance", "peindre")
	ns.Options.definir("fiche.infobulle", false)
end

-- Choisit une portée du prompt par la liste déroulante de la fenêtre IA (comme un clic).
local function choisirPortee(ns, W, id)
	W.boutons.portee:Click()
	for _, e in ipairs(ns.Deroulant.entrees(W.boutons.portee)) do
		if e.id == id then ns.Deroulant.choisir(e) return end
	end
	error("portée introuvable : " .. id)
end

------------------------------------------------------------------ export des réglages
T.test("export : en-tête versionné, une ligne par élément, ligne de contrôle à la fin", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local texte, n = ns.PartageReglages.exporter()
	local l = lignes(texte)
	T.eq(l[1], "GAM-REGLAGES:1")
	T.vrai(l[#l]:find("^GAM%-FIN:lignes=" .. n .. ";controle=%x%x%x%x%x%x$"), "contrôle : " .. l[#l])
	T.eq(#l, n + 2)
	T.vrai(texte:find("profil:nom=Raid du jeudi", 1, true), "le profil perso")
	T.vrai(texte:find("note:addon=Details;texte=", 1, true), "la note")
	T.vrai(texte:find("option:chemin=fenetre.theme;type=s;valeur=alliance", 1, true), "l'option changée")
	T.vrai(texte:find("option:chemin=fiche.infobulle;type=b;valeur=0", 1, true), "une case décochée")
	T.faux(texte:find("chemin=fenetre.taille;", 1, true), "une option restée à sa valeur de départ n'est pas exportée")
	-- les caractères du format sont échappés (une note avec ; = , ne casse rien)
	T.vrai(texte:find("%3B", 1, true) and texte:find("%3D", 1, true) and texte:find("%2C", 1, true), "échappement")
	T.sans_erreur()
end)

T.test("export : seulement les profils cochés ; la sauvegarde perso (notes, options…) seulement si on la demande", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local raid = ns.Profils.trouver("Raid du jeudi")
	local texte, n = ns.PartageReglages.exporter({ profils = { [raid.id] = true } })
	T.eq(n, 1, "un seul élément : le profil coché")
	T.vrai(texte:find("profil:nom=Raid du jeudi", 1, true))
	T.faux(texte:find("profil:nom=Donjon", 1, true), "les autres profils ne partent pas")
	T.faux(texte:find("note:", 1, true), "pas de notes")
	T.faux(texte:find("option:", 1, true), "pas d'options")
	T.faux(texte:find("favoris:", 1, true), "pas de favoris")
	T.eq(ns.PartageReglages.exporter({ profils = {} }), nil, "rien de coché : rien à exporter")
	texte = ns.PartageReglages.exporter({ profils = {}, perso = true })
	T.faux(texte:find("profil:", 1, true), "sauvegarde perso sans profil")
	T.vrai(texte:find("note:addon=Details", 1, true) and texte:find("option:", 1, true), "notes et options")
	T.sans_erreur()
end)

T.test("import de profils : une case par profil, on prend seulement ceux qu'on veut", function(B)
	local ns = B.demarrer()
	ns.Profils.creer("Raid du jeudi", { addons = { "DBM-Core", "Details" } })
	ns.Profils.creer("Pvp", { addons = { "Details" } })
	local texte = ns.PartageReglages.exporter({ profils = { [ns.Profils.trouver("Raid du jeudi").id] = true, [ns.Profils.trouver("Pvp").id] = true } })
	B.effacer_sauvegardes()
	ns = B.demarrer()
	local plan = ns.PartageReglages.analyser(texte)
	T.eq(#plan.sections, 2, "une section par profil")
	T.eq(ns.Partage.nomSection(plan.sections[1]), "Profil « Raid du jeudi »")
	local choix = { [plan.sections[2].id] = false }
	T.eq(ns.Partage.appliquer(plan, choix), 1)
	T.vrai(ns.Profils.trouver("Raid du jeudi"), "le profil choisi arrive")
	T.faux(ns.Profils.trouver("Pvp"), "celui laissé de côté non")
	T.sans_erreur()
end)

T.test("aller-retour : exporté ici, importé sur un compte neuf = mêmes réglages", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local texte = ns.PartageReglages.exporter()
	B.effacer_sauvegardes()
	ns = B.demarrer()
	T.eq(ns.FicheModele.note("Details"), "")
	local plan = ns.PartageReglages.analyser(texte)
	T.vrai(plan, "texte accepté")
	local n = ns.Partage.nombreChangements(plan)
	T.vrai(n >= 8, "au moins 8 changements, obtenu " .. n)
	T.eq(ns.Partage.appliquer(plan), n)
	T.vrai(ns.Profils.trouver("Raid du jeudi"), "profil recréé")
	T.eq(table.concat(ns.Profils.trouver("Raid du jeudi").addons, ","), "DBM-Core,Details")
	T.eq(ns.Profils.couleur(ns.Profils.trouver("Raid du jeudi")), "#2196F3")
	T.vrai(ns.Profils.verrou("Questie"), "verrou")
	T.eq(ns.FicheModele.note("Details"), "regarder les dégâts ; avec = et , dedans")
	T.eq(ns.Recherche.texteEtiquettes("Details"), ns.Recherche.texteEtiquettes("Details"))
	T.eq(#ns.Recherche.etiquettes("Details"), 2)
	T.vrai(ns.Recherche.favori("Questie"), "favori")
	T.vrai(ns.Recherche.aDesinstaller("Details"), "à désinstaller")
	T.eq(ns.Reglages.compte.liste.utilite.Questie, "indispensable")
	T.eq(ns.Reglages.lire("fenetre.theme"), "alliance")
	T.eq(ns.Reglages.lire("fiche.infobulle"), false)
	-- tout survit au rechargement
	ns = B.recharger()
	T.eq(ns.FicheModele.note("Details"), "regarder les dégâts ; avec = et , dedans")
	T.eq(ns.Reglages.lire("fenetre.theme"), "alliance")
	-- réimporter le même texte : plus rien à changer
	T.eq(ns.Partage.nombreChangements(ns.PartageReglages.analyser(texte)), 0)
	T.sans_erreur()
end)

------------------------------------------------------------------ refus des textes invalides
T.test("refus : vide, autre en-tête, version trop récente, texte coupé ou retouché, champ inconnu", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local bon = ns.PartageReglages.exporter()
	local A = ns.PartageReglages.analyser
	local function refus(texte, cle, pourquoi)
		local plan, err = A(texte)
		T.faux(plan, pourquoi)
		T.eq(err, cle, pourquoi)
	end
	refus("", "partage.err.vide", "vide")
	refus("   \n  \n", "partage.err.vide", "blanc")
	refus("MAA1:S\nMAA1:P:nom=x", "partage.err.entete", "ancien format ou autre texte")
	refus("print('bonjour')", "partage.err.entete", "du code")
	refus((bon:gsub("^GAM%-REGLAGES:1", "GAM-REGLAGES:9")), "partage.err.version", "version future")
	local l = lignes(bon)
	refus(table.concat(l, "\n", 1, #l - 1), "partage.err.fin", "dernière ligne coupée")
	refus(table.concat(l, "\n", 1, #l - 2) .. "\n" .. l[#l], "partage.err.controle", "une ligne en moins")
	refus((bon:gsub("Raid du jeudi", "Raid du vendredi")), "partage.err.controle", "texte retouché")
	refus((bon:gsub("^GAM%-REGLAGES:1", "GAM-FICHES:1")), "partage.err.pas_reglages_mais_fiches", "mauvais genre")
	-- une ligne avec un champ inconnu, avec un contrôle juste : refusée quand même
	local X = ns.PartageFormat
	local corps = "note:addon=Details;texte=x;code=loadstring"
	refus("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps), "partage.err.champ", "champ inconnu")
	corps = "pirate:addon=Details"
	refus("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps), "partage.err.ligne", "type inconnu")
	corps = "option:chemin=fenetre.theme;type=s;valeur=violet"
	refus("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps), "partage.err.option", "choix hors liste")
	corps = "option:chemin=fenetre.theme;type=b;valeur=1"
	refus("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps), "partage.err.option", "mauvais type")
	corps = "verrous:liste=Questie,../../Evil"
	refus("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps), "partage.err.ligne", "nom de dossier impossible")
	T.sans_erreur()
end)

T.test("rien n'est exécuté : du code dans une note reste du texte, les codes du jeu sont retirés", function(B)
	local ns = B.demarrer()
	local X = ns.PartageFormat
	local code = "_G.PIRATE = 1 |cffff0000rouge|r |Hitem:1|h"
	local corps = "note:addon=Details;texte=" .. X.echapper(code)
	local plan = ns.PartageReglages.analyser("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps))
	T.vrai(plan, "accepté (c'est du texte)")
	ns.Partage.appliquer(plan)
	T.eq(_G.PIRATE, nil, "rien n'a tourné")
	local note = ns.FicheModele.note("Details")
	T.faux(note:find("|", 1, true), "plus aucune barre : " .. note)
	T.vrai(note:find("_G.PIRATE = 1", 1, true), "le texte est là, tel quel")
	T.sans_erreur()
end)

------------------------------------------------------------------ aperçu et choix
T.test("aperçu : sections avec ajouts / modifs / identiques ; une section décochée n'est pas appliquée", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local texte = ns.PartageReglages.exporter()
	-- sur ce même compte, on change deux choses puis on réimporte
	ns.FicheModele.definirNote("Details", "autre note")
	ns.Options.definir("fenetre.theme", "horde", "peindre")
	local plan = ns.PartageReglages.analyser(texte)
	T.eq(ns.Partage.nombreChangements(plan), 2)
	local apercu = table.concat(ns.Partage.apercu(plan), "\n")
	T.vrai(apercu:find("Notes perso : 0 ajouté(s), 1 modifié(s)", 1, true), apercu)
	T.vrai(apercu:find("« autre note » -> « regarder les dégâts", 1, true), "ancien → nouveau")
	T.vrai(apercu:find("Thème", 1, true) or apercu:find("horde", 1, true), "l'option montrée")
	T.vrai(apercu:find("identique", 1, true), "les identiques sont comptés")
	-- on décoche les options
	local choix = { options = false }
	T.eq(ns.Partage.nombreChangements(plan, choix), 1)
	T.vrai(table.concat(ns.Partage.apercu(plan, choix), "\n"):find("(laissé de côté)", 1, true), "section marquée")
	T.eq(ns.Partage.appliquer(plan, choix), 1)
	T.eq(ns.FicheModele.note("Details"), "regarder les dégâts ; avec = et , dedans")
	T.eq(ns.Reglages.lire("fenetre.theme"), "horde", "les options laissées de côté ne changent pas")
	T.sans_erreur()
end)

T.test("aperçu : un add-on absent de ce PC est signalé et ignoré", function(B)
	local ns = B.demarrer()
	local X = ns.PartageFormat
	local corps = "note:addon=AddonQuiNExistePas;texte=coucou"
	local plan = ns.PartageReglages.analyser("GAM-REGLAGES:1\n" .. corps .. "\nGAM-FIN:lignes=1;controle=" .. X.controle(corps))
	T.eq(ns.Partage.nombreChangements(plan), 0)
	T.vrai(table.concat(ns.Partage.apercu(plan), "\n"):find("AddonQuiNExistePas n'est pas installé", 1, true))
end)

------------------------------------------------------------------ annulation
T.test("annuler : l'état d'avant revient exactement, même après un /reload", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local texte = ns.PartageReglages.exporter()
	B.effacer_sauvegardes()
	ns = B.demarrer()
	ns.FicheModele.definirNote("Questie", "ma note d'avant")
	local profils_avant = ns.Profils.nombre()
	T.faux(ns.Partage.avant("reglages"), "rien à annuler au départ")
	T.faux(ns.Partage.annuler("reglages"))
	ns.Partage.appliquer(ns.PartageReglages.analyser(texte))
	T.eq(ns.Reglages.lire("fenetre.theme"), "alliance")
	T.vrai(ns.Partage.avant("reglages"), "copie d'avant gardée")
	ns = B.recharger()
	T.vrai(ns.Partage.avant("reglages"), "la copie survit au rechargement")
	T.vrai(ns.Partage.annuler("reglages"))
	T.eq(ns.Profils.nombre(), profils_avant)
	T.faux(ns.Profils.trouver("Raid du jeudi"), "profil importé retiré")
	T.eq(ns.FicheModele.note("Details"), "")
	T.eq(ns.FicheModele.note("Questie"), "ma note d'avant", "ce qui existait avant reste")
	T.faux(ns.Recherche.favori("Questie"))
	T.faux(ns.Profils.verrou("Questie"))
	T.eq(ns.Reglages.lire("fenetre.theme"), "auto")
	T.faux(ns.Partage.avant("reglages"), "une seule annulation")
	T.sans_erreur()
end)

------------------------------------------------------------------ prompt pour une IA
T.test("prompt IA : consignes, format, catégories, chaque add-on installé avec son .toc et sa fiche", function(B)
	local ns = B.demarrer()
	local p, n = ns.PartageFiches.prompt()
	T.eq(n, #ns.Liste.entrees() - 1, "tous les add-ons sauf ce gestionnaire")
	T.vrai(p:find("WoW Forever (client 1.60.1, interface 16001)", 1, true), "version du jeu")
	T.vrai(p:find("Cherche chaque add-on sur Internet", 1, true), "consigne de recherche")
	T.vrai(p:find("UNIQUEMENT", 1, true), "ne rendre que le bloc")
	T.vrai(p:find("verifie = la date du jour, %d%d%d%d%-%d%d%-%d%d"), "date du jour")
	T.eq(plusieurs(p, "GAM-FICHES:1"), 3, "consigne + exemple de format + liste")
	T.vrai(p:find("\n[Questie]\n", 1, true), "Questie")
	T.vrai(p:find("fr.resume=Affiche sur la carte", 1, true), "sa fiche actuelle")
	T.vrai(p:find("en.resume=Shows available quests", 1, true), "en anglais aussi")
	T.vrai(p:find("curseforge=https://www.curseforge.com/wow/addons/questie", 1, true), "son lien")
	T.vrai(p:find("[BancSansFiche]\n# titre : BancSansFiche\n# pas encore de fiche : à remplir", 1, true), "l'add-on sans fiche est signalé")
	T.vrai(p:find("fr.resume=résumé en français", 1, true), "format décrit avec le nom de la langue")
	T.vrai(p:find("quests-leveling = ", 1, true), "liste des catégories")
	T.faux(p:find("[GrimoireAddonManager]", 1, true), "pas ce gestionnaire")
	T.sans_erreur()
end)

T.test("prompt IA : portée « sans fiche » et sans les fiches actuelles ; en anglais", function(B)
	local ns = B.demarrer()
	ns.Reglages.ecrire("partage.ia_portee", "sans_fiche")
	local p, n = ns.PartageFiches.prompt()
	T.eq(n, 1, "seulement BancSansFiche")
	T.vrai(p:find("[BancSansFiche]", 1, true))
	T.faux(p:find("[Questie]", 1, true))
	ns.Reglages.ecrire("partage.ia_portee", "tous")
	ns.Reglages.ecrire("partage.ia_fiches", false)
	p = ns.PartageFiches.prompt()
	T.faux(p:find("\nfr.resume=Affiche", 1, true), "pas les fiches actuelles")
	ns = B.demarrer({ locale = "enUS" })
	p = ns.PartageFiches.prompt()
	T.vrai(p:find("Look up each add-on on the Internet", 1, true), "consignes en anglais")
	T.vrai(p:find("no sheet yet", 1, true))
	T.sans_erreur()
end)

------------------------------------------------------------------ import du bloc rendu par l'IA
local BLOC = [[
Voici le bloc demandé :
```
GAM-FICHES:1
# des informations que l'IA a gardées
[Questie]
fr.resume=Montre les quêtes sur la carte.\nDeuxième ligne.
en.resume=Shows quests on the map.
fr.commandes=/questie
curseforge=https://www.curseforge.com/wow/addons/questie
verifie=2026-11-17

[BancSansFiche]
fr.resume=Un add-on de test | sans fiche.
en.resume=A test add-on with no sheet.
categories=quests-leveling,map-minimap
utilite=gadget
[PasInstalle]
fr.resume=Ignoré.
GAM-FIN
```
Bonne journée !
]]

T.test("import IA : aperçu champ par champ, texte autour ignoré, add-on absent signalé", function(B)
	local ns = B.demarrer()
	local plan, err = ns.PartageFiches.analyser(BLOC)
	T.vrai(plan, tostring(err))
	local ap = table.concat(ns.Partage.apercu(plan), "\n")
	T.vrai(ap:find("Questie · fr.resume : « Affiche sur la carte", 1, true), ap)
	T.vrai(ap:find("-> « Montre les quêtes sur la carte. Deuxième ligne. »", 1, true), "nouveau texte (retour à la ligne montré en espace)")
	T.vrai(ap:find("BancSansFiche · fr.resume : « (vide) »", 1, true), "ajout sur un add-on sans fiche")
	T.vrai(ap:find("PasInstalle n'est pas installé", 1, true), "absent")
	T.vrai(ap:find("2 ligne(s) hors du bloc ignorées", 1, true), "bavardage de l'IA")
	T.vrai(ap:find("Fiches en français : 1 ajouté(s), 1 modifié(s)", 1, true), "comptes par section")
	-- curseforge identique, fr.commandes identique : comptés « identiques »
	T.vrai(ap:find("Liens CurseForge : 0 ajouté(s), 0 modifié(s), 0 retiré(s), 1 identique(s)", 1, true), "lien inchangé")
	T.sans_erreur()
end)

T.test("import IA : appliqué par-dessus les fiches livrées, gardé au /reload, la version perso passe encore devant", function(B)
	local ns = B.demarrer()
	ns.Langue.code() -- français
	ns.FicheModele.enregistrer("Details", { resume = "mon résumé à moi" })
	local bloc = BLOC:gsub("%[PasInstalle%]", "[Details]\nfr.resume=Résumé de l'IA pour Details.\n[PasInstalle]")
	local plan = ns.PartageFiches.analyser(bloc)
	T.vrai(table.concat(ns.Partage.apercu(plan), "\n"):find("Details : tu as modifié sa fiche en jeu", 1, true), "prévenu")
	ns.Partage.appliquer(plan)
	T.eq(ns.FicheModele.champ("Questie", "resume"), "Montre les quêtes sur la carte.\nDeuxième ligne.")
	T.eq(ns.FicheModele.champ("Questie", "remarques"), "QuestieDB (sa base) et QuestieTrace (collecte de données) vont avec.", "champ absent = gardé")
	T.eq(ns.Fiches.obtenir("Questie").verifie, "2026-11-17")
	T.eq(ns.Fiches.livree("Questie").fr.resume:sub(1, 8), "Affiche ", "la fiche livrée n'est pas touchée")
	T.eq(ns.FicheModele.champ("Details", "resume"), "mon résumé à moi", "la version modifiée en jeu reste devant")
	-- l'add-on sans fiche en a une maintenant : catégorie, utilité, badge
	local e = ns.Liste.parNom("BancSansFiche")
	T.vrai(e.fiche, "fiche créée")
	T.eq(e.categorie, "quests-leveling")
	T.eq(ns.Recherche.utilite(e), "gadget")
	T.eq(ns.FicheModele.champ("BancSansFiche", "resume"), "Un add-on de test / sans fiche.", "la barre du jeu est remplacée")
	local badges = table.concat(ns.FicheModele.badges(e), ",")
	T.vrai(badges:find("fiche importée", 1, true), badges)
	T.faux(badges:find("sans fiche", 1, true), badges)
	ns = B.recharger()
	T.eq(ns.FicheModele.champ("Questie", "resume"), "Montre les quêtes sur la carte.\nDeuxième ligne.")
	T.eq(ns.Liste.parNom("BancSansFiche").categorie, "quests-leveling")
	ns = B.recharger({ locale = "enUS" })
	T.eq(ns.FicheModele.champ("Questie", "resume"), "Shows quests on the map.", "en anglais")
	T.sans_erreur()
end)

T.test("import IA : refusé seulement s'il est illisible (en-tête, version, fin, vide, réglages à la place)", function(B)
	local ns = B.demarrer()
	local function refus(corps, cle, pourquoi)
		local plan, err = ns.PartageFiches.analyser(corps)
		T.faux(plan, pourquoi)
		T.eq(err, cle, pourquoi)
	end
	refus("rien du tout", "partage.err.entete", "pas d'en-tête")
	refus("GAM-FICHES:7\n[Questie]\nGAM-FIN", "partage.err.version", "version future")
	refus("GAM-FICHES:1\n[Questie]\nfr.resume=coupé", "partage.err.fin_fiches", "bloc coupé")
	refus("GAM-FICHES:1\nGAM-FIN", "partage.err.aucune_fiche", "bloc vide")
	refus(ns.PartageReglages.exporter(), "partage.err.pas_fiches_mais_reglages", "des réglages à la place")
	T.sans_erreur()
end)

T.test("import IA : une ligne fautive est écartée et signalée, le reste passe (rien d'exécuté)", function(B)
	local ns = B.demarrer()
	local bloc = table.concat({
		"GAM-FICHES:1",
		"fr.resume=avant toute section",
		"[Questie]",
		"fr.resume=Bon résumé.",
		"script=loadstring('x')()",
		"de.resume=Hallo",
		"curseforge=https://evil.example.com/questie",
		"curseforge=javascript:alert(1)",
		"utilite=vital",
		"verifie=17/11/2026",
		"fr.remarques=" .. string.rep("a", 5000),
		"fr.resume=encore",
		"ceci n'est pas un champ",
		"categories=quests-leveling,inventee,map-minimap,chat-communication,bags-inventory",
		"[../Evil]",
		"fr.resume=jamais lu",
		"[Questie]",
		"GAM-FIN" }, "\n")
	local plan, err = ns.PartageFiches.analyser(bloc)
	T.vrai(plan, tostring(err))
	local ap = table.concat(ns.Partage.apercu(plan), "\n")
	T.vrai(ap:find("ligne 2 écartée (fr.resume) : champ avant le premier [Dossier]", 1, true), ap)
	T.vrai(ap:find("ligne 5 écartée (script) : champ inconnu", 1, true), "champ inconnu")
	T.vrai(ap:find("ligne 6 écartée (de.resume)", 1, true), "langue inconnue")
	T.vrai(ap:find("ligne 7 écartée (Questie.curseforge) : valeur refusée", 1, true), "lien hors CurseForge")
	T.vrai(ap:find("ligne 8 écartée (Questie.curseforge) : valeur refusée", 1, true), "lien piège")
	T.vrai(ap:find("ligne 9 écartée (Questie.utilite)", 1, true), "utilité inconnue")
	T.vrai(ap:find("ligne 10 écartée (Questie.verifie)", 1, true), "date mal écrite")
	T.vrai(ap:find("ligne 11 écartée (Questie.fr.remarques)", 1, true), "texte trop long")
	T.vrai(ap:find("ligne 12 écartée (fr.resume) : déjà donné", 1, true), "champ en double")
	T.vrai(ap:find("ligne 13 écartée (ceci n'est pas un champ)", 1, true), "ligne mal formée")
	T.vrai(ap:find("catégories inconnues ou en trop, écartées : inventee, bags-inventory", 1, true), "catégories : les bonnes gardées")
	T.vrai(ap:find("ligne 15 écartée (../Evil) : nom de dossier impossible", 1, true), "dossier impossible")
	T.vrai(ap:find("ligne 17 écartée (Questie) : déjà donné", 1, true), "add-on en double")
	T.faux(ap:find("jamais lu", 1, true), "les lignes d'une section écartée ne passent pas")
	-- ce qui est bon passe : le résumé et les 3 premières catégories connues
	ns.Partage.appliquer(plan)
	T.eq(ns.FicheModele.champ("Questie", "resume"), "Bon résumé.")
	T.eq(table.concat(ns.Fiches.obtenir("Questie").categories, ","), "quests-leveling,map-minimap,chat-communication")
	T.eq(ns.Fiches.obtenir("Questie").curseforge, "https://www.curseforge.com/wow/addons/questie", "le lien piège n'est pas pris")
	T.eq(_G.x, nil)
	T.sans_erreur()
end)

T.test("import IA : une ligne vide pour un champ ne change rien", function(B)
	local ns = B.demarrer()
	local plan = ns.PartageFiches.analyser("GAM-FICHES:1\n[Questie]\nfr.remarques=\nGAM-FIN")
	T.vrai(plan)
	T.eq(ns.Partage.nombreChangements(plan), 0)
end)

T.test("import IA : annuler, puis fiches d'origine, puis annuler encore", function(B)
	local ns = B.demarrer()
	ns.Partage.appliquer(ns.PartageFiches.analyser(BLOC))
	T.eq(ns.Fiches.nombreImportees(), 2)
	T.vrai(ns.Partage.annuler("fiches"))
	T.eq(ns.Fiches.nombreImportees(), 0)
	T.eq(ns.FicheModele.champ("Questie", "resume"):sub(1, 8), "Affiche ")
	T.faux(ns.Liste.parNom("BancSansFiche").fiche, "plus de fiche")
	-- fiches d'origine
	ns.Partage.appliquer(ns.PartageFiches.analyser(BLOC))
	local plan = ns.PartageFiches.planOrigine()
	T.eq(ns.Partage.nombreChangements(plan), 2)
	T.vrai(table.concat(ns.Partage.apercu(plan), "\n"):find("fiche importée de Questie", 1, true))
	ns.Partage.appliquer(plan)
	T.eq(ns.Fiches.nombreImportees(), 0)
	T.eq(ns.FicheModele.champ("Questie", "resume"):sub(1, 8), "Affiche ", "fiche livrée revenue")
	T.eq(ns.Liste.parNom("BancSansFiche").categorie, "autres")
	-- et le retour aux fiches d'origine s'annule aussi
	T.vrai(ns.Partage.annuler("fiches"))
	T.eq(ns.Fiches.nombreImportees(), 2)
	T.eq(ns.FicheModele.champ("Questie", "resume"), "Montre les quêtes sur la carte.\nDeuxième ligne.")
	T.eq(ns.Partage.nombreChangements(ns.PartageFiches.planOrigine()), 2)
	T.sans_erreur()
end)

------------------------------------------------------------------ fenêtre et commande
T.test("annulations séparées : annuler les fiches ne défait pas un import de profils fait après", function(B)
	local ns = B.demarrer()
	ns.Partage.appliquer(ns.PartageFiches.analyser(BLOC))
	ns.Profils.creer("Pvp", { addons = { "Details" } })
	local texte = ns.PartageReglages.exporter({ profils = { [ns.Profils.trouver("Pvp").id] = true } })
	ns.Profils.supprimer(ns.Profils.trouver("Pvp"))
	ns.Partage.appliquer(ns.PartageReglages.analyser(texte))
	T.vrai(ns.Profils.trouver("Pvp"))
	T.vrai(ns.Partage.annuler("fiches"))
	T.eq(ns.Fiches.nombreImportees(), 0, "fiches défaites")
	T.vrai(ns.Profils.trouver("Pvp"), "le profil importé après reste")
	T.vrai(ns.Partage.annuler("reglages"))
	T.faux(ns.Profils.trouver("Pvp"), "puis défait à son tour")
	T.sans_erreur()
end)

T.test("fenêtre Partage : cocher des profils, exporter, coller, vérifier, décocher un profil, appliquer, annuler", function(B)
	local ns = B.demarrer()
	remplir(ns)
	local W = ns.PartageFenetre
	B.slash("/gam partage")
	T.vrai(W.estOuverte(), "ouverte")
	T.eq(W.titre:GetText(), "Partager des profils")
	T.faux(W.boutons.prompt, "pas de prompt IA ici")
	T.faux(W.boutons.appliquer.actif, "Appliquer éteint sans aperçu")
	T.faux(W.boutons.annuler.actif, "rien à annuler")
	-- la liste des profils : tous cochés au départ ; on ne garde que « Raid du jeudi »
	T.vrai(W.lignesProfils[1]:IsShown() and W.lignesProfils[1]:GetChecked())
	W.boutonAucun:Click()
	local ligne
	for _, c in ipairs(W.lignesProfils) do if c.nom:GetText() == "Raid du jeudi" then ligne = c end end
	T.vrai(ligne, "le profil perso est dans la liste")
	W.boutons.exporter:Click()
	T.vrai(W.messageTexte:GetText():find("Coche au moins un profil", 1, true), "rien de coché")
	ligne:Click()
	W.boutons.exporter:Click()
	local texte = W.texte()
	T.vrai(texte:find("^GAM%-REGLAGES:1"), "exporté dans la zone")
	T.vrai(texte:find("Raid du jeudi", 1, true) and not texte:find("Donjon", 1, true), "seulement le profil coché")
	T.vrai(W.messageTexte:GetText():find("élément(s) exportés", 1, true), W.messageTexte:GetText())
	T.faux(texte:find("note:", 1, true), "sans la sauvegarde perso")
	-- avec la sauvegarde perso, sans profil : le message le dit
	W.boutonAucun:Click()
	W.casePerso:Click()
	W.boutons.exporter:Click()
	T.vrai(W.messageTexte:GetText():find("seule ta sauvegarde perso", 1, true), W.messageTexte:GetText())
	ligne:Click()
	T.vrai(ns.Reglages.lire("partage.sauvegarde_perso"))
	W.boutons.exporter:Click()
	texte = W.texte()
	T.vrai(texte:find("note:addon=Details", 1, true), "la case ajoute la sauvegarde perso")
	-- on change des choses, puis on recolle
	ns.FicheModele.definirNote("Details", "changée")
	ns.Options.definir("fenetre.theme", "neutre", "peindre")
	ns.Profils.trouver("Raid du jeudi").addons = { "Details" }
	W.definirTexte(texte) -- comme un Ctrl+V
	W.boutons.verifier:Click()
	T.vrai(W.plan, "aperçu prêt")
	T.vrai(W.boutons.appliquer.actif, "Appliquer allumé")
	T.vrai(W.zoneApercu.boite:GetText():find("Profil « Raid du jeudi »", 1, true), "une section par profil")
	local case
	for _, c in ipairs(W.cases) do if c.section == "options" then case = c end end
	T.vrai(case and case:IsShown(), "case Options")
	case:Click()
	T.faux(case:GetChecked(), "décochée")
	W.boutons.appliquer:Click()
	T.eq(ns.FicheModele.note("Details"), "regarder les dégâts ; avec = et , dedans")
	T.eq(#ns.Profils.trouver("Raid du jeudi").addons, 2, "profil remis")
	T.eq(ns.Reglages.lire("fenetre.theme"), "neutre", "options laissées de côté")
	T.vrai(W.boutons.annuler.actif, "annulation possible")
	W.boutons.annuler:Click()
	T.eq(ns.FicheModele.note("Details"), "changée")
	-- un bloc de fiches collé ici : refusé, avec la bonne fenêtre indiquée
	W.definirTexte(BLOC)
	W.boutons.verifier:Click()
	T.faux(W.plan)
	T.vrai(W.messageTexte:GetText():find("Fiches par IA", 1, true), W.messageTexte:GetText())
	T.sans_erreur()
end)

T.test("fenêtre Profils : « Partager des profils… » ouvre Partage avec le profil choisi seul coché", function(B)
	local ns = B.demarrer()
	ns.Profils.creer("Raid du jeudi", { addons = { "DBM-Core" } })
	local U, W = ns.ProfilsUI, ns.PartageFenetre
	U.ouvrir()
	U.choisir(ns.Profils.trouver("Raid du jeudi").id)
	T.eq(U.boutons.partager.etiquette:GetText(), "Partager des profils…")
	T.faux(U.champTexte, "plus de vieux champ copier / coller")
	U.boutons.partager:Click()
	T.vrai(W.estOuverte())
	for _, pid in ipairs(ns.Profils.ids()) do
		T.eq(W.estCoche(pid), pid == ns.Profils.trouver("Raid du jeudi").id, pid)
	end
	T.sans_erreur()
end)

T.test("fenêtre Fiches par IA : prompt, portée, bloc collé, fiches d'origine, annuler ; bouton de la fiche ; commande ia", function(B)
	local ns = B.demarrer()
	local W = ns.FichesIA
	ns.Fenetre.ouvrir()
	T.eq(ns.Fenetre.partage.etiquette:GetText(), "Partage")
	ns.Fenetre.partage:Click()
	T.vrai(ns.PartageFenetre.estOuverte(), "le bouton du pied ouvre Partage")
	-- le bouton « Avec une IA » de la fiche
	T.eq(ns.Parchemin.boutons.ia.etiquette:GetText(), "Avec une IA")
	T.vrai(ns.Parchemin.boutons.ia.actif, "utilisable même sans add-on choisi")
	ns.Parchemin.boutons.ia:Click()
	T.vrai(W.estOuverte())
	T.eq(W.titre:GetText(), "Fiches par IA")
	T.faux(W.boutons.exporter, "pas d'export de profils ici")
	T.vrai(W.aide:GetText():find("Modifier la fiche", 1, true), "rappel : remplir une fiche à la main")
	choisirPortee(ns, W, "sans_fiche")
	T.eq(ns.Reglages.lire("partage.ia_portee"), "sans_fiche")
	T.eq(W.boutons.portee.etiquette:GetText(), "Prompt : sans fiche seulement")
	W.boutons.prompt:Click()
	T.vrai(W.texte():find("[BancSansFiche]", 1, true))
	T.faux(W.texte():find("[Questie]", 1, true))
	choisirPortee(ns, W, "coches")
	T.eq(ns.Reglages.lire("partage.ia_portee"), "coches")
	choisirPortee(ns, W, "tous")
	T.eq(ns.Reglages.lire("partage.ia_portee"), "tous")
	B.slash("/gam ia prompt")
	T.vrai(W.texte():find("[Questie]", 1, true), "commande ia prompt")
	T.faux(W.boutons.origine.actif, "pas de fiche importée")
	-- un texte de profils collé ici : refusé, avec la bonne fenêtre indiquée
	W.definirTexte(ns.PartageReglages.exporter())
	W.boutons.verifier:Click()
	T.vrai(W.messageTexte:GetText():find("Partager des profils", 1, true), W.messageTexte:GetText())
	W.definirTexte(BLOC)
	W.boutons.verifier:Click()
	T.eq(W.plan.genre, "fiches", "reconnu comme bloc de fiches")
	W.boutons.appliquer:Click()
	T.vrai(W.boutons.origine.actif)
	T.vrai(W.boutons.annuler.actif)
	T.faux(ns.PartageFenetre.boutons.annuler.actif, "l'annulation des fiches n'est pas celle des profils")
	B.slash("/gam ia origine")
	T.eq(W.plan.genre, "origine")
	W.boutons.appliquer:Click()
	T.eq(ns.Fiches.nombreImportees(), 0)
	B.slash("/gam ia annuler")
	T.eq(ns.Fiches.nombreImportees(), 2)
	B.slash("/gam ia nimportequoi")
	T.vrai(B.chat_contient("ia [prompt | annuler | origine]"))
	B.slash("/gam partage nimportequoi")
	T.vrai(B.chat_contient("partage [exporter | annuler]"))
	T.sans_erreur()
end)

T.test("fenêtres en anglais : textes traduits, commandes share et ai", function(B)
	local ns = B.demarrer({ locale = "enUS" })
	B.slash("/gam share export")
	local W = ns.PartageFenetre
	T.vrai(W.estOuverte())
	T.eq(W.titre:GetText(), "Share profiles")
	T.eq(W.boutons.verifier.etiquette:GetText(), "Check pasted text")
	T.vrai(W.messageTexte:GetText():find("item(s) exported", 1, true), W.messageTexte:GetText())
	B.slash("/gam ai prompt")
	T.vrai(ns.FichesIA.estOuverte())
	T.eq(ns.FichesIA.titre:GetText(), "Sheets by AI")
	for _, w in ipairs({ W, ns.FichesIA }) do
		for id, b in pairs(w.boutons) do
			T.faux(b.etiquette:GetText():find("partage%."), "bouton sans texte : " .. id)
		end
	end
	T.sans_erreur()
end)

T.test("options : un seul réglage IA (fiches actuelles), deux boutons d'ouverture, pas de doublon avec les fenêtres", function(B)
	local ns = B.demarrer()
	local chemins, actions = {}, {}
	for _, g in ipairs(ns.donnees.options.groupes) do
		if g.id == "partage" then
			for _, el in ipairs(g.elements) do
				if el.type == "action" then actions[#actions + 1] = el.action else chemins[el.chemin] = true end
			end
		end
	end
	T.eq(table.concat(actions, ","), "ouvrir_partage,ouvrir_ia")
	T.faux(chemins["partage.ia_portee"], "la portée se règle dans la fenêtre IA seulement")
	T.faux(chemins["partage.sauvegarde_perso"], "la case perso est dans la fenêtre Partage seulement")
	ns.Options.faireAction("ouvrir_ia")
	T.vrai(ns.FichesIA.estOuverte())
	ns.Options.faireAction("ouvrir_partage")
	T.vrai(ns.PartageFenetre.estOuverte())
	T.sans_erreur()
end)

T.test("pied : le texte « en attente » est accroché à droite du bouton Partage (pas dessous), Partage caché en mini", function(B)
	local ns = B.demarrer()
	local F = ns.Fenetre
	F.ouvrir()
	local _, rel = F.texteAttente:GetPoint(1)
	T.eq(rel, F.partage, "accroché au bouton Partage")
	T.vrai(F.partage:IsShown())
	F.definirMini(true)
	T.faux(F.partage:IsShown(), "caché en version mini")
	F.definirMini(false)
	_, rel = F.texteAttente:GetPoint(1)
	T.eq(rel, F.partage, "toujours après Partage au retour en complet")
	T.sans_erreur()
end)

T.test("fenêtres déplaçables : clic maintenu sur la barre du haut, place gardée au relâchement", function(B)
	local ns = B.demarrer()
	local F = ns.Fenetre
	F.ouvrir()
	local bas = F.entete:GetScript("OnMouseDown")
	T.vrai(bas, "la barre du haut écoute le clic")
	bas(F.entete, "RightButton")
	T.faux(F.cadre._deplace, "clic droit : rien")
	bas(F.entete, "LeftButton")
	T.vrai(F.cadre._deplace, "clic gauche maintenu : la fenêtre suit la souris")
	F.cadre:ClearAllPoints()
	F.cadre:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 123, 456)
	F.entete:GetScript("OnMouseUp")(F.entete, "LeftButton")
	T.faux(F.cadre._deplace, "relâché")
	ns = B.recharger()
	ns.Fenetre.ouvrir()
	local point, _, relatif, x, y = ns.Fenetre.cadre:GetPoint(1)
	T.eq(point .. relatif .. x .. "," .. y, "TOPLEFTBOTTOMLEFT123,456", "place gardée après /reload")
	for _, w in ipairs({ ns.PartageFenetre, ns.FichesIA, ns.ProfilsUI }) do
		w.construire()
		local c = w.cadre
		T.vrai(c:GetScript("OnMouseDown"), "fenêtre secondaire déplaçable")
		c:GetScript("OnMouseDown")(c, "LeftButton")
		T.vrai(c._deplace)
		c:GetScript("OnMouseUp")(c, "LeftButton")
		T.faux(c._deplace)
	end
	T.sans_erreur()
end)

------------------------------------------------------------------ retours de test v1.3.1
T.test("Échap ferme seulement la fenêtre du dessus (options, partage, profils…), pas la fenêtre principale", function(B)
	local ns = B.demarrer()
	ns.Fenetre.ouvrir()
	ns.Options.ouvrir()
	local f = ns.Options.fenetre
	f:GetScript("OnKeyDown")(f, "A")
	T.vrai(f:IsShown(), "une autre touche ne ferme rien")
	f:GetScript("OnKeyDown")(f, "ESCAPE")
	T.faux(ns.Options.estOuverte(), "options fermées")
	T.vrai(ns.Fenetre.estOuverte(), "la fenêtre principale reste")
	for _, w in ipairs({ ns.PartageFenetre, ns.FichesIA, ns.ProfilsUI }) do
		w.ouvrir()
		w.cadre:GetScript("OnKeyDown")(w.cadre, "ESCAPE")
		T.faux(w.cadre:IsShown())
	end
	T.vrai(ns.Fenetre.estOuverte())
	-- en combat, le jeu reprend la main (tout se ferme par UISpecialFrames) : la fenêtre ne retient pas la touche
	B.en_combat = true
	ns.Options.ouvrir()
	f:GetScript("OnKeyDown")(f, "ESCAPE")
	T.vrai(f:IsShown(), "en combat : pas de fermeture par notre code")
	B.en_combat = false
	T.sans_erreur()
end)

T.test("aperçu : aucune flèche « → » (absente de la police du jeu)", function(B)
	local ns = B.demarrer()
	local plan = ns.PartageFiches.analyser(BLOC)
	local ap = table.concat(ns.Partage.apercu(plan), "\n")
	T.faux(ap:find("→", 1, true), "pas de flèche unicode")
	T.vrai(ap:find("-> « Montre les quêtes", 1, true), ap:sub(1, 300))
	for code, t in pairs(ns.donnees.textes) do
		for k, v in pairs(t) do T.faux(v:find("→", 1, true), code .. " " .. k) end
	end
end)

------------------------------------------------------------------ retours v1.3.3 : add-ons cochés, fiche vidée = sans fiche
T.test("Fiches par IA : liste d'add-ons à cocher, recherche, prompt des seuls add-ons cochés (même avec fiche)", function(B)
	local ns = B.demarrer()
	local W = ns.FichesIA
	W.ouvrir()
	T.eq(W.titreProfils:GetText(), "Add-ons à mettre dans le prompt")
	T.vrai(W.lignesProfils[1]:IsShown(), "la liste montre des add-ons")
	T.faux(W.casePerso, "pas de sauvegarde perso ici")
	-- rien de coché + portée « cochés » : message, pas de prompt
	ns.Reglages.ecrire("partage.ia_portee", "coches")
	W.boutons.prompt:Click()
	T.vrai(W.messageTexte:GetText():find("Coche au moins un add-on", 1, true), W.messageTexte:GetText())
	-- recherche puis coche : Questie et Details (ils ont déjà une fiche)
	ns.Reglages.ecrire("partage.ia_portee", "tous")
	W.chercher("questie")
	local ligne
	for _, c in ipairs(W.lignesProfils) do if c.profil == "Questie" then ligne = c end end
	T.vrai(ligne, "Questie trouvé par la recherche")
	T.faux(W.lignesProfils[1].nom:GetText():find("Details", 1, true), "la recherche filtre")
	ligne:Click()
	T.eq(ns.Reglages.lire("partage.ia_portee"), "coches", "cocher passe le prompt en « add-ons cochés »")
	W.chercher("")
	W.basculerLigne("Details")
	T.eq(W.compteListe:GetText():match("^(%d+)"), "2")
	W.boutons.prompt:Click()
	local p = W.texte()
	T.vrai(p:find("[Questie]", 1, true) and p:find("[Details]", 1, true), "les deux cochés")
	T.faux(p:find("[DBM-Core]", 1, true), "rien d'autre")
	T.vrai(p:find("fr.resume=Affiche sur la carte", 1, true), "avec leur fiche actuelle, pour la mettre à jour")
	T.vrai(W.messageTexte:GetText():find("2 add-ons", 1, true), W.messageTexte:GetText())
	-- Tout décocher ne touche que ce que la liste montre
	W.tout(false)
	T.eq(ns.PartageFiches.nombreCoches(), 0)
	T.sans_erreur()
end)

T.test("Fiches par IA : le bouton « Avec une IA » de la fiche coche l'add-on affiché", function(B)
	local ns = B.demarrer()
	ns.Fenetre.ouvrir()
	ns.Parchemin.rafraichir("TomTom")
	ns.Parchemin.boutons.ia:Click()
	T.vrai(ns.FichesIA.estOuverte())
	T.vrai(ns.PartageFiches.coche("TomTom"), "TomTom coché")
	T.eq(ns.Reglages.lire("partage.ia_portee"), "coches")
	ns.FichesIA.boutons.prompt:Click()
	T.vrai(ns.FichesIA.texte():find("MES 1 ADD-ONS", 1, true), "un seul add-on dans le prompt")
	T.sans_erreur()
end)

T.test("une fiche vidée en jeu compte comme « sans fiche » (prompt, filtre, badge, commande)", function(B)
	local ns = B.demarrer()
	local e = ns.Liste.parNom("TomTom")
	T.vrai(ns.FicheModele.aFiche(e))
	ns.FicheModele.enregistrer("TomTom", { resume = "", commandes = "", remarques = "" })
	T.faux(ns.FicheModele.aFiche(e), "résumé vide = sans fiche")
	T.vrai(table.concat(ns.FicheModele.badges(e), ","):find("sans fiche", 1, true), "badge")
	B.slash("/gam sansfiche")
	T.vrai(B.chat_contient("TomTom"), "commande sansfiche")
	ns.Reglages.ecrire("partage.ia_portee", "sans_fiche")
	local p = ns.PartageFiches.prompt()
	T.vrai(p:find("[TomTom]", 1, true), "dans le prompt « sans fiche »")
	local bloc = p:sub(p:find("[TomTom]", 1, true) + 1)
	bloc = bloc:sub(1, (bloc:find("\n%[") or #bloc))
	T.faux(bloc:find("fr.resume=", 1, true), "le résumé vidé n'est pas renvoyé à l'IA")
	T.vrai(bloc:find("pas encore de fiche", 1, true), "signalé à remplir")
	T.sans_erreur()
end)

------------------------------------------------------------------ retours v1.3.4
T.test("Fiches par IA : la portée est une liste déroulante (3 choix, l'actuel coché)", function(B)
	local ns = B.demarrer()
	local W = ns.FichesIA
	W.ouvrir()
	W.boutons.portee:Click()
	T.vrai(ns.Deroulant.ouvert(), "un clic ouvre la liste")
	local e = ns.Deroulant.entrees(W.boutons.portee)
	T.eq(#e, 3)
	T.eq(e[1].texte, "Prompt : tous les add-ons")
	T.vrai(e[1].coche, "l'actuel est coché")
	ns.Deroulant.choisir(e[2])
	T.faux(ns.Deroulant.ouvert(), "la liste se referme")
	T.eq(ns.Reglages.lire("partage.ia_portee"), "sans_fiche")
	T.eq(W.boutons.portee.etiquette:GetText(), "Prompt : sans fiche seulement")
	T.sans_erreur()
end)

T.test("Fiches par IA : « Avec une IA » tape l'add-on dans la recherche et le coche ; fermer remet tout à zéro", function(B)
	local ns = B.demarrer()
	local W = ns.FichesIA
	ns.Fenetre.ouvrir()
	ns.Parchemin.rafraichir("Questie")
	ns.Parchemin.boutons.ia:Click()
	T.vrai(ns.PartageFiches.coche("Questie"))
	T.eq(W.champRecherche:GetText(), ns.Liste.parNom("Questie").titre, "le nom est dans la recherche")
	T.eq(W.lignesProfils[1].profil, "Questie", "il est en haut de la liste")
	T.vrai(W.lignesProfils[1]:GetChecked())
	W.fermer()
	T.eq(ns.PartageFiches.nombreCoches(), 0, "fermer oublie la sélection")
	T.eq(W.recherche, "")
	-- un autre add-on : seul celui-là est coché
	ns.Parchemin.rafraichir("TomTom")
	ns.Parchemin.boutons.ia:Click()
	T.eq(ns.PartageFiches.nombreCoches(), 1)
	T.vrai(ns.PartageFiches.coche("TomTom"))
	W.boutons.prompt:Click()
	T.vrai(W.texte():find("[TomTom]", 1, true) and not W.texte():find("[Questie]", 1, true))
	T.sans_erreur()
end)

T.test("import IA : une fiche vidée en jeu ne bloque plus l'import (la modification vide est retirée)", function(B)
	local ns = B.demarrer()
	ns.FicheModele.enregistrer("TomTom", { resume = "", commandes = "", remarques = "Ma remarque à moi." })
	T.faux(ns.FicheModele.aFiche(ns.Liste.parNom("TomTom")))
	local livre = ns.Fiches.livree("TomTom").fr.resume
	-- l'IA renvoie le même résumé que la fiche livrée : il doit quand même revenir
	local bloc = "GAM-FICHES:1\n[TomTom]\nfr.resume=" .. livre .. "\nfr.remarques=Remarque de l'IA.\nGAM-FIN"
	local plan = ns.PartageFiches.analyser(bloc)
	local ap = table.concat(ns.Partage.apercu(plan), "\n")
	T.vrai(ap:find("TomTom · fr.resume : « (vide) »", 1, true), ap)
	T.vrai(ap:find("tu as modifié sa fiche en jeu", 1, true), "prévenu : la remarque perso (non vide) reste devant")
	ns.Partage.appliquer(plan)
	T.eq(ns.FicheModele.champ("TomTom", "resume"), livre, "résumé revenu")
	T.eq(ns.FicheModele.champ("TomTom", "remarques"), "Ma remarque à moi.", "une modification écrite reste devant")
	T.vrai(ns.FicheModele.aFiche(ns.Liste.parNom("TomTom")))
	T.sans_erreur()
end)

T.test("éditeur de fiche : un bouton « Tout effacer » par bloc", function(B)
	local ns = B.demarrer()
	ns.Fenetre.ouvrir()
	ns.Parchemin.rafraichir("TomTom")
	ns.Parchemin.boutons.modifier:Click()
	local v = ns.Parchemin.edition
	T.vrai(v:IsShown())
	for _, c in ipairs(ns.FicheModele.champs) do
		T.eq(v["effacer_" .. c].etiquette:GetText(), "Tout effacer")
		v["champ_" .. c]:SetText("du texte")
		v["effacer_" .. c]:Click()
		T.eq(v["champ_" .. c]:GetText(), "", c .. " effacé")
	end
	T.sans_erreur()
end)

T.fin()
