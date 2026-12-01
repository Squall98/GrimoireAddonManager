> 🌐 [Read in English](../en/Export-and-import.md) · [🏠 Accueil](../Home.md)

# 🔁 Partager des profils, fiches par IA

Deux fenêtres, deux usages. Un add-on ne peut pas écrire de fichier : tout passe par une **zone de texte** que tu copies (Ctrl+C) ou dans laquelle tu colles (Ctrl+V). Rien n'est changé avant **Appliquer**, et chaque fenêtre a son **Annuler le dernier import**.

## 🤝 Partager des profils
Bouton **Partage** en bas de la fenêtre, **Partager des profils…** dans la fenêtre des profils, ou `/gam partage`.

**Donner des profils à un ami**
1. Coche les profils à donner (Leveling, Donjon, les tiens…) ; **Tout cocher / Tout décocher** aident.
2. **Exporter les profils cochés** : le texte (`GAM-REGLAGES:1`…) est sélectionné, **Ctrl+C**, envoie-le.

**Recevoir des profils**
1. Colle le texte reçu, **Vérifier le texte collé**.
2. L'aperçu montre **une case par profil** (ajouté ou remplacé) : décoche ceux que tu ne veux pas, puis **Appliquer**.

**Changer de PC** : coche aussi **Avec ma sauvegarde perso** (notes, étiquettes, utilité, favoris, verrous, profil actuel, options changées).

Le texte finit par une ligne de contrôle : s'il a été coupé ou retouché, il est refusé.

## 🤖 Fiches par IA
Bouton **Avec une IA** sous la fiche (à côté de **Modifier la fiche**, qui sert à remplir une fiche toi-même), ou `/gam ia`.
1. Choisis **Prompt : tous les add-ons** ou **sans fiche seulement**, puis **Prompt pour une IA**, Ctrl+C.
2. Colle-le dans l'IA de ton choix (Claude, Gemini, ChatGPT…) : elle cherche chaque add-on sur Internet, vérifie s'il marche sur Forever et rend un **bloc** `GAM-FICHES:1` … `GAM-FIN`.
3. Colle ce bloc, **Vérifier le texte collé** : l'aperçu montre chaque champ, ancien → nouveau. Décoche ce que tu ne veux pas (français, anglais, liens, classement), puis **Appliquer**.

Les fiches importées passent **par-dessus** les fiches livrées (badge « fiche importée ») ; ce que tu as modifié toi-même en jeu reste devant. **Revenir aux fiches d'origine** les retire toutes.

## 🛡️ Sécurité
Rien n'est jamais exécuté : le texte est seulement lu. Chaque ligne est vérifiée (format, version, champs connus, longueur, liens CurseForge seulement, catégories connues, date) ; au moindre doute le texte est refusé avec le numéro de la ligne. Un texte collé dans la mauvaise fenêtre est refusé avec le nom de la bonne.

## ⌨️ Commandes
`/gam partage` · `/gam partage exporter` · `/gam partage annuler` · `/gam ia` · `/gam ia prompt` · `/gam ia annuler` · `/gam ia origine`.
