import 'dart:math';

import 'modeles.dart';

/// Une séance de test « cours caché » sur un chapitre.
///
/// 1. Premier passage : toutes les questions, dans le désordre.
///    L'élève écrit sa réponse sur sa feuille, montre la correction,
///    puis dit : juste, à moitié, faux.
/// 2. Reprise : on repose seulement ce qui n'était pas juste,
///    jusqu'à ce que tout soit juste (ou que l'élève arrête).
///
/// Seul le premier passage compte pour la note.
class SeanceDeTest {
  final String id;
  final String chapitreId;
  final DateTime debut;
  final List<Essai> essais = [];

  List<Question> _aPoser;
  int _index = 0;
  int _passage = 1;
  final Random _alea;

  SeanceDeTest({
    required this.chapitreId,
    required List<Question> questions,
    Random? alea,
    DateTime? debut,
    String? id,
  })  : id = id ?? nouvelId(),
        debut = debut ?? DateTime.now(),
        _alea = alea ?? Random(),
        _aPoser = [] {
    if (questions.isEmpty) {
      throw ArgumentError('Il faut au moins une question pour un test.');
    }
    _aPoser = [...questions]..shuffle(_alea);
  }

  /// 1 = premier passage, 2 et plus = reprises.
  int get passage => _passage;
  bool get enReprise => _passage > 1;

  /// Rang de la question actuelle dans ce passage (à partir de 1).
  int get rang => _index + 1;
  int get nombreDansCePassage => _aPoser.length;

  /// Vrai quand le passage en cours est fini.
  bool get passageFini => _index >= _aPoser.length;

  Question get questionActuelle {
    if (passageFini) throw StateError('Le passage est fini.');
    return _aPoser[_index];
  }

  /// L'élève dit ce qu'il a eu à la question actuelle.
  void repondre(Resultat r, {DateTime? date}) {
    final q = questionActuelle;
    essais.add(Essai(
      id: nouvelId(),
      questionId: q.id,
      chapitreId: chapitreId,
      seanceId: id,
      passage: _passage,
      resultat: r,
      date: date ?? DateTime.now(),
    ));
    _index++;
  }

  /// Questions du passage en cours qui n'étaient pas justes.
  List<Question> get aReprendre {
    final ratees = essais
        .where((e) => e.passage == _passage && e.resultat != Resultat.juste)
        .map((e) => e.questionId)
        .toSet();
    return _aPoser.where((q) => ratees.contains(q.id)).toList();
  }

  /// Vrai quand tout est juste au dernier passage fini.
  bool get toutEstJuste => passageFini && aReprendre.isEmpty;

  /// Lance une reprise des questions ratées du passage qui vient de finir.
  void lancerReprise() {
    if (!passageFini) throw StateError('Finis d\'abord le passage en cours.');
    final suivantes = aReprendre;
    if (suivantes.isEmpty) throw StateError('Rien à reprendre : tout est juste.');
    _aPoser = suivantes..shuffle(_alea);
    _index = 0;
    _passage++;
  }

  /// Note du premier passage, sur 20 (null tant qu'il n'est pas fini).
  double? get notePremierPassage {
    final premiers = essais.where((e) => e.passage == 1).toList();
    if (_passage == 1 && !passageFini) return null;
    return noteSur20(premiers);
  }
}

/// Note sur 20 d'une liste d'essais : juste = 1, à moitié = 0,5, faux = 0.
double noteSur20(List<Essai> essais) {
  if (essais.isEmpty) return 0;
  final points = essais.fold<double>(0, (s, e) => s + e.resultat.points);
  return points / essais.length * 20;
}
