import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:moteur/moteur.dart';
import 'package:share_plus/share_plus.dart';

import 'fichier.dart' if (dart.library.js_interop) 'navigateur.dart' as support;

/// Garde les données en mémoire, les enregistre sur l'appareil
/// après chaque changement, et gère l'export et l'import.
class Stockage extends ChangeNotifier {
  Donnees donnees = Donnees();
  String? erreurChargement;

  Future<void> charger() async {
    try {
      final texte = await support.lireTexte();
      if (texte != null) donnees = Donnees.depuisTexte(texte);
    } catch (e) {
      // On ne remplace pas un fichier qu'on n'arrive pas à lire.
      erreurChargement = '$e';
    }
    notifyListeners();
  }

  /// À appeler après chaque modification.
  Future<void> changer(void Function(Donnees d) modif) async {
    modif(donnees);
    notifyListeners();
    if (erreurChargement != null) return;
    await support.ecrireTexte(donnees.versTexte());
  }

  /// Envoie la sauvegarde (Drive, mail, Fichiers…) via le menu Partager.
  Future<void> exporter() async {
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final avant = donnees.dernierExport;
    donnees.dernierExport = DateTime.now();
    final octets = Uint8List.fromList(utf8.encode(donnees.versTexte()));
    final r = await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(octets, mimeType: 'application/json')],
      fileNameOverrides: ['sauvegarde_revision_$date.json'],
      subject: 'Sauvegarde appli de révision',
    ));
    if (r.status == ShareResultStatus.dismissed) {
      donnees.dernierExport = avant;
    }
    notifyListeners();
    if (erreurChargement == null) await support.ecrireTexte(donnees.versTexte());
  }

  /// Vrai s'il faut rappeler d'exporter : des données, et pas d'export
  /// depuis plus de 7 jours.
  bool get sauvegardeConseillee {
    if (donnees.estVide) return false;
    final d = donnees.dernierExport;
    return d == null || DateTime.now().difference(d).inDays >= 7;
  }

  /// Choisit un fichier de sauvegarde et le lit, sans encore remplacer les données.
  /// Renvoie null si l'élève a annulé.
  Future<Donnees?> lireSauvegarde() async {
    final f = await FilePicker.pickFile(dialogTitle: 'Choisir une sauvegarde');
    if (f == null) return null;
    final octets = await f.readAsBytes();
    return Donnees.depuisTexte(utf8.decode(octets));
  }

  Future<void> remplacerPar(Donnees nouvelles) async {
    donnees = nouvelles;
    erreurChargement = null;
    notifyListeners();
    await support.ecrireTexte(donnees.versTexte());
  }
}
