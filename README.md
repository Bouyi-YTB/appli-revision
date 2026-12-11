# Appli de révision

Une appli pour réviser et s'organiser, faite avec Flutter (un seul code pour Android et iPhone).
Pas d'IA, pas de compte, pas de serveur : les données restent sur le téléphone,
avec une sauvegarde en fichier.

## Étape 1 (cette version)

- **Matières** avec un objectif sur 20.
- **Chapitres** et leurs **questions** (une par une, ou collées d'un coup : `question | réponse`, une par ligne).
- **Test cours caché** : une question à la fois, tu écris ta réponse sur ta feuille,
  tu regardes la correction, tu dis juste / à moitié / faux.
  Puis **reprise** des seules erreurs jusqu'à tout juste.
  Seule la note du **premier passage** compte.
- **Couleur** de chaque chapitre d'après le dernier test : vert = objectif atteint,
  orange = entre 10 et l'objectif, rouge = sous 10, gris = jamais testé.
- **Vraie note** du contrôle à saisir après coup (pour vérifier plus tard si les couleurs prédisent bien).
- **Journal** des réponses : on ajoute, on ne modifie jamais.
- **Export / import** d'une sauvegarde (menu ⋮ de l'accueil).

![Captures de l'étape 1](docs/captures_etape1.png)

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
