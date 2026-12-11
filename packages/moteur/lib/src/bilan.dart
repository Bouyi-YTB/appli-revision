import 'donnees.dart';
import 'modeles.dart';
import 'seance.dart';

/// Résumé d'une séance passée, reconstruit depuis le journal.
class ResumeSeance {
  final String seanceId;
  final DateTime date;
  final int nombreQuestions;

  /// Note du premier passage, sur 20, calculée par notion.
  final double note;

  /// Nombre de reprises faites après le premier passage.
  final int reprises;

  /// Notions sous la limite du rouge à ce test.
  final List<String> notionsRatees;

  /// Faux si le premier passage a été arrêté en route :
  /// le test est gardé dans l'historique mais ne compte pas pour la note.
  final bool complet;

  const ResumeSeance({
    required this.seanceId,
    required this.date,
    required this.nombreQuestions,
    required this.note,
    required this.reprises,
    required this.notionsRatees,
    this.complet = true,
  });
}

/// Couleur d'un chapitre ou d'une notion, d'après le dernier test.
/// Décision de l'élève (10 déc. 2026) : vert si l'objectif est atteint,
/// orange entre la limite du rouge (10/20 par défaut) et l'objectif,
/// rouge en dessous, gris si jamais testé.
/// La baisse quand un test est dû viendra à l'étape 3 (calendrier).
enum Couleur { gris, rouge, orange, vert }

Couleur couleurPour(double? note, double objectif, {double limiteRouge = 10}) {
  if (note == null) return Couleur.gris;
  if (note >= objectif) return Couleur.vert;
  if (note >= limiteRouge) return Couleur.orange;
  return Couleur.rouge;
}

extension Bilan on Donnees {
  Matiere? _matiereDuChapitre(String chapitreId) {
    final c = chapitre(chapitreId);
    return c == null ? null : matiere(c.matiereId);
  }

  Couleur _couleur(String chapitreId, double? note) {
    final m = _matiereDuChapitre(chapitreId);
    return couleurPour(note, m?.objectif ?? 10, limiteRouge: m?.limiteRouge ?? 10);
  }

  /// Séances d'un chapitre, de la plus ancienne à la plus récente.
  List<ResumeSeance> seancesDe(String chapitreId) {
    final limite = _matiereDuChapitre(chapitreId)?.limiteRouge ?? 10;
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
      final parNotion = notesParNotion(premiers);
      final prevues = premiers.first.prevues;
      resumes.add(ResumeSeance(
        seanceId: id,
        date: premiers.first.date,
        nombreQuestions: premiers.length,
        note: noteParNotion(premiers),
        reprises: maxPassage - 1,
        notionsRatees: [
          for (final e in parNotion.entries)
            if (e.key != null && e.value < limite) e.key!,
        ],
        complet: prevues == null || premiers.length >= prevues,
      ));
    });
    resumes.sort((a, b) => a.date.compareTo(b.date));
    return resumes;
  }

  /// Note du premier passage du dernier test fini, ou null si jamais testé.
  double? derniereNote(String chapitreId) {
    final s = seancesDe(chapitreId).where((s) => s.complet);
    return s.isEmpty ? null : s.last.note;
  }

  Couleur couleurChapitre(String chapitreId) => _couleur(chapitreId, derniereNote(chapitreId));

  /// Note de la notion au premier passage du dernier test qui l'a interrogée.
  double? derniereNoteNotion(String notionId) {
    final n = notion(notionId);
    if (n == null) return null;
    final finies = {
      for (final s in seancesDe(n.chapitreId))
        if (s.complet) s.seanceId,
    };
    final premiers = essais
        .where((e) => e.passage == 1 && e.notionId == notionId && finies.contains(e.seanceId))
        .toList();
    if (premiers.isEmpty) return null;
    premiers.sort((a, b) => a.date.compareTo(b.date));
    final derniereSeance = premiers.last.seanceId;
    return noteSur20(premiers.where((e) => e.seanceId == derniereSeance));
  }

  /// Erreurs du chapitre par cause, sur tous les tests.
  Map<CauseErreur, int> causesDuChapitre(String chapitreId) =>
      compterCauses(essais.where((e) => e.chapitreId == chapitreId));

  Couleur couleurNotion(String notionId) {
    final n = notion(notionId);
    if (n == null) return Couleur.gris;
    return _couleur(n.chapitreId, derniereNoteNotion(notionId));
  }
}
