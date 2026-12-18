# App Bible — lecture, recherche, récits en commun et traditions chrétiennes

App iOS en SwiftUI pour lire la Bible en français, anglais et latin, la parcourir et y faire des recherches. Elle montre aussi les **récits et personnages que la Bible partage avec la Torah et le Coran**, à partir d'une sélection de versets. Elle présente enfin les **différents courants chrétiens** et explique pourquoi les Bibles diffèrent d'une tradition à l'autre. Tout fonctionne hors ligne, sans bibliothèque externe.

## Les textes

| Corpus | Texte | Code | Source | Droits |
|--------|-------|------|--------|--------|
| Bible | Louis Segond 1910 (français) | LSG | eBible.org `fraLSG` | Domaine public |
| Bible | World English Bible (anglais) | WEB | eBible.org `eng-web` | Domaine public |
| Bible | Vulgate clémentine (latin) | VUC | eBible.org `latVUC` | Domaine public |
| Torah | Texte hébreu, Codex de Leningrad | HBO | eBible.org `hboWLC` | Domaine public |
| Torah | JPS 1917 (traduction anglaise de référence pour les lecteurs juifs) | JPS | eBible.org `engjps` | Domaine public |
| Coran | Texte arabe vérifié | QAR | tanzil.net (« Simple ») | CC BY 3.0 : citer Tanzil, lien vers tanzil.net, texte non modifié |
| Coran | Pickthall 1930 (anglais) | QPK | tanzil.net/trans `en.pickthall` | Traduction du domaine public ; **fichier Tanzil réservé à un usage non commercial** |

Pour la Torah, seuls les cinq livres (Genèse à Deutéronome) sont importés.

> **Si l'app devient payante ou affiche de la publicité :** retirez `en.pickthall.txt` du dossier `sources` (l'entrée QPK est marquée `optional`), ou remplacez-le par une autre transcription de Pickthall. Le reste de l'app fonctionne sans changement, en arabe seul.

> **Français pour le Coran :** la seule traduction libre de droits est celle de Kasimirski (1840). Il n'en existe pas de fichier verset par verset prêt à l'emploi. Dès que vous en avez un au format `sourate|verset|texte`, ajoutez une entrée dans `translations.json` (`"corpus": "quran", "format": "tanzil", "language": "fr"`).

## Fonctionnalités

**Accueil et apparence (comme la version web)**
- **Onglet Accueil**, ouvert au lancement : verset du jour (le même pour tous ce jour-là, dans la traduction choisie ; copie et partage), reprise de la lecture, recherche directe, récit commun du jour, accès aux traditions, à la frise, aux canons et à l'explication Bible, Torah et Coran.
- Style inspiré des manuscrits enluminés : barres bleu lapis, ouverture de chapitre avec grand numéro et initiale dorée, numéros de verset en rouge dans la marge, liens vers le chapitre précédent et suivant par leur nom. Police de lecture : la serif du système (New York). Mode sombre automatique.

**Lecture et recherche (v1)**
- Lecture chapitre par chapitre, navigation par livre, choix de la traduction, taille du texte.
- Recherche plein texte sans tenir compte des accents ni des ligatures, ou par expression exacte entre guillemets.

**Récits en commun (v2, revu en v3)**

La Bible, la Torah et le Coran ne datent pas des mêmes époques et ne se correspondent pas verset par verset. L'app ne les « compare » donc pas : elle **rapproche des passages qui parlent des mêmes personnages ou des mêmes récits**, et donne le contexte historique de chacun.

- **Sélection** : touchez un ou plusieurs versets dans le lecteur. Une barre apparaît en bas avec **Récits communs**, **Copier** et **Annuler**.
- **Explication** : la première fois, un écran explique ce que l'app rapproche et ce qu'elle ne prétend pas faire (affirmer que les textes disent la même chose, établir une chronologie commune, trancher entre les traditions). Le bouton (i) le rouvre à tout moment.
- **Contexte** : chaque écran indique l'**époque racontée** (ex. « L'Exode : Moïse, situé par la tradition vers le XIIIe s. av. J.-C. ») et l'**époque de mise par écrit** de chaque texte (ex. Évangiles vers 65-100 apr. J.-C., Coran 610-632 apr. J.-C.). Les dates sont des estimations d'historiens, avec la tradition de chaque religion quand elle diffère (`TextContext.swift`).
- **Écran Récits en commun**, onglet **Torah** :
  - pour une sélection entre Genèse et Deutéronome, le même passage s'affiche en hébreu et en anglais (JPS). L'app convertit automatiquement la numérotation quand elle diffère : Genèse 31:55 en Louis Segond correspond à Genèse 32:1 en hébreu ;
  - pour d'autres sélections, ce sont les passages de la Torah cités ou liés (ex. Matthieu 22 renvoie à Deutéronome 6:5).
- **Écran Récits en commun**, onglet **Coran** : les passages répertoriés, en arabe et en anglais.
- **Recherche par mots**, en bas de chaque onglet :
  - l'app repère les noms propres de la sélection (Moïse, Noé, Marie, Joseph…), dans les trois langues, Vulgate déclinée comprise (*Moysi*, *Moysen*) ;
  - elle les cherche dans le Coran (Pickthall) ou la Torah (JPS) ;
  - chaque nom peut être activé ou désactivé ;
  - on peut aussi saisir ses propres mots, en anglais, en arabe ou en hébreu, sans les voyelles (« بسم » trouve « بِسْمِ »).
- **Pastilles de thèmes** sous le titre du chapitre, quand il contient un passage répertorié (ex. Genèse 6 → « Noé et le déluge »).
- **Onglet Récits communs** : les 40 thèmes, chacun avec ses passages de la Bible, de la Torah et du Coran, et un bouton « Lire dans la Bible ». L'onglet contient aussi l'écran **Sources et licences**, qui fournit l'attribution exigée par Tanzil.

**Traditions chrétiennes (v4)**
- **Onglet Traditions** : 12 fiches sur le même modèle (origine, organisation, Bible utilisée, pratiques, points distinctifs, présence aujourd'hui avec source et année), réparties en quatre groupes :
  - Églises anciennes : catholiques, orthodoxes, Églises orthodoxes orientales ;
  - Églises issues de la Réforme : luthériens, réformés et presbytériens, anglicans ;
  - mouvements protestants plus récents : baptistes, méthodistes, pentecôtistes, évangéliques ;
  - **groupes dont l'appartenance au christianisme est débattue** : Témoins de Jéhovah, Église de Jésus-Christ des saints des derniers jours. Leur fiche présente les deux points de vue côte à côte : comment ils se décrivent, et pourquoi la plupart des Églises ne les reconnaissent pas comme chrétiens.
- **Frise chronologique** : 18 dates, de Nicée (325) à la déclaration catholique-luthérienne de 1999, avec les séparations (451, 1054, 1517, 1534…) et les rapprochements (1948, 1965…).
- **Judaïsme et islam dans la frise** : histoire des textes (mise par écrit de la Torah, Septante, Mishna, révélation du Coran selon la tradition musulmane, Coran d'Othman, manuscrits, premières traductions et éditions, traductions utilisées par l'app) et grandes séparations (Samaritains ; pharisiens, sadducéens et esséniens ; karaïtes ; hassidisme ; judaïsme réformé ; succession de Mahomet, fitna et kharidjites, Kerbala, ismaéliens et duodécimains, Ahmadiyya). Côté chrétien s'ajoutent le concile d'Éphèse (431) et les anabaptistes (1525). 46 dates en tout ; filtre Tout / Christianisme / Judaïsme / Islam. Dates vérifiées le 16 déc. 2026.
- **Liens avec la lecture** :
  - dans la liste des livres, une étiquette « Deutérocanonique » sur Tobie, Judith, Sagesse, Maccabées…, et un écran qui explique pourquoi certaines Bibles ont plus de livres (66, 73, davantage chez les orthodoxes, 81 chez les Éthiopiens) ;
  - dans le menu des traductions, la tradition d'où vient chacune (ex. « Bible latine de l'Église catholique ») ;
  - dans les Psaumes, une note indique le numéro dans l'autre numérotation (ex. Psaume 22 de la Vulgate = Psaume 23 de la Louis Segond). La numérotation de chaque traduction est détectée automatiquement à la construction de la base ;
  - depuis une fiche, un bouton ouvre la traduction liée (ex. la Vulgate depuis la fiche catholique).

Les fiches sont dans `ios/Bible/traditions.json`. Les chiffres viennent des sources officielles de chaque Église ou d'organismes de recherche (Annuaire pontifical, Pew Research Center, fédérations mondiales…), avec leur année : ils sont à mettre à jour régulièrement. Comme les récits communs, **ces textes sont à faire relire par des membres de chaque tradition avant publication**.

## Les passages parallèles (`data-tools/parallels.json`)

40 thèmes de départ : Création, Adam, Caïn et Abel, Noé, Abraham, Lot, Joseph (4 épisodes), Moïse (9 épisodes), commandements, veau d'or, David et Goliath, Salomon et la reine de Saba, Élie, Jonas, Job, Zacharie, Annonciation, Nativité, miracles de Jésus, crucifixion, etc.

Chaque thème indique sa nature :
- **Récit commun** : même récit ou même personnage.
- **Citation** : renvoi explicite, par exemple Coran 5:45 qui cite « œil pour œil » comme loi de la Torah.
- **Divergence** : les textes s'opposent sur un point, par exemple la crucifixion.

Une note courte et factuelle accompagne le thème, ainsi que l'**époque racontée** (`period`).

> Ce fichier est une **base de départ** que j'ai rédigée. Faites-le relire avant publication, idéalement par des personnes qui connaissent chacune des traditions. Le format est expliqué en tête du fichier, et le script vérifie chaque référence à la construction (« ! parallèle … absent de … »).

## Étape 1 : construire la base de données (sur votre Mac)

Téléchargez ces fichiers dans `data-tools/sources/` :

| Fichier attendu | Où le trouver |
|-----------------|---------------|
| `fraLSG_vpl.zip` | https://ebible.org/details.php?id=fraLSG → *Show formats for developers* → VPL |
| `eng-web_vpl.zip` | https://ebible.org/details.php?id=eng-web → idem |
| `latVUC_vpl.zip` | https://ebible.org/details.php?id=latVUC → idem |
| `hboWLC_vpl.zip` | https://ebible.org/details.php?id=hboWLC → idem |
| `engjps_vpl.zip` | https://ebible.org/details.php?id=engjps → idem |
| `quran-simple.txt` | https://tanzil.net/download → type **Simple**, format **Text (with aya numbers)** |
| `en.pickthall.txt` | https://tanzil.net/trans → *Pickthall* (anglais), format **Text** |

Si les noms de fichiers diffèrent, ajustez `translations.json`. Ensuite :

```bash
cd data-tools
python3 build_bible_db.py translations.json bible.sqlite
```

À vérifier dans ce que le script affiche :
- Chaque texte annonce son nombre de versets. Comptez environ 6 236 versets pour le Coran.
- La Torah hébraïque et la JPS doivent afficher « numérotation hébraïque ». La Louis Segond et la WEB ne doivent pas l'afficher.
- Aucune ligne « ! parallèle … absent de … » ne doit apparaître, sinon une référence de `parallels.json` est à corriger.

## Étape 2 : ouvrir le projet Xcode

Le dépôt contient un projet Xcode prêt à l'emploi : `ios/Bible.xcodeproj` (Xcode 16 ou plus récent).

1. Copiez `bible.sqlite`, construit à l'étape 1, dans le dossier `ios/Bible/`. Le projet inclut automatiquement tout ce que contient ce dossier : code, `traditions.json` et base de données. Il n'y a rien à glisser ni à cocher.
2. Ouvrez `ios/Bible.xcodeproj`.
3. Dans la cible **Bible**, onglet *Signing & Capabilities*, choisissez votre équipe (*Team*). Remplacez aussi l'identifiant `io.github.j-dubreuil.bibleapp` par le vôtre, par exemple `fr.votrenom.bible`. Il doit être unique sur l'App Store.
4. Lancez l'app sur le simulateur (⌘R).

> Si vous aviez créé votre propre projet Xcode avec les versions précédentes de ce guide, vous pouvez le supprimer et utiliser celui-ci.

## Compilation automatique sur GitHub

À chaque envoi sur la branche `main`, GitHub compile l'app sur un Mac, pour le simulateur iOS (`.github/workflows/build.yml`). Le résultat est visible dans l'onglet **Actions** du dépôt : une coche verte si tout compile, une croix rouge avec la liste des erreurs sinon. Le journal complet est téléchargeable avec chaque exécution (« journal-compilation »).

Cette compilation vérifie le code, mais elle ne publie rien et ne signe pas l'app (pour cela, voir « Publier sur TestFlight » ci-dessous). La base `bible.sqlite` n'est pas versionnée : l'app compilée sur GitHub s'ouvre donc sur le message « Bible indisponible ». C'est normal.

## Publier sur TestFlight (sans Mac)

Le workflow `.github/workflows/testflight.yml` construit la base des textes, l'intègre à l'app, compile et signe l'app sur un Mac de GitHub, puis l'envoie sur App Store Connect. On l'installe ensuite sur iPhone avec l'app **TestFlight**. Il se lance quand une version est publiée dans l'onglet **Releases** (étiquette `vX.Y`, qui devient le numéro de version), ou à la main : onglet **Actions** › *Publier sur TestFlight* › *Run workflow*. Tant que les secrets ci-dessous manquent, il s'arrête aussitôt avec un simple avertissement.

**À faire une fois :**

1. **Compte développeur** : adhérer à l'Apple Developer Program (environ 99 € par an) sur https://developer.apple.com/programs/ . Notez votre **Team ID** (10 caractères), visible dans *Membership details*.
2. **Fiche de l'app** : dans https://appstoreconnect.apple.com › *Apps* › *+* › *New App*, plateforme iOS, nom, langue principale français, et un **Bundle ID** définitif (par exemple `fr.votrenom.bible`), à créer au besoin dans *Certificates, Identifiers & Profiles* › *Identifiers*.
3. **Clé d'API** : dans App Store Connect › *Users and Access* › *Integrations* › *App Store Connect API*, créez une clé avec le rôle **Admin** (nécessaire pour que la compilation crée elle-même certificats et profils). Notez son **Key ID** et l'**Issuer ID** affiché au-dessus, et téléchargez le fichier `AuthKey_XXXX.p8` (téléchargeable une seule fois).
4. **Secrets GitHub** : dans ce dépôt, *Settings* › *Secrets and variables* › *Actions* › *New repository secret* :

   | Nom | Valeur |
   |---|---|
   | `APPLE_TEAM_ID` | le Team ID |
   | `APP_STORE_CONNECT_KEY_ID` | le Key ID |
   | `APP_STORE_CONNECT_ISSUER_ID` | l'Issuer ID |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | tout le contenu du fichier `.p8`, lignes `BEGIN` et `END` comprises |

   Puis, onglet *Variables* › *New repository variable* : `BUNDLE_ID` = le Bundle ID de l'étape 2 (sinon c'est l'identifiant provisoire du projet, `io.github.j-dubreuil.bibleapp`, qui est utilisé).
5. **Testeurs** : une fois la première compilation traitée par Apple (10 à 30 minutes après l'envoi), ajoutez-vous dans App Store Connect › votre app › *TestFlight* › *Internal Testing*, puis installez l'app TestFlight sur l'iPhone et acceptez l'invitation.

L'app déclare ne pas utiliser de chiffrement soumis à déclaration (`ITSAppUsesNonExemptEncryption = NO`) : aucune question d'export à chaque envoi. Chaque envoi reçoit un numéro de compilation croissant (le numéro d'exécution GitHub).

## Organisation du code

```
data-tools/
  build_bible_db.py    sources → bible.sqlite (recherche FTS5, parallèles, noms)
  books.py             livres bibliques (noms FR/EN/LA) et 114 sourates
  names.py             équivalences de noms propres (Moïse / Moses / Moys…)
  parallels.json       thèmes parallèles Bible / Torah / Coran
  translations.json    textes à intégrer, avec la tradition d'où vient chacun
ios/Bible/
  (Bible.xcodeproj)           le projet Xcode, qui inclut tout le dossier ios/Bible/
  BibleApp.swift              point d'entrée, onglets Accueil / Lire / Rechercher / Récits / Traditions
  HomeView.swift              onglet Accueil
  BibleStore+Home.swift       verset et récit commun du jour
  Theme.swift                 couleurs, polices, style des barres de navigation
  Assets.xcassets/            icône de l'app (livre ouvert doré sur fond lapis, comme la version web)
  BibleStore.swift            état : traduction, position, sélection, parallèles, noms
  BibleDatabase.swift         accès SQLite
  Models.swift                types : Passage, Parallel, Translation…
  Versification.swift         numérotation standard → hébraïque (Torah)
  SearchQuery.swift           requêtes FTS5, normalisation (accents, voyelles hébraïques et arabes)
  ReaderView.swift            lecteur, sélection de versets, pastilles de thèmes
  CompareView.swift           écran Récits en commun (Torah / Coran)
  SharedStoriesIntroView.swift  explication : ce que l'app rapproche et ce qu'elle ne prétend pas faire
  TextContext.swift           époques de mise par écrit de chaque texte
  KeywordSearchSection.swift  recherche par noms propres et mots
  PassageViews.swift          affichage d'un passage (gauche à droite ou droite à gauche)
  ParallelsView.swift         onglet Récits communs, détail d'un thème, sources et licences
  Traditions.swift            modèle des fiches (lecture de traditions.json)
  TraditionsView.swift        onglet Traditions, fiche, frise, explication des canons
  PsalmNumbering.swift        correspondance des Psaumes entre numérotation grecque et hébraïque
  traditions.json             les 12 fiches et la frise (à inclure dans la cible Xcode)
  BookListView.swift          liste des livres et chapitres
  SearchView.swift            recherche dans la Bible
```

## Points à connaître

- **Numérotation des Psaumes** : la Vulgate suit la numérotation grecque, par exemple Psaume 37 = Psaume 36. Les parallèles qui citent un psaume ne correspondent donc pas en latin.
- **Le Coran ne suit pas l'ordre biblique** : il n'existe pas de correspondance verset à verset. D'où la liste de parallèles, complétée par la recherche par mots.
- **Ton neutre** : les notes décrivent ce que dit chaque texte, sans trancher entre les traditions. Gardez ce principe si vous en ajoutez.
- **Apple** : une app qui présente plusieurs textes religieux est acceptée sur l'App Store. Indiquez clairement les sources (écran « Sources et licences ») et soignez la description de la fiche.

## Prochaines étapes possibles

1. Traduction française du Coran (Kasimirski) dès qu'une source exploitable est trouvée
2. Faire relire et enrichir `parallels.json`
3. Affichage de deux traductions bibliques côte à côte
4. Favoris, surlignage, notes personnelles
5. Icône, captures d'écran et fiche App Store
