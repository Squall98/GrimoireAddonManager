"""Fabrique les pages Commands.md et Options.md du wiki (en + fr) depuis donnees/.

Lancer depuis la racine du projet :  python -X utf8 outils/fabriquer_wiki.py
Sources : donnees/reglages.json (sous_commandes, defauts), donnees/options.json,
donnees/textes/enUS.json et frFR.json. Les phrases "à quoi ça sert" de chaque option
viennent des textes (clés opt.<chemin>.aide et opt.action.<id>.aide), comme l'infobulle des options.
"""
import json
import pathlib
import sys

RACINE = pathlib.Path(__file__).resolve().parent.parent
D = RACINE / "donnees"
SORTIE = RACINE / "docs" / "wiki"


def lire(p):
    return json.loads((D / p).read_text(encoding="utf-8"))


reg = lire("reglages.json")
opt = lire("options.json")
T = {"en": lire("textes/enUS.json")["textes"], "fr": lire("textes/frFR.json")["textes"]}
defauts = reg["defauts"]

# --- phrases d'explication : dans les textes de l'add-on (une seule source, aussi lue par l'infobulle des options) ---
#   opt.<chemin>.aide pour un réglage, opt.action.<id>.aide pour un bouton d'action.
def aide(cle, L):
    return T[L].get(cle)


TXT = {
    "en": dict(opts="⚙️ Options", cmds="⌨️ Commands", tab="Tab", grp="Group", name="Option", what="What it does", start="Default", adv="Advanced",
               yes="on", no="off", advyes="🔧 yes", advno="—", btn="button", head="Everything below is generated from the add-on's data files. Options marked 🔧 only appear when you tick **Show advanced settings** at the top of the options panel.",
               other="Other language", otherlink="Lire en français", lang="en", sep="Choices", range="from {a} to {b}", empty="(empty)",
               ctitle="⌨️ Commands", cintro="`/gam`, `/maa` and `/mesaddons` all work the same (you can change them in the options). Words in French work too: `/gam aide` = `/gam help`.",
               ccol=("Command", "What it does"), cn="{n} sub-commands, generated from the add-on's data."),
    "fr": dict(opts="⚙️ Options", cmds="⌨️ Commandes", tab="Onglet", grp="Groupe", name="Option", what="À quoi ça sert", start="Au départ", adv="Avancée",
               yes="oui", no="non", advyes="🔧 oui", advno="—", btn="bouton", head="Tout ce qui suit est généré depuis les fichiers de données de l'add-on. Les options marquées 🔧 n'apparaissent que si tu coches **Montrer les réglages avancés** en haut du panneau d'options.",
               other="Autre langue", otherlink="Read in English", lang="fr", sep="Choix", range="de {a} à {b}", empty="(vide)",
               ctitle="⌨️ Commandes", cintro="`/gam`, `/maa` et `/mesaddons` marchent pareil (modifiables dans les options). Les mots anglais marchent aussi : `/gam help` = `/gam aide`.",
               ccol=("Commande", "Ce qu'elle fait"), cn="{n} sous-commandes, générées depuis les données de l'add-on."),
}


def esc(s):
    return str(s).replace("|", "\\|").replace("\n", " ")


def choix_txt(e, v, L):
    mod = e.get("texte_choix")
    if mod:
        t = T[L].get(mod % v)
        if t:
            return t
    return str(v)


def val_depart(e, c, L):
    x = defauts
    for s in c.split("."):
        x = x[s]
    t = e["type"]
    if t == "bool":
        return "✅ " + TXT[L]["yes"] if x else "⬜ " + TXT[L]["no"]
    if t == "choix":
        return choix_txt(e, x, L)
    if t == "commandes":
        return " ".join("/" + n for n in x)
    if t == "texte":
        return "`%s`" % x if x != "" else TXT[L]["empty"]
    return nombre_txt(e, x, L)


def nombre_txt(e, v, L):
    """Un nombre tel que l'add-on l'écrit (« 85 % » si le schéma donne texte_valeur)."""
    tv = e.get("texte_valeur")
    return T[L][tv] % v if tv else str(v)


IMG = {
    "en": {"fenetre": "gam-en-wiki-options-window", "liste": "gam-en-wiki-options-list", "fiches": "gam-en-wiki-options-sheets",
           "profils": "gam-en-wiki-options-profiles", "erreurs": "gam-en-wiki-options-errors"},
    "fr": {"fenetre": "gam-fr-2-options"},
}


def page_options(L):
    X = TXT[L]
    o = ["[%s](../%s/Options.md)" % ("" + X["otherlink"] if L == "en" else "" + X["otherlink"], "fr" if L == "en" else "en")]
    o = ["> 🌐 " + o[0] + " · [🏠 " + ("Home" if L == "en" else "Accueil") + "](../Home.md)", "", "# " + X["opts"], "", X["head"], ""]
    o.append("> 📍 " + ("Open them with the **Options** button of the window, `/gam options`, or the game's Esc menu › Options › AddOns (`/gam options game`)."
                         if L == "en" else
                         "Ouvre-les par le bouton **Options** de la fenêtre, `/gam options`, ou le menu Échap › Options › AddOns du jeu (`/gam options jeu`)."))
    o.append("")
    groupes = {g["id"]: g for g in opt["groupes"]}
    manque = []
    for ong in opt["onglets"]:
        o.append("## " + {"fenetre": "🪟", "liste": "📋", "fiches": "📜", "profils": "🎒", "erreurs": "🐞"}[ong["id"]] + " " + T[L]["opt.onglet." + ong["id"]])
        o.append("")
        img = IMG[L].get(ong["id"], IMG["en"][ong["id"]])
        o.append("![%s](https://raw.githubusercontent.com/Squall98/GrimoireAddonManager/main/media/captures/%s.png)" % (T[L]["opt.onglet." + ong["id"]], img))
        o.append("")
        for gid in ong["groupes"]:
            g = groupes[gid]
            o.append("### " + T[L]["opt.groupe." + gid])
            o.append("")
            o.append("| %s | %s | %s | %s |" % (X["name"], X["what"], X["start"], X["adv"]))
            o.append("|---|---|---|---|")
            for e in g["elements"]:
                c = e.get("chemin")
                if c:
                    nom = T[L]["opt." + c].strip(" =")
                    d = aide("opt.%s.aide" % c, L)
                    if not d:
                        manque.append(c)
                        continue
                    if e["type"] == "choix":
                        d += " **%s%s:** %s." % (X["sep"], " " if L == "fr" else "", ", ".join(choix_txt(e, v, L) for v in e["choix"]))
                    elif e["type"] == "nombre":
                        d += " (" + X["range"].format(a=nombre_txt(e, e["min"], L), b=nombre_txt(e, e["max"], L)) + ")"
                    dep = val_depart(e, c, L)
                else:
                    a = e["action"]
                    nom = "🔘 " + T[L]["opt.action." + a]
                    d = aide("opt.action.%s.aide" % a, L)
                    if not d:
                        manque.append(a)
                        continue
                    dep = "(%s)" % X["btn"]
                o.append("| %s | %s | %s | %s |" % (esc(nom), esc(d), esc(dep), X["advyes"] if e.get("avance") else X["advno"]))
            o.append("")
    if manque:
        sys.exit("Descriptions manquantes : %s" % manque)
    return "\n".join(o)


def page_commandes(L):
    X = TXT[L]
    o = ["> 🌐 [%s](../%s/Commands.md)" % ("" + X["otherlink"] if L == "en" else "" + X["otherlink"], "fr" if L == "en" else "en") + " · [🏠 " + ("Home" if L == "en" else "Accueil") + "](../Home.md)", "",
         "# " + X["ctitle"], "", X["cintro"], "", X["cn"].format(n=len(reg["sous_commandes"])), "",
         "| %s | %s |" % X["ccol"], "|---|---|"]
    for s in reg["sous_commandes"]:
        n = T[L].get("sous.%s.nom" % s, s)
        d = T[L].get("sous.%s.desc" % s, "")
        if n == s or L == "en":
            cmd = "`/gam %s`" % n
        else:
            cmd = "`/gam %s`" % n
        o.append("| %s | %s |" % (cmd, esc(d)))
    o.append("")
    return "\n".join(o)


def main():
    for L in ("en", "fr"):
        (SORTIE / L).mkdir(parents=True, exist_ok=True)
        (SORTIE / L / "Options.md").write_text(page_options(L), encoding="utf-8")
        (SORTIE / L / "Commands.md").write_text(page_commandes(L), encoding="utf-8")
    print("Options.md et Commands.md écrits (en, fr).")


if __name__ == "__main__":
    main()
