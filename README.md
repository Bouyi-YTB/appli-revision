# Appli de révision

Une appli pour réviser et s'organiser, faite avec Flutter (un seul code pour Android et iPhone).
Pas d'IA, pas de compte, pas de serveur : les données restent sur le téléphone,
avec une sauvegarde en fichier.

## Étape 1 (cette version)

- **Matières** avec un objectif sur 20, un coefficient et une limite du rouge (10/20 par défaut, réglable).
- **Chapitres**, découpés en **notions**, avec leurs **questions**.
  Le plus rapide : coller la fiche de chapitre. Chaque titre `#` devient une notion,
  chaque ligne `question | réponse` une question rangée sous ce titre.
  Chaque notion a un type (vocabulaire, définition, formule, raisonnement), qui servira à l'étape 6.
- **Test cours caché** : une question à la fois, tu écris ta réponse sur ta feuille,
  tu regardes la correction, tu dis juste / à moitié / faux.
  Puis **reprise** des seules erreurs jusqu'à tout juste.
  Seule la note du **premier passage** compte. Elle est calculée **par notion** :
  chaque notion pèse autant, quel que soit son nombre de questions.
  À la fin, l'appli montre les notions sous ton objectif.
- **Couleur** de chaque chapitre et de chaque notion d'après le dernier test : vert = objectif atteint,
  orange = entre la limite du rouge et l'objectif, rouge = en dessous, gris = jamais testé.
- **Contrôles** : date et chapitres à l'avance, puis la vraie note
  (pour vérifier plus tard si les couleurs prédisent bien).
- **Journal** des réponses : on ajoute, on ne modifie jamais.
- **Export / import** d'une sauvegarde (menu ⋮ de l'accueil), avec un rappel si la dernière date de plus de 7 jours.

![Accueil et matière](docs/captures_matiere.png)
![Notions et fin de test](docs/captures_notions.png)

## Installer sur un téléphone Android

À chaque envoi sur `main`, GitHub construit l'APK tout seul :
onglet **Actions** → dernier passage vert → **appli-revision-apk** (en bas) → dézipper → ouvrir le `.apk`
sur le téléphone (autoriser l'installation depuis cette source).

## Organisation du code

- `packages/moteur/` : le moteur, en Dart pur (données, journal, séances, couleurs), avec ses tests.
- `lib/` : les écrans Flutter et le stockage sur l'appareil.

```
cd packages/moteur && dart test   # tests du moteur
flutter test                      # tests des écrans
flutter run                       # lancer l'appli
```

## Suite prévue

Juste après l'étape 1 : tâches et objectifs (priorités, durée, lieu) et bilan du soir.
Puis : cours découpé en passages, calendrier et couleurs (J+2, 7, 14, 21), cartes, « quoi réviser maintenant ».
