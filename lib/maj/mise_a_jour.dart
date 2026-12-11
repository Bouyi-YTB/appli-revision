import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Où GitHub publie chaque version de l'appli.
const depot = 'Bouyi-YTB/appli-revision';

class VersionDispo {
  final int numero;
  final String nom;
  final String notes;
  final String urlApk;
  const VersionDispo(this.numero, this.nom, this.notes, this.urlApk);
}

/// Numéro de la version installée (le « build number »).
Future<int> versionInstallee() async =>
    int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;

/// Cherche la dernière version publiée. Renvoie null si l'appli est à jour.
/// Lance une exception lisible si on ne peut pas vérifier.
Future<VersionDispo?> chercherMiseAJour() async {
  final r = await http
      .get(Uri.parse('https://api.github.com/repos/$depot/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json'})
      .timeout(const Duration(seconds: 15));
  if (r.statusCode == 404) {
    throw Exception('Les versions ne sont pas encore visibles '
        '(dépôt privé ou aucune version publiée).');
  }
  if (r.statusCode != 200) throw Exception('GitHub a répondu ${r.statusCode}.');
  final j = jsonDecode(r.body) as Map<String, dynamic>;
  final tag = j['tag_name'] as String? ?? '';
  final numero = int.tryParse(tag.split('.').last) ?? 0;
  final apk = (j['assets'] as List).cast<Map<String, dynamic>>().where(
      (a) => (a['name'] as String).endsWith('.apk'));
  if (apk.isEmpty) return null;
  if (numero <= await versionInstallee()) return null;
  return VersionDispo(numero, tag, j['body'] as String? ?? '', apk.first['browser_download_url'] as String);
}

/// Télécharge l'APK et ouvre l'installation d'Android.
Stream<OtaEvent> installer(VersionDispo v) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return Stream.error(Exception('La mise à jour automatique marche seulement sur Android.'));
  }
  return OtaUpdate().execute(v.urlApk, destinationFilename: 'revision.apk');
}
