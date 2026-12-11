import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Sur téléphone et ordinateur : un fichier JSON dans le dossier de l'appli.
Future<File> _fichier() async {
  final dossier = await getApplicationDocumentsDirectory();
  return File('${dossier.path}/donnees_revision.json');
}

Future<String?> lireTexte() async {
  final f = await _fichier();
  return await f.exists() ? f.readAsString() : null;
}

/// Écrit d'abord dans un fichier à côté, puis le renomme :
/// si le téléphone s'éteint pendant l'écriture, l'ancien fichier reste intact.
Future<void> ecrireTexte(String texte) async {
  final f = await _fichier();
  final tmp = File('${f.path}.tmp');
  await tmp.writeAsString(texte, flush: true);
  await tmp.rename(f.path);
}

/// Copie de sécurité avant un import.
Future<void> ecrireCopie(String texte) async {
  final f = await _fichier();
  await File(f.path.replaceFirst('.json', '_avant_import.json')).writeAsString(texte, flush: true);
}
