# Changelog

What changed in each version of Grimoire Addon Manager (GAM). Newest first.

## v1.4.0 (2026-11-19)

**Added**
- Duplicates: a « ⚠ Duplicate » badge on every add-on that has an installed duplicate, with the other add-on named in the tooltip and the sheet.
- Advice for each pair: the recommended add-on (or « your choice », or « keep both ») and why, checked online.
- « Compare » view: both add-ons side by side (what each does, what it has on top, commands), Enable / Disable, « Keep only this one », Undo and Reload; nothing is deleted. « Compare » button in the sheet, right-click « Compare with… », /gam compare.

**Changed**
- « Duplicates » filter: every add-on with an installed duplicate, not only when both are on.
- Sheets reviewed: Zygor (Zygor Elite subscription required, Zygor Client optional), Naowh Forever module commands, Spoken Books (now in Spoken) as a duplicate of Spoken.

## v1.3.5 (2026-11-18)

**Added**
- Sheet editor: a « Clear all » button on each block.

**Changed**
- Sheets by AI: the « Prompt: … » choice is a drop-down list.
- « With an AI » types the add-on in the search and ticks it; closing the window clears the selection.

**Fixed**
- A sheet text you emptied in game no longer hides an imported sheet: the import replaces it.

## v1.3.4 (2026-11-18)

**Added**
- Sheets by AI: a list of your add-ons to tick (with a search box). « Prompt: ticked add-ons » puts only those in the prompt, even if they already have a sheet, to update them. The « With an AI » button of a sheet ticks that add-on.

**Fixed**
- A sheet you emptied in game now counts as « no sheet » (AI prompt, Filter, badge, /gam sansfiche).

## v1.3.3 (2026-11-18)

**Changed**
- Sheets by AI: a wrong line no longer refuses the whole block. It is skipped and shown in the preview (line number and reason); the rest is imported. Extra or unknown categories are dropped, the valid ones kept.
- Share: with no profile ticked and « personal backup » ticked, the message says that only your backup is exported.

## v1.3.2 (2026-11-17)

**Fixed**
- Escape closes only the window on top (Settings, Share, Profiles…), no longer the main window with it.
- « Help (wiki) » box tidied up: title, help line and address no longer overlap.
- Import preview: the arrows showed as small squares (missing from the game font), now « -> ».

## v1.3.1 (2026-11-17)

**Added**
- Two separate windows: « Share profiles » (Share button of the footer, /gam share) to tick the profiles to give a friend, and « Sheets by AI » (« With an AI » button under the sheet, /gam ai) to update your sheets with an AI.
- When importing profiles, one box per profile: take only the ones you want. Your personal backup (notes, favourites, settings) is an option.
- Settings open in their own window, next to the main one, so you see every change live. Options button in the top bar.
- Drop-down lists for every setting with choices, sliders for large numbers (window opacity from 20 to 100 %), a tooltip on every setting, and an « Help (wiki) » button that gives the wiki address to copy.

**Changed**
- The cheat sheet button is now a note icon instead of « ? ».
- Undo is separate for profiles and for sheets.

**Fixed**
- The window moves again when you hold the top bar (also Profiles, Errors, Cheat sheet).
- The « pending » text of the footer is no longer hidden behind the Share button.

## v1.3.0 (2026-11-17)

**Added**
- Export / import window (Share button in the footer, /gam share): all your settings (profiles, locks, notes, tags, usefulness, favourites, options) as a text to copy and paste back on another PC.
- Safe import: the text is strictly checked (version, checksum), a preview shows every change, you pick the parts to import, and « Undo last import » puts everything back. Nothing from the text is ever run.
- « Prompt for an AI » button: a ready-to-paste prompt (your add-ons, their .toc details and current sheets, precise instructions) for Claude, Gemini, ChatGPT… The block the AI returns updates your sheets, with a field-by-field preview.
- Imported sheets are kept in your saved variables, shown on top of the shipped sheets (« imported sheet » badge); « Back to original sheets » removes them. Your own in-game edits still come first.

## v1.2.1 (2026-11-17)

**Added**
- Sheets for Grimoire Addon Manager itself and for GearQuest Forever: Item Stats.

**Fixed**
- CurseForge links checked and added for Spoken, its French voice packs, Pawn, Curator and Zephras Collector.
- Zephras Collector sheet: nothing is sent until you upload your save yourself.

## v1.2.0 (2026-11-17)

**Added**
- FR / EN button in the window: switch the language in one click (the interface reloads).

**Changed**
- Mini version tidied up: narrower window, short « GAM » title, simpler top bar and footer.
- /gam is now the main command everywhere (the cheat sheet shows it first). /maa and /mesaddons still work.
- Options that mentioned « chips » now point to the Filter list.
- Larger command box on the sheet.

## v1.1.2 (2026-11-17)

**Fixed**
- A few English texts still said « My Add-ons » instead of Grimoire Addon Manager.

## v1.1.1 (2026-11-17)

**Changed**
- The add-on folder is now called GrimoireAddonManager.

**Good to know**
- Your settings, profiles and notes are kept. If an old « MesAddons » folder is still in Interface\AddOns, remove it.

## v1.1.0 (2026-11-17)

**Added**
- New /gam command, alongside /maa and /mesaddons.

**Changed**
- New name: Grimoire Addon Manager (GAM).

## v1.0.0 (2026-11-15)

**Added**
- First release: grimoire window (categories, list, sheet), on / off in one click with Reload and Undo.
- 102 add-on sheets, tooltips, personal notes, favourites and tags.
- Profiles (ready-made and your own), lock, trial mode and safe mode.
- Lua error window, memory and CPU per add-on, cheat sheet of every command, guided tour, options in 5 tabs.

---

# Nouveautés

Ce qui change à chaque version de Grimoire Addon Manager (GAM). La plus récente en haut.

## v1.4.0 (2026-11-19)

**Ajouts**
- Doublons : badge « ⚠ Doublon » sur chaque add-on qui a un doublon installé, avec l'autre add-on nommé dans l'infobulle et la fiche.
- Conseil pour chaque paire : l'add-on conseillé (ou « au choix », ou « garder les deux ») et pourquoi, vérifié sur Internet.
- Vue « Comparer » : les deux add-ons côte à côte (ce que fait chacun, ce qu'il a en plus, commandes), Activer / Désactiver, « Garder seulement lui », Annuler et Recharger ; rien n'est supprimé. Bouton « Comparer » dans la fiche, clic droit « Comparer avec… », /gam comparer.

**Changements**
- Filtre « Doublons » : tous les add-ons qui ont un doublon installé, pas seulement ceux dont les deux sont allumés.
- Fiches revues : Zygor (abonnement Zygor Elite obligatoire, Zygor Client facultatif), commandes des modules Naowh Forever, Spoken Books (now in Spoken) en doublon de Spoken.

## v1.3.5 (2026-11-18)

**Ajouts**
- Éditeur de fiche : un bouton « Tout effacer » sur chaque bloc.

**Changements**
- Fiches par IA : le choix « Prompt : … » est une liste déroulante.
- « Avec une IA » tape l'add-on dans la recherche et le coche ; fermer la fenêtre efface la sélection.

**Corrections**
- Un texte de fiche vidé en jeu ne cache plus une fiche importée : l'import le remplace.

## v1.3.4 (2026-11-18)

**Ajouts**
- Fiches par IA : une liste de tes add-ons à cocher (avec une recherche). « Prompt : add-ons cochés » ne met qu'eux dans le prompt, même s'ils ont déjà une fiche, pour les mettre à jour. Le bouton « Avec une IA » d'une fiche coche cet add-on.

**Corrections**
- Une fiche vidée en jeu compte maintenant comme « sans fiche » (prompt IA, Filtre, badge, /gam sansfiche).

## v1.3.3 (2026-11-18)

**Changements**
- Fiches par IA : une ligne fautive ne fait plus refuser tout le bloc. Elle est écartée et signalée dans l'aperçu (numéro de ligne et raison) ; le reste est importé. Les catégories inconnues ou en trop sont écartées, les bonnes gardées.
- Partage : sans profil coché mais avec « sauvegarde perso », le message dit que seule ta sauvegarde est exportée.

## v1.3.2 (2026-11-17)

**Corrections**
- Échap ferme seulement la fenêtre du dessus (Options, Partage, Profils…), plus la fenêtre principale avec.
- Cadre « Aide (wiki) » remis en ordre : le titre, l'aide et l'adresse ne se chevauchent plus.
- Aperçu des imports : les flèches s'affichaient en petits carrés (absentes de la police du jeu), maintenant « -> ».

## v1.3.1 (2026-11-17)

**Ajouts**
- Deux fenêtres séparées : « Partager des profils » (bouton Partage du pied, /gam partage) pour cocher les profils à donner à un ami, et « Fiches par IA » (bouton « Avec une IA » sous la fiche, /gam ia) pour mettre tes fiches à jour avec une IA.
- À l'import de profils, une case par profil : ne prends que ceux que tu veux. Ta sauvegarde perso (notes, favoris, options) est en option.
- Les options s'ouvrent dans leur propre fenêtre, à côté de la principale : tu vois chaque changement en direct. Bouton Options dans la barre du haut.
- Listes déroulantes pour chaque réglage à choix, curseurs pour les grands nombres (opacité de la fenêtre de 20 à 100 %), une infobulle sur chaque réglage, et un bouton « Aide (wiki) » qui donne l'adresse du wiki à copier.

**Changements**
- Le bouton de l'antisèche est maintenant une icône de note au lieu du « ? ».
- L'annulation est séparée pour les profils et pour les fiches.

**Corrections**
- La fenêtre se déplace de nouveau en tenant la barre du haut (aussi Profils, Erreurs, Antisèche).
- Le texte « en attente » du pied n'est plus caché derrière le bouton Partage.

## v1.3.0 (2026-11-17)

**Ajouts**
- Fenêtre Exporter / importer (bouton Partage du pied, /gam partage) : tous tes réglages (profils, verrous, notes, étiquettes, utilité, favoris, options) en un texte à copier, puis à recoller sur un autre PC.
- Import sûr : le texte est vérifié strictement (version, somme de contrôle), un aperçu montre chaque changement, tu choisis les parties à importer, et « Annuler le dernier import » remet tout comme avant. Rien du texte n'est jamais exécuté.
- Bouton « Prompt pour une IA » : un prompt prêt à coller (tes add-ons, leur .toc et leurs fiches actuelles, des consignes précises) dans Claude, Gemini, ChatGPT… Le bloc rendu par l'IA met tes fiches à jour, avec un aperçu champ par champ.
- Les fiches importées sont gardées dans tes sauvegardes, par-dessus les fiches livrées (badge « fiche importée ») ; « Revenir aux fiches d'origine » les retire. Tes modifications faites en jeu passent toujours devant.

## v1.2.1 (2026-11-17)

**Ajouts**
- Fiches pour Grimoire Addon Manager lui-même et pour GearQuest Forever : Item Stats.

**Corrections**
- Liens CurseForge vérifiés et ajoutés pour Spoken, ses packs de voix français, Pawn, Curator et Zephras Collector.
- Fiche de Zephras Collector : rien n'est envoyé tant que tu n'envoies pas toi-même ta sauvegarde.

## v1.2.0 (2026-11-17)

**Ajouts**
- Bouton FR / EN dans la fenêtre : change la langue d'un clic (l'interface se recharge).

**Changements**
- Version mini remise en ordre : fenêtre plus étroite, titre court « GAM », barre du haut et pied simplifiés.
- /gam devient la commande principale partout (l'antisèche l'affiche en premier). /maa et /mesaddons marchent toujours.
- Les options qui parlaient de « puces » renvoient maintenant à la liste Filtre.
- Case des commandes plus grande sur la fiche.

## v1.1.2 (2026-11-17)

**Corrections**
- Quelques textes anglais disaient encore « My Add-ons » au lieu de Grimoire Addon Manager.

## v1.1.1 (2026-11-17)

**Changements**
- Le dossier de l'add-on s'appelle maintenant GrimoireAddonManager.

**Bon à savoir**
- Tes réglages, profils et notes sont gardés. Si un ancien dossier « MesAddons » est encore dans Interface\AddOns, retire-le.

## v1.1.0 (2026-11-17)

**Ajouts**
- Nouvelle commande /gam, en plus de /maa et /mesaddons.

**Changements**
- Nouveau nom : Grimoire Addon Manager (GAM).

## v1.0.0 (2026-11-15)

**Ajouts**
- Première version : fenêtre grimoire (catégories, liste, fiche), allumer / éteindre d'un clic avec Recharger et Annuler.
- 102 fiches d'add-ons, infobulles, notes perso, favoris et étiquettes.
- Profils (prêts et les tiens), verrou, mode essai et mode dépannage.
- Fenêtre des erreurs Lua, mémoire et processeur par add-on, antisèche de toutes les commandes, visite guidée, options en 5 onglets.
