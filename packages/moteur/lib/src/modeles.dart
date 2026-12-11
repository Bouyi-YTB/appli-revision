import 'dart:math';

final _alea = Random();

/// Identifiant unique, assez sûr pour un seul appareil
/// (et pour réunir deux appareils plus tard).
String nouvelId() {
  final temps = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final hasard = List.generate(6, (_) => _alea.nextInt(36).toRadixString(36)).join();
  return '$temps$hasard';
}

class Matiere {
  final String id;
  String nom;

  /// Objectif dans la matière, sur 20. Sert aux couleurs.
  double objectif;

  Matiere({required this.id, required this.nom, this.objectif = 14});

  Map<String, dynamic> versJson() => {'id': id, 'nom': nom, 'objectif': objectif};

  factory Matiere.depuisJson(Map<String, dynamic> j) => Matiere(
        id: j['id'] as String,
        nom: j['nom'] as String,
        objectif: (j['objectif'] as num).toDouble(),
      );
}

class Chapitre {
  final String id;
  final String matiereId;
  String titre;

  /// Date du contrôle, si on la connaît.
  DateTime? dateControle;

  Chapitre({required this.id, required this.matiereId, required this.titre, this.dateControle});

  Map<String, dynamic> versJson() => {
        'id': id,
        'matiereId': matiereId,
        'titre': titre,
        if (dateControle != null) 'dateControle': dateControle!.toIso8601String(),
      };

  factory Chapitre.depuisJson(Map<String, dynamic> j) => Chapitre(
        id: j['id'] as String,
        matiereId: j['matiereId'] as String,
        titre: j['titre'] as String,
        dateControle: j['dateControle'] == null ? null : DateTime.parse(j['dateControle'] as String),
      );
}

class Question {
  final String id;
  final String chapitreId;
  String enonce;
  String reponse;

  /// Une question retirée reste dans les données pour que le journal
  /// garde son sens, mais elle ne sort plus dans les tests.
  bool retiree;

  Question({
    required this.id,
    required this.chapitreId,
    required this.enonce,
    required this.reponse,
    this.retiree = false,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'chapitreId': chapitreId,
        'enonce': enonce,
        'reponse': reponse,
        if (retiree) 'retiree': true,
      };

  factory Question.depuisJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        chapitreId: j['chapitreId'] as String,
        enonce: j['enonce'] as String,
        reponse: j['reponse'] as String,
        retiree: j['retiree'] as bool? ?? false,
      );
}

/// Ce que l'élève dit de sa réponse, après avoir comparé avec la correction.
enum Resultat {
  juste(1),
  moitie(0.5),
  faux(0);

  final double points;
  const Resultat(this.points);
}

/// Un essai : une réponse à une question, pendant une séance.
/// Le journal des essais ne se modifie jamais : on ajoute seulement.
class Essai {
  final String id;
  final String questionId;
  final String chapitreId;
  final String seanceId;

  /// 1 = premier passage (le seul qui compte pour la note), 2 et plus = reprise.
  final int passage;
  final Resultat resultat;
  final DateTime date;

  const Essai({
    required this.id,
    required this.questionId,
    required this.chapitreId,
    required this.seanceId,
    required this.passage,
    required this.resultat,
    required this.date,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'questionId': questionId,
        'chapitreId': chapitreId,
        'seanceId': seanceId,
        'passage': passage,
        'resultat': resultat.name,
        'date': date.toIso8601String(),
      };

  factory Essai.depuisJson(Map<String, dynamic> j) => Essai(
        id: j['id'] as String,
        questionId: j['questionId'] as String,
        chapitreId: j['chapitreId'] as String,
        seanceId: j['seanceId'] as String,
        passage: j['passage'] as int,
        resultat: Resultat.values.byName(j['resultat'] as String),
        date: DateTime.parse(j['date'] as String),
      );
}

/// La vraie note du contrôle, saisie après coup.
/// Sert plus tard à vérifier si les couleurs prédisent bien.
class NoteReelle {
  final String id;
  final String chapitreId;
  final double note;
  final double sur;
  final DateTime date;

  const NoteReelle({
    required this.id,
    required this.chapitreId,
    required this.note,
    required this.sur,
    required this.date,
  });

  double get sur20 => note / sur * 20;

  Map<String, dynamic> versJson() => {
        'id': id,
        'chapitreId': chapitreId,
        'note': note,
        'sur': sur,
        'date': date.toIso8601String(),
      };

  factory NoteReelle.depuisJson(Map<String, dynamic> j) => NoteReelle(
        id: j['id'] as String,
        chapitreId: j['chapitreId'] as String,
        note: (j['note'] as num).toDouble(),
        sur: (j['sur'] as num).toDouble(),
        date: DateTime.parse(j['date'] as String),
      );
}
