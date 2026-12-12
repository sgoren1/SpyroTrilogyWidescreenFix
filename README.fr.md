# Spyro Reignited Trilogy – Fix Ultrawide / Widescreen (21:9 · 32:9)

🇬🇧 [English version](README.md)

> **Pourquoi ce projet**
> À la base, je l'ai fait juste pour moi. J'étais pas trop à l'aise avec les `.exe` signalés sur Nexus Mods, ni avec l'idée de lancer ce genre de programmes sans pouvoir vérifier ce qu'ils font. Donc je l'ai fait avec Claude : un simple script PowerShell qu'on peut ouvrir et lire avant de le lancer. Ça marche chez moi, alors je le partage si ça peut aider quelqu'un.
> Oui, c'est vibe-codé, et ça me va très bien, je voulais juste un fix simple et transparent. C'est tout.

Fix ultrawide pour **Spyro Reignited Trilogy (Steam, Windows)** :

- ✅ supprime les bandes noires sur les côtés ;
- ✅ champ de vision **Hor+** : même vue verticale qu'en 16:9, image élargie sur les côtés ;
- ✅ champ de vision supplémentaire réglable (+0 à +30 %), appliqué en direct ;
- ✅ se lance automatiquement avec le jeu depuis Steam.

Aucun exécutable, aucune DLL : juste un script PowerShell lisible et deux fichiers `.bat`.
**Aucun fichier du jeu n'est modifié** : le fix est appliqué dans la mémoire du jeu pendant qu'il tourne et disparaît à sa fermeture. Aucun accès réseau.

> Testé en 3440x1440 sur la version Steam actuelle (décembre 2026).

![En jeu en 21:9, sans bandes noires](docs/images/ingame-1.webp)

---

## Sommaire

1. [Captures d'écran](#captures-décran)
2. [Installation](#installation)
3. [Premier lancement : avertissement de sécurité Windows](#premier-lancement--avertissement-de-sécurité-windows)
4. [Fenêtre de réglages](#fenêtre-de-réglages)
5. [Comment vérifier que ça marche](#comment-vérifier-que-ça-marche)
6. [Désinstallation](#désinstallation)
7. [Dépannage](#dépannage)
8. [Fonctionnement](#fonctionnement)
9. [Limites connues](#limites-connues)
10. [Crédits](#crédits)

---

## Captures d'écran

**En jeu** – l'image remplit tout l'écran 21:9 (le HUD reste dans la zone 16:9 du centre, voir [Limites connues](#limites-connues)) :

![En jeu – niveau terminé](docs/images/ingame-1.webp)

![En jeu – autre exemple](docs/images/ingame-2.webp)

**Menu principal** – le menu reste en 16:9 (c'est une image fixe), mais on voit les **formes de losange en diagonale sur les côtés** : ça veut dire que le script a fonctionné. Sans le fix, ces côtés sont de simples bandes noires.

![Menu principal avec le fix actif](docs/images/main-menu.webp)

**Menu pause** – le menu pause est aussi en 16:9, mais **le décor du jeu reste visible en arrière-plan sur les côtés** au lieu de bandes noires.

![Menu pause avec le jeu visible sur les côtés](docs/images/pause-menu.webp)

---

## Installation

### 1. Télécharger

Allez sur la [**dernière release**](https://github.com/sgoren1/SpyroTrilogyWidescreenFix/releases/latest) et téléchargez **`SpyroUltrawide-v3.zip`**.

### 2. Mettre les fichiers dans un dossier permanent

Extrayez et copiez ces trois fichiers dans un dossier qui ne bougera pas, par exemple `C:\SpyroMods` :

- `SpyroUltrawide_Launcher.ps1`
- `Spyro_Auto.bat`
- `Spyro_Ultrawide.bat`

> Évitez les dossiers qui demandent les droits administrateur (comme `C:\Program Files`) : le script écrit ses réglages et son journal à côté de lui.

### 3. Options de lancement Steam

Dans Steam : clic droit sur **Spyro Reignited Trilogy** → **Propriétés** → **Général** → **Options de lancement**, et collez :

```
"C:\SpyroMods\Spyro_Auto.bat" %command%
```

(Adaptez le chemin si vous avez choisi un autre dossier. Gardez les guillemets et `%command%`.)

### 4. Jouer

Lancez le jeu normalement avec **Jouer** dans Steam. Dans les options du jeu, choisissez votre **résolution native** (ex. 3440x1440) en **plein écran**.

C'est tout : le fix démarre discrètement en arrière-plan avec le jeu et s'arrête quand vous quittez.

---

## Premier lancement : avertissement de sécurité Windows

Comme le fichier `.bat` vient d'Internet et n'est pas signé numériquement, Windows peut afficher cet avertissement la première fois :

![Fenêtre « Fichier ouvert – Avertissement de sécurité »](docs/images/security-warning.png)

Pour ne plus jamais le voir :

1. **Décochez** « Toujours demander avant d'ouvrir ce fichier ».
2. Cliquez sur **Exécuter**.

Il ne réapparaîtra plus.

> 🛡️ **Conseil de sécurité général** : ne lancez jamais un fichier `.bat` ou `.ps1` que vous ne connaissez pas et ne comprenez pas. Ces fichiers peuvent tout faire sur votre PC.
>
> Ici, tout est open source : vous pouvez lire `SpyroUltrawide_Launcher.ps1` (ouvrez-le dans le Bloc-notes) et les deux fichiers `.bat` avant de les lancer. Si vous n'êtes pas à l'aise avec le code, vous pouvez les coller dans un assistant IA (ChatGPT, Claude…) et lui demander de vérifier ce qu'ils font et si quelque chose semble suspect.

---

## Fenêtre de réglages

Double-cliquez sur **`Spyro_Ultrawide.bat`** pour ouvrir l'utilitaire Spyro Ultrawide :

![Fenêtre de réglages Spyro Ultrawide](docs/images/settings-window.png)

| Option | Effet |
|---|---|
| **Launch Spyro** | Lance le jeu depuis cette fenêtre (marche même sans les options de lancement Steam). |
| **Remove black bars** | Enlève les bandes noires verticales sur les côtés. |
| **Hor+ field of view** | Élargit l'image sur les côtés en gardant la vue verticale du 16:9. |
| **Extra field of view** | Élargit encore la vue, de +0 % à +30 %. |

⭐ **Par défaut et recommandé : +30 % de champ de vision supplémentaire.** Dès le premier lancement, les bandes noires sont enlevées, le Hor+ est activé et le champ de vision supplémentaire est à +30 %, sans avoir à ouvrir cette fenêtre.

- Les changements s'appliquent **en direct** pendant que le jeu tourne et sont enregistrés dans `SpyroUltrawide.json`.
- Le mode automatique lancé par Steam relit ce fichier en continu : vous pouvez donc ajuster les réglages avec la fenêtre en pleine partie.
- Si vous fermez la fenêtre, le fix reste actif jusqu'à la fermeture du jeu.
- Journal : `SpyroUltrawide.log`, dans le même dossier.

---

## Comment vérifier que ça marche

- **Menu principal** : des formes de losange / diagonales à gauche et à droite au lieu de bandes noires (voir capture plus haut).
- **En jeu** : l'image 3D remplit tout l'écran, sans bandes noires sur les côtés.
- **Menu pause** : le décor du jeu est visible sur les côtés.
- **Journal** : ouvrez `SpyroUltrawide.log`, vous devez voir `BB1 applied`, `BB2 applied` et `FOV applied`.

---

## Désinstallation

1. Videz les options de lancement dans Steam.
2. Supprimez le dossier (ex. `C:\SpyroMods`).

Rien d'autre à nettoyer : aucun fichier du jeu n'a été modifié.

---

## Dépannage

| Problème | Solution |
|---|---|
| Les bandes noires sont toujours là | Vérifiez les options de lancement Steam (chemin entre guillemets, suivi de `%command%`), puis regardez `SpyroUltrawide.log`. |
| Avertissement « Éditeur inconnu » à chaque fois | Décochez « Toujours demander avant d'ouvrir ce fichier », puis cliquez sur **Exécuter** (voir [Premier lancement](#premier-lancement--avertissement-de-sécurité-windows)). |
| Le journal dit *"Sequences not found"* / *"Unrecognized game version"* | Le jeu a été mis à jour et son code a changé. Le script ne modifie rien, par sécurité. Une mise à jour du fix est nécessaire. |
| Le journal dit *"access to the game denied"* | Le jeu tourne en administrateur : lancez aussi `Spyro_Ultrawide.bat` en administrateur (ou arrêtez de lancer le jeu en admin). |
| Tearing (lignes horizontales quand la caméra bouge) | Activez la V-Sync (dans le jeu ou le pilote graphique) ou G-Sync/FreeSync. L'image plus large demande plus au GPU. |
| Alerte antivirus | Tout fix de ce genre écrit dans la mémoire d'un autre programme, ce que certains antivirus n'aiment pas. Le script est en texte clair : lisez-le. |

---

## Fonctionnement

Une fois le jeu lancé (et son code déchiffré en mémoire par le DRM Steam), le script cherche trois séquences d'octets dans `Spyro-Win64-Shipping.exe`. Il vérifie que chacune existe **exactement une fois** et contient exactement les octets attendus ; sinon il ne modifie rien. Le jeu est mis en pause quelques millisecondes pendant l'écriture.

| Patch | Taille | Effet |
|---|---|---|
| BB1 | 1 octet | La caméra ignore le drapeau `bConstrainAspectRatio` (rectangle 16:9 forcé). |
| BB2 | 15 octets | Quand la zone de jeu Slate a une largeur fixe de 1920, renvoie une taille nulle pour qu'elle remplisse tout l'écran. |
| FOV | 72 octets | Recalcule les multiplicateurs de projection : `A = largeur/hauteur`, `Y = min(A, 16/9) × s`, `X = Y / A`, avec `s = 1 / (1 + extra)`. En 16:9 ou plus étroit, l'image est identique à l'originale. |

Tout est commenté dans `SpyroUltrawide_Launcher.ps1`. Les notes techniques complètes (adresses, désassemblage, vérifications) sont dans [`CLAUDE.md`](CLAUDE.md) (en anglais).

---

## Limites connues

- Les **menus** (écran titre, pause) restent dessinés en 16:9 : le jeu ou le fond du menu apparaît sur les côtés. Les étendre demanderait de modifier les fichiers `.pak` du jeu.
- Le **HUD** en jeu (gemmes, œufs, vies) reste dans la zone 16:9 du centre, pas dans les vrais coins de l'écran.
- Les **cinématiques vidéo** restent en 16:9.
- Une **mise à jour du jeu** peut changer le code : le script ne trouvera alors rien et ne modifiera rien (il l'indique dans le journal).
- **Version Steam uniquement** (pas testé sur Battle.net).

---

## Crédits

- Réalisé avec **[Claude](https://claude.ai)** (Anthropic) : rétro-ingénierie, scripts et guide.
- Logique du fix reprise du **script « Spyro Reignited Trilogy ultrawide & FOV » pour Flawless Widescreen** (communauté WSGF / PCGamingWiki) : BBFix1, BBFix2 et le principe du FOV.
- Voir aussi le **Spyro Reignited Trilogy Widescreen Fix** de xan1242 (WidescreenFixesPack de ThirteenAG).

Non affilié à Activision ni à Toys for Bob. Aucun fichier du jeu n'est distribué.

## Licence

MIT – voir [`LICENSE`](LICENSE).
