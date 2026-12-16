import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';

import 'mise_a_jour.dart';

/// Début du nom des versions de l'appli 🐒 sur GitHub.
const prefixeMuscu = 'plan-muscu-';

/// Cherche la dernière version de l'appli 🐒. Renvoie null s'il n'y en a pas.
/// Lance une exception lisible si on ne peut pas vérifier.
Future<VersionDispo?> chercherMuscu() async {
  final r = await http
      .get(Uri.parse('https://api.github.com/repos/$depot/releases?per_page=50'),
          headers: {'Accept': 'application/vnd.github+json'})
      .timeout(const Duration(seconds: 15));
  if (r.statusCode != 200) throw Exception('GitHub a répondu ${r.statusCode}.');
  final liste = (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();
  VersionDispo? meilleure;
  for (final j in liste) {
    final tag = j['tag_name'] as String? ?? '';
    if (!tag.startsWith(prefixeMuscu)) continue;
    final numero = int.tryParse(tag.substring(prefixeMuscu.length)) ?? 0;
    final apk = (j['assets'] as List)
        .cast<Map<String, dynamic>>()
        .where((a) => (a['name'] as String).endsWith('.apk'));
    if (apk.isEmpty) continue;
    if (meilleure == null || numero > meilleure.numero) {
      meilleure = VersionDispo(numero, tag, j['body'] as String? ?? '',
          apk.first['browser_download_url'] as String);
    }
  }
  return meilleure;
}

/// Télécharge l'APK de 🐒 et ouvre l'installation d'Android.
Stream<OtaEvent> installerMuscu(VersionDispo v) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return Stream.error(
        Exception('La mise à jour automatique marche seulement sur Android.'));
  }
  return OtaUpdate().execute(v.urlApk, destinationFilename: 'muscu.apk');
}
