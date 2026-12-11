import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:moteur/moteur.dart';
import 'package:share_plus/share_plus.dart';

import '../maj/mise_a_jour.dart';

import 'fichier.dart' if (dart.library.js_interop) 'navigateur.dart' as support;

/// Garde les données en mémoire, les enregistre sur l'appareil
/// après chaque changement, et gère l'export et l'import.
class Stockage extends ChangeNotifier {
  Donnees donnees = Donnees();
  String? erreurChargement;

  /// Nouvelle version de l'appli trouvée au démarrage (null sinon).
  VersionDispo? majDispo;

  /// Vérifie sans bruit s'il existe une nouvelle version.
  Future<void> verifierMiseAJour() async {
    try {
      majDispo = await chercherMiseAJour();
      notifyListeners();
    } catch (_) {
      // Pas de réseau, ou versions pas encore publiques : on ne dit rien.
    }
  }

  /// Dernière erreur d'écriture (null si tout va bien).
  String? erreurEcriture;

  /// Les écritures passent l'une après l'autre, jamais en même temps.
  Future<void> _file = Future.value();

  Future<void> _ecrire() {
    final texte = donnees.versTexte();
    _file = _file.then((_) async {
      try {
        await support.ecrireTexte(texte);
        if (erreurEcriture != null) {
          erreurEcriture = null;
          notifyListeners();
        }
      } catch (e) {
        erreurEcriture = '$e';
        notifyListeners();
      }
    });
    return _file;
  }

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
    await _ecrire();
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
    if (erreurChargement == null) await _ecrire();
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

  /// Remplace les données. L'ancien fichier est d'abord copié à côté
  /// (donnees_revision_avant_import.json) pour pouvoir revenir en arrière.
  Future<void> remplacerPar(Donnees nouvelles) async {
    final ancien = await support.lireTexte();
    if (ancien != null) await support.ecrireCopie(ancien);
    donnees = nouvelles;
    erreurChargement = null;
    notifyListeners();
    await _ecrire();
  }
}
