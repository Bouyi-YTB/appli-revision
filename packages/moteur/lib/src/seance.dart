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

  /// Nombre de questions du premier passage.
  final int prevues;

  final Portee portee;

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
    Set<String> notionsPrioritaires = const {},
    this.portee = Portee.chapitre,
  })  : id = id ?? nouvelId(),
        debut = debut ?? DateTime.now(),
        _alea = alea ?? Random(),
        prevues = questions.length,
        _aPoser = [] {
    if (questions.isEmpty) {
      throw ArgumentError('Il faut au moins une question pour un test.');
    }
    // Les questions des notions oubliées à la feuille blanche passent d'abord,
    // chaque groupe dans le désordre.
    final dabord = [for (final q in questions) if (notionsPrioritaires.contains(q.notionId)) q]
      ..shuffle(_alea);
    final ensuite = [for (final q in questions) if (!notionsPrioritaires.contains(q.notionId)) q]
      ..shuffle(_alea);
    _aPoser = [...dabord, ...ensuite];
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
  /// [duree] : temps passé avant de demander la correction.
  /// [cause] : pourquoi c'était faux ou à moitié (ignorée si juste).
  void repondre(Resultat r, {DateTime? date, Duration? duree, CauseErreur? cause}) {
    final q = questionActuelle;
    essais.add(Essai(
      id: nouvelId(),
      questionId: q.id,
      chapitreId: chapitreId,
      seanceId: id,
      passage: _passage,
      resultat: r,
      date: date ?? DateTime.now(),
      dureeMs: duree?.inMilliseconds,
      notionId: q.notionId,
      prevues: _passage == 1 ? prevues : null,
      cause: r == Resultat.juste ? null : cause,
      portee: portee,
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
    if (!passageFini) throw StateError("Finis d'abord le passage en cours.");
    final suivantes = aReprendre;
    if (suivantes.isEmpty) throw StateError('Rien à reprendre : tout est juste.');
    _aPoser = suivantes..shuffle(_alea);
    _index = 0;
    _passage++;
  }

  /// Note du premier passage, sur 20 (null tant qu'il n'est pas fini).
  /// Calculée par notion : chaque notion pèse autant, quel que soit
  /// son nombre de questions.
  double? get notePremierPassage {
    if (_passage == 1 && !passageFini) return null;
    return noteParNotion(essais.where((e) => e.passage == 1));
  }

  /// Nombre d'erreurs par cause dans cette séance (tous passages).
  Map<CauseErreur, int> get causes => compterCauses(essais);

  /// Note par notion au premier passage (clé null = questions sans notion).
  Map<String?, double> get notesDesNotions => notesParNotion(essais.where((e) => e.passage == 1));
}

/// Note sur 20 d'une liste d'essais : juste = 1, à moitié = 0,35, faux = 0.
double noteSur20(Iterable<Essai> essais) {
  final l = essais.toList();
  if (l.isEmpty) return 0;
  final points = l.fold<double>(0, (s, e) => s + e.resultat.points);
  return points / l.length * 20;
}

/// Note sur 20 de chaque notion (clé null = questions sans notion, regroupées).
/// La notion vient de l'essai lui-même (figée au moment de la réponse).
Map<String?, double> notesParNotion(Iterable<Essai> essais) {
  final groupes = <String?, List<Essai>>{};
  for (final e in essais) {
    groupes.putIfAbsent(e.notionId, () => []).add(e);
  }
  return {for (final g in groupes.entries) g.key: noteSur20(g.value)};
}

/// Note sur 20 calculée par notion (compromis A de phase2_coeur :
/// « note calculée par notion réussie plutôt que par question ») :
/// moyenne des notes des notions. Les questions sans notion forment
/// ensemble un seul groupe. Sans aucune notion, c'est la note par question.
double noteParNotion(Iterable<Essai> essais) {
  final notes = notesParNotion(essais);
  if (notes.isEmpty) return 0;
  return notes.values.fold<double>(0, (s, n) => s + n) / notes.length;
}

/// Nombre d'erreurs par cause, de la plus fréquente à la moins fréquente.
Map<CauseErreur, int> compterCauses(Iterable<Essai> essais) {
  final n = <CauseErreur, int>{};
  for (final e in essais) {
    if (e.cause != null) n[e.cause!] = (n[e.cause!] ?? 0) + 1;
  }
  final tri = n.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return {for (final e in tri) e.key: e.value};
}
