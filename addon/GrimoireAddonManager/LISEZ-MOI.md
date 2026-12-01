# Grimoire Addon Manager (GAM)

Gestionnaire d'add-ons pour **World of Warcraft Forever** (client 1.60.1). Il range tous tes add-ons dans une seule
fenêtre : tu les allumes ou les éteins d'un clic, une fiche te dit à quoi chacun sert, et les profils (Leveling, Donjon,
Pêche, Minimal…) allument d'un coup tout un jeu d'add-ons.

## Installer

1. Ferme le jeu.
2. Copie le dossier `GrimoireAddonManager` dans `World of Warcraft\_forever_\Interface\AddOns\`
   (on doit trouver `…\AddOns\GrimoireAddonManager\GrimoireAddonManager.toc`, sans dossier en trop au milieu).
3. Lance le jeu. Sur l'écran des personnages, bouton **AddOns** : vérifie que « Grimoire Addon Manager » est coché.

Tes réglages, profils, notes et favoris ne sont pas dans ce dossier (le jeu les garde dans
`WTF\Account\…\SavedVariables\`) : réinstaller ou mettre à jour l'add-on ne les efface pas.

## Les commandes principales

On les tape dans le chat. `/gam`, `/maa` et `/mesaddons` marchent pareil ; les mots anglais aussi (`/gam help`).

| Commande | Ce qu'elle fait |
|---|---|
| `/gam` | ouvre la fenêtre |
| `/gam aide` | la liste des commandes dans le chat |
| `/gam antiseche` | toutes les commandes, cliquables (aussi l'icône de parchemin en haut de la fenêtre) |
| `/gam visite` | relance la visite guidée |
| `/gam profil Donjon` | applique un profil (puis recharge) |
| `/gam recharger` | applique les changements en attente |
| `/gam annuler` | défait le dernier changement |
| `/gam erreurs` | la fenêtre des erreurs Lua |
| `/gam depannage` puis `/gam retour` | tout éteindre sauf l'essentiel, puis tout remettre comme avant |
| `/gam resume` | l'état en une ligne |
| `/gam partage` | partager des profils avec d'autres joueurs (et ta sauvegarde perso) |
| `/gam ia` | mettre les fiches à jour avec une IA |
| `/gam comparer` | comparer deux add-ons en doublon (`/gam comparer liste` : toutes les paires) |

On ouvre aussi la fenêtre par le bouton rond de la minicarte, par le menu Échap › AddOns, ou par une touche
(menu Raccourcis du jeu).

**À retenir :** cocher ou décocher ne change rien tant que tu n'as pas cliqué **Recharger** en bas de la fenêtre.

## Partager des profils, fiches par une IA

- **Partage** (bouton du pied, `/gam partage`) : coche les profils à donner à un ami, **Exporter**, Ctrl+C, envoie le
  texte ; pour en recevoir, colle le texte puis **Vérifier** et garde les profils que tu veux. Case **Avec ma
  sauvegarde perso** pour changer de PC (notes, favoris, options).
- **Fiches par IA** (bouton **Avec une IA** sous la fiche, `/gam ia`) : un prompt à coller dans Claude, Gemini,
  ChatGPT… qui rend un bloc de fiches à recoller ici. Pour une seule fiche à la main : **Modifier la fiche**.
- Avant d'appliquer : aperçu de chaque changement et choix des parties ; **Annuler le dernier import** remet tout comme
  avant.

## Doublons

- Badge **⚠ Doublon** sur chaque add-on qui a un doublon installé (**Doublon actif** quand les deux sont allumés) ;
  l'infobulle et la fiche nomment l'autre add-on, le conseillé et pourquoi. Filtre **Doublons** pour les voir tous.
- **Comparer** (bouton sous les doublons de la fiche, clic droit **Comparer avec…**, `/gam comparer`) : les deux côte
  à côte, **Activer / Désactiver** chacun, **Garder seulement lui**, puis **Recharger**. Rien n'est supprimé.

## Où sont les réglages

- Bouton **Options** de la fenêtre, `/gam options`, ou Échap › Options › AddOns (`/gam options jeu`).
- Onglets à gauche (Fenêtre, Liste, Fiches, Profils, Erreurs) ; coche « Montrer les réglages avancés » pour les
  réglages fins.

## En cas de souci

1. **La fenêtre ne s'ouvre pas** : vérifie que l'add-on est coché sur l'écran des personnages ; essaie `/mesaddons`
   (si un autre add-on a pris `/gam`) ou le bouton de la minicarte.
2. **Un add-on ne se charge pas** : lis la raison écrite à droite de sa ligne (dépendance manquante, périmé…).
   Pour un add-on « périmé » : `/gam perimes on`, puis recharge.
3. **Des erreurs Lua** : `/gam erreurs`, choisis l'erreur, bouton **Copier**, et donne-la à qui t'aide.
4. **Trouver l'add-on qui casse tout** : `/gam depannage`, recharge, teste ; `/gam retour` remet tout comme avant.
5. **La fenêtre s'affiche mal** : `/gam diag` puis `/reload`, et transmets le résultat (il est dans la sauvegarde).

Le mode d'emploi complet (maquette cliquable, toutes les commandes et options, FAQ) est dans `mode-d-emploi.html`.
