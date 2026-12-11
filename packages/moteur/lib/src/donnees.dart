import 'dart:convert';

import 'modeles.dart';

/// Toutes les données de l'élève. Elles tiennent dans un seul fichier JSON,
/// qu'on peut exporter et réimporter (sauvegarde).
class Donnees {
  static const versionFormat = 1;

  final List<Matiere> matieres;
  final List<Chapitre> chapitres;
  final List<Question> questions;
  final List<Essai> _essais;
  final List<NoteReelle> notesReelles;

  Donnees({
    List<Matiere>? matieres,
    List<Chapitre>? chapitres,
    List<Question>? questions,
    List<Essai>? essais,
    List<NoteReelle>? notesReelles,
  })  : matieres = matieres ?? [],
        chapitres = chapitres ?? [],
        questions = questions ?? [],
        _essais = essais ?? [],
        notesReelles = notesReelles ?? [];

  /// Le journal, en lecture seule.
  List<Essai> get essais => List.unmodifiable(_essais);

  // ---------- Matières ----------

  Matiere ajouterMatiere(String nom, {double objectif = 14}) {
    final m = Matiere(id: nouvelId(), nom: nom.trim(), objectif: objectif);
    matieres.add(m);
    return m;
  }

  /// Supprime une matière avec ses chapitres, questions, essais et notes.
  void supprimerMatiere(String id) {
    for (final c in chapitresDe(id).toList()) {
      supprimerChapitre(c.id);
    }
    matieres.removeWhere((m) => m.id == id);
  }

  Matiere? matiere(String id) => _trouver(matieres, (m) => m.id == id);

  // ---------- Chapitres ----------

  Chapitre ajouterChapitre(String matiereId, String titre) {
    final c = Chapitre(id: nouvelId(), matiereId: matiereId, titre: titre.trim());
    chapitres.add(c);
    return c;
  }

  Iterable<Chapitre> chapitresDe(String matiereId) =>
      chapitres.where((c) => c.matiereId == matiereId);

  Chapitre? chapitre(String id) => _trouver(chapitres, (c) => c.id == id);

  /// Supprimer un chapitre efface aussi son historique : c'est le seul cas
  /// où des essais disparaissent, et l'appli demande confirmation avant.
  void supprimerChapitre(String id) {
    chapitres.removeWhere((c) => c.id == id);
    questions.removeWhere((q) => q.chapitreId == id);
    _essais.removeWhere((e) => e.chapitreId == id);
    notesReelles.removeWhere((n) => n.chapitreId == id);
  }

  // ---------- Questions ----------

  Question ajouterQuestion(String chapitreId, String enonce, String reponse) {
    final q = Question(
      id: nouvelId(),
      chapitreId: chapitreId,
      enonce: enonce.trim(),
      reponse: reponse.trim(),
    );
    questions.add(q);
    return q;
  }

  /// Questions actives d'un chapitre (sans les retirées).
  List<Question> questionsDe(String chapitreId) =>
      questions.where((q) => q.chapitreId == chapitreId && !q.retiree).toList();

  /// Si la question a déjà servi dans un test, on la retire au lieu de
  /// l'effacer, pour garder un journal juste.
  void supprimerQuestion(String id) {
    final dejaTestee = _essais.any((e) => e.questionId == id);
    if (dejaTestee) {
      final q = _trouver(questions, (q) => q.id == id);
      q?.retiree = true;
    } else {
      questions.removeWhere((q) => q.id == id);
    }
  }

  // ---------- Journal et notes ----------

  void ajouterEssais(Iterable<Essai> nouveaux) => _essais.addAll(nouveaux);

  NoteReelle ajouterNoteReelle(String chapitreId, double note, {double sur = 20, DateTime? date}) {
    if (sur <= 0 || note < 0 || note > sur) {
      throw ArgumentError('Note impossible : $note / $sur');
    }
    final n = NoteReelle(
      id: nouvelId(),
      chapitreId: chapitreId,
      note: note,
      sur: sur,
      date: date ?? DateTime.now(),
    );
    notesReelles.add(n);
    return n;
  }

  List<NoteReelle> notesReellesDe(String chapitreId) =>
      notesReelles.where((n) => n.chapitreId == chapitreId).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  // ---------- Fichier ----------

  Map<String, dynamic> versJson() => {
        'format': 'appli-revision',
        'version': versionFormat,
        'exporteLe': DateTime.now().toIso8601String(),
        'matieres': matieres.map((m) => m.versJson()).toList(),
        'chapitres': chapitres.map((c) => c.versJson()).toList(),
        'questions': questions.map((q) => q.versJson()).toList(),
        'essais': _essais.map((e) => e.versJson()).toList(),
        'notesReelles': notesReelles.map((n) => n.versJson()).toList(),
      };

  String versTexte() => const JsonEncoder.withIndent(' ').convert(versJson());

  factory Donnees.depuisJson(Map<String, dynamic> j) {
    if (j['format'] != 'appli-revision') {
      throw const FormatException("Ce fichier n'est pas une sauvegarde de l'appli.");
    }
    final version = j['version'] as int? ?? 0;
    if (version > versionFormat) {
      throw const FormatException('Sauvegarde faite par une version plus récente de l\'appli.');
    }
    List<T> liste<T>(String cle, T Function(Map<String, dynamic>) f) =>
        ((j[cle] as List?) ?? []).map((e) => f(e as Map<String, dynamic>)).toList();
    return Donnees(
      matieres: liste('matieres', Matiere.depuisJson),
      chapitres: liste('chapitres', Chapitre.depuisJson),
      questions: liste('questions', Question.depuisJson),
      essais: liste('essais', Essai.depuisJson),
      notesReelles: liste('notesReelles', NoteReelle.depuisJson),
    );
  }

  factory Donnees.depuisTexte(String texte) {
    final Object? j;
    try {
      j = jsonDecode(texte);
    } on FormatException {
      throw const FormatException('Fichier illisible (pas du JSON).');
    }
    if (j is! Map<String, dynamic>) {
      throw const FormatException("Ce fichier n'est pas une sauvegarde de l'appli.");
    }
    return Donnees.depuisJson(j);
  }
}

T? _trouver<T>(Iterable<T> liste, bool Function(T) test) {
  for (final x in liste) {
    if (test(x)) return x;
  }
  return null;
}

/// Lit des questions collées d'un coup.
/// Une question par ligne, la réponse après « | ».
/// Exemple : `Date du schisme ? | 1054`
/// Les lignes vides sont ignorées ; une ligne sans « | » est signalée.
({List<(String, String)> questions, List<int> lignesSansReponse}) lireQuestionsCollees(String texte) {
  final questions = <(String, String)>[];
  final erreurs = <int>[];
  final lignes = texte.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lignes.length; i++) {
    final ligne = lignes[i].trim();
    if (ligne.isEmpty) continue;
    final pos = ligne.indexOf('|');
    if (pos <= 0 || pos == ligne.length - 1) {
      erreurs.add(i + 1);
      continue;
    }
    final q = ligne.substring(0, pos).trim();
    final r = ligne.substring(pos + 1).trim();
    if (q.isEmpty || r.isEmpty) {
      erreurs.add(i + 1);
    } else {
      questions.add((q, r));
    }
  }
  return (questions: questions, lignesSansReponse: erreurs);
}
