import 'package:shared_preferences/shared_preferences.dart';

/// Version web (pour tester seulement) : stockage du navigateur.
const _cle = 'donnees_revision';

Future<String?> lireTexte() async => (await SharedPreferences.getInstance()).getString(_cle);

Future<void> ecrireTexte(String texte) async =>
    (await SharedPreferences.getInstance()).setString(_cle, texte);

Future<void> ecrireCopie(String texte) async =>
    (await SharedPreferences.getInstance()).setString('${_cle}_avant_import', texte);
