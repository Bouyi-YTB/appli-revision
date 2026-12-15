# Mon plan muscu

Appli Android (Flutter) : programme de musculation à la maison sans matériel, repas, sommeil et suivi.
Cette branche (`mon-plan-muscu`) ne contient que cette appli.

## Installer sur un téléphone Android

1. Ouvre la page des versions du dépôt, puis la dernière version nommée « Mon plan muscu ».
2. Télécharge le fichier `app-release.apk`.
3. Ouvre-le. Si Android le demande, autorise ton navigateur à installer des applis.
4. Si Play Protect affiche un avertissement, choisis « Installer quand même ».

## Comment ça se construit

À chaque changement sur la branche `mon-plan-muscu`, GitHub Actions construit l'APK et le publie dans les versions.
Le code de l'appli est dans `lib/main.dart`.
