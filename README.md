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
- **Feuille blanche** (avant le test, si le chapitre a des notions) : 5, 10 ou 15 min pour écrire
  tout ce que tu sais, puis tu coches les notions écrites ; les oubliées passent en premier.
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
- **Cause de chaque erreur** (oubli, confusion, consigne mal lue, méthode, question fausse),
  résumée en fin de test et dans la page du chapitre.
- **Export / import** d'une sauvegarde (menu ⋮ de l'accueil), avec un rappel si la dernière date de plus de 7 jours.

![Accueil et matière](docs/captures_matiere.png)
![Notions et fin de test](docs/captures_notions.png)
![Feuille blanche et cause des erreurs](docs/captures_test_v2.png)

## Installer sur un téléphone Android

1. Télécharger `revision.apk` sur la page de la [dernière version](https://github.com/Bouyi-YTB/appli-revision/releases/latest).
2. L'ouvrir sur le téléphone (autoriser l'installation depuis cette source).

## Mises à jour

À chaque envoi sur `main`, GitHub teste l'appli, construit l'APK signé avec la clé fixe
(secrets `KEYSTORE_BASE64` et `KEYSTORE_PASSWORD`) et publie une nouvelle version.
Dans l'appli, un bandeau « Nouvelle version » apparaît à l'ouverture : un bouton
télécharge et installe la mise à jour. Les données restent.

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
