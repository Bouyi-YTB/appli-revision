import 'donnees.dart';
import 'modeles.dart';
import 'seance.dart';

/// Résumé d'une séance passée, reconstruit depuis le journal.
class ResumeSeance {
  final String seanceId;
  final DateTime date;
  final int nombreQuestions;

  /// Note du premier passage, sur 20.
  final double note;

  /// Nombre de reprises faites après le premier passage.
  final int reprises;

  const ResumeSeance({
    required this.seanceId,
    required this.date,
    required this.nombreQuestions,
    required this.note,
    required this.reprises,
  });
}

/// Couleur d'un chapitre, d'après la note du dernier test.
/// Décision de l'élève (10 déc. 2026) : vert si l'objectif est atteint,
/// orange entre 10/20 et l'objectif, rouge sous 10/20, gris si jamais testé.
/// La baisse quand un test est dû viendra à l'étape 3 (calendrier).
enum Couleur { gris, rouge, orange, vert }

Couleur couleurPour(double? note, double objectif) {
  if (note == null) return Couleur.gris;
  if (note >= objectif) return Couleur.vert;
  if (note >= 10) return Couleur.orange;
  return Couleur.rouge;
}

extension Bilan on Donnees {
  /// Séances d'un chapitre, de la plus ancienne à la plus récente.
  List<ResumeSeance> seancesDe(String chapitreId) {
    final parSeance = <String, List<Essai>>{};
    for (final e in essais.where((e) => e.chapitreId == chapitreId)) {
      parSeance.putIfAbsent(e.seanceId, () => []).add(e);
    }
    final resumes = <ResumeSeance>[];
    parSeance.forEach((id, liste) {
      final premiers = liste.where((e) => e.passage == 1).toList();
      if (premiers.isEmpty) return;
      premiers.sort((a, b) => a.date.compareTo(b.date));
      final maxPassage = liste.map((e) => e.passage).reduce((a, b) => a > b ? a : b);
      resumes.add(ResumeSeance(
        seanceId: id,
        date: premiers.first.date,
        nombreQuestions: premiers.length,
        note: noteSur20(premiers),
        reprises: maxPassage - 1,
      ));
    });
    resumes.sort((a, b) => a.date.compareTo(b.date));
    return resumes;
  }

  /// Note du premier passage du dernier test, ou null si jamais testé.
  double? derniereNote(String chapitreId) {
    final s = seancesDe(chapitreId);
    return s.isEmpty ? null : s.last.note;
  }

  Couleur couleurChapitre(String chapitreId) {
    final c = chapitre(chapitreId);
    if (c == null) return Couleur.gris;
    final m = matiere(c.matiereId);
    return couleurPour(derniereNote(chapitreId), m?.objectif ?? 10);
  }
}
