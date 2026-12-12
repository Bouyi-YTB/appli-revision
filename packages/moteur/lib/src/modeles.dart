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

  /// Coefficient de la matière (servira à la priorité, étape 5).
  double coefficient;

  /// Sous cette note, c'est rouge. 10/20 par défaut (décision du 10 déc.),
  /// réglable.
  double limiteRouge;

  Matiere({
    required this.id,
    required this.nom,
    this.objectif = 14,
    this.coefficient = 1,
    this.limiteRouge = 10,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'nom': nom,
        'objectif': objectif,
        'coefficient': coefficient,
        'limiteRouge': limiteRouge,
      };

  factory Matiere.depuisJson(Map<String, dynamic> j) => Matiere(
        id: j['id'] as String,
        nom: j['nom'] as String,
        objectif: (j['objectif'] as num).toDouble(),
        coefficient: (j['coefficient'] as num?)?.toDouble() ?? 1,
        limiteRouge: (j['limiteRouge'] as num?)?.toDouble() ?? 10,
      );
}

class Chapitre {
  final String id;
  final String matiereId;
  String titre;

  Chapitre({required this.id, required this.matiereId, required this.titre});

  Map<String, dynamic> versJson() => {'id': id, 'matiereId': matiereId, 'titre': titre};

  factory Chapitre.depuisJson(Map<String, dynamic> j) => Chapitre(
        id: j['id'] as String,
        matiereId: j['matiereId'] as String,
        titre: j['titre'] as String,
      );
}

/// Genre de chose à apprendre dans une notion (fiche 1.9 de l'inventaire,
/// v1 avec 4 types). Servira à proposer la bonne méthode (étape 6).
enum TypeNotion {
  vocabulaire('Vocabulaire'),
  definition('Définition'),
  formule('Formule'),
  raisonnement('Raisonnement');

  final String libelle;
  const TypeNotion(this.libelle);
}

/// Une notion du chapitre : en général un titre de la fiche de chapitre.
/// Chaque question peut être rattachée à une notion.
class Notion {
  final String id;
  final String chapitreId;
  String titre;
  TypeNotion? type;

  Notion({required this.id, required this.chapitreId, required this.titre, this.type});

  Map<String, dynamic> versJson() => {
        'id': id,
        'chapitreId': chapitreId,
        'titre': titre,
        if (type != null) 'type': type!.name,
      };

  factory Notion.depuisJson(Map<String, dynamic> j) => Notion(
        id: j['id'] as String,
        chapitreId: j['chapitreId'] as String,
        titre: j['titre'] as String,
        type: j['type'] == null ? null : TypeNotion.values.byName(j['type'] as String),
      );
}

class Question {
  final String id;
  final String chapitreId;

  /// Notion de la question (null = pas encore rangée).
  String? notionId;
  String enonce;
  String reponse;

  /// Une question retirée reste dans les données pour que le journal
  /// garde son sens, mais elle ne sort plus dans les tests.
  bool retiree;

  Question({
    required this.id,
    required this.chapitreId,
    this.notionId,
    required this.enonce,
    required this.reponse,
    this.retiree = false,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'chapitreId': chapitreId,
        if (notionId != null) 'notionId': notionId,
        'enonce': enonce,
        'reponse': reponse,
        if (retiree) 'retiree': true,
      };

  factory Question.depuisJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        chapitreId: j['chapitreId'] as String,
        notionId: j['notionId'] as String?,
        enonce: j['enonce'] as String,
        reponse: j['reponse'] as String,
        retiree: j['retiree'] as bool? ?? false,
      );
}

/// Ce que l'élève dit de sa réponse, après avoir comparé avec la correction.
///
/// « À moitié » vaut 0,35 et pas 0,5 (demande de l'élève, 11 déc. 2026) :
/// quand on se corrige soi-même, on a tendance à se juger trop bien
/// (illusion de savoir, Koriat et Bjork 2005, cité dans phase2_coeur), et une
/// réponse à moitié juste rapporte rarement la moitié des points au contrôle.
/// Le journal garde « à moitié », pas les points : changer cette valeur
/// recalcule toutes les notes, sans rien perdre.
enum Resultat {
  juste(1),
  moitie(0.35),
  faux(0);

  final double points;
  const Resultat(this.points);
}

/// Pourquoi une réponse était fausse ou à moitié juste, dit par l'élève.
/// But : voir les erreurs qui reviennent, et s'en servir dans le bilan du soir.
/// Liste de phase2_coeur §2.1 (objet « Erreur »), sans « calcul » tant
/// qu'il n'y a pas d'exercices.
enum CauseErreur {
  oubli('Oubli'),
  confusion('Confusion'),
  consigne('Consigne mal lue'),
  methode('Méthode'),
  questionFausse('Question fausse');

  final String libelle;
  const CauseErreur(this.libelle);
}

/// Un essai : une réponse à une question, pendant une séance.
/// Le journal des essais ne se modifie jamais : on ajoute seulement.
/// Ce qu'un test couvrait. Un test partiel ne doit pas fausser la note
/// du chapitre.
enum Portee {
  /// Tout le chapitre : compte pour le chapitre et ses notions.
  chapitre,

  /// Seulement des notions choisies : compte pour ces notions seulement.
  notions,

  /// Seulement les erreurs du dernier test : ne compte pour aucune note
  /// (que des questions déjà ratées, la note serait trompeuse).
  erreurs,
}

class Essai {
  final String id;
  final String questionId;
  final String chapitreId;
  final String seanceId;

  /// 1 = premier passage (le seul qui compte pour la note), 2 et plus = reprise.
  final int passage;
  final Resultat resultat;
  final DateTime date;

  /// Temps entre l'affichage de la question et la demande de correction.
  final int? dureeMs;

  /// Notion de la question au moment de l'essai : le journal reste juste
  /// même si la question change de notion ensuite.
  final String? notionId;

  /// Nombre de questions prévues au premier passage. Sert à savoir si
  /// le test a été fini : un test arrêté en route ne compte pas pour la note.
  final int? prevues;

  /// Cause de l'erreur (seulement pour « faux » et « à moitié », si dite).
  final CauseErreur? cause;

  final Portee portee;

  const Essai({
    required this.id,
    required this.questionId,
    required this.chapitreId,
    required this.seanceId,
    required this.passage,
    required this.resultat,
    required this.date,
    this.dureeMs,
    this.notionId,
    this.prevues,
    this.cause,
    this.portee = Portee.chapitre,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'questionId': questionId,
        'chapitreId': chapitreId,
        'seanceId': seanceId,
        'passage': passage,
        'resultat': resultat.name,
        'date': date.toIso8601String(),
        if (dureeMs != null) 'dureeMs': dureeMs,
        if (notionId != null) 'notionId': notionId,
        if (prevues != null) 'prevues': prevues,
        if (cause != null) 'cause': cause!.name,
        if (portee != Portee.chapitre) 'portee': portee.name,
      };

  factory Essai.depuisJson(Map<String, dynamic> j) => Essai(
        id: j['id'] as String,
        questionId: j['questionId'] as String,
        chapitreId: j['chapitreId'] as String,
        seanceId: j['seanceId'] as String,
        passage: j['passage'] as int,
        resultat: Resultat.values.byName(j['resultat'] as String),
        date: DateTime.parse(j['date'] as String),
        dureeMs: j['dureeMs'] as int?,
        notionId: j['notionId'] as String?,
        prevues: j['prevues'] as int?,
        cause: j['cause'] == null ? null : CauseErreur.values.byName(j['cause'] as String),
        portee: Portee.values.byName(j['portee'] as String? ?? 'chapitre'),
      );
}

/// Un vrai contrôle : prévu avec sa date et ses chapitres,
/// puis la vraie note saisie après coup.
/// Sert plus tard à vérifier si les couleurs prédisent bien les notes.
class Controle {
  final String id;
  final String matiereId;
  List<String> chapitreIds;
  DateTime date;
  double? note;
  double sur;

  Controle({
    required this.id,
    required this.matiereId,
    required this.chapitreIds,
    required this.date,
    this.note,
    this.sur = 20,
  });

  double? get sur20 => note == null ? null : note! / sur * 20;

  Map<String, dynamic> versJson() => {
        'id': id,
        'matiereId': matiereId,
        'chapitreIds': chapitreIds,
        'date': date.toIso8601String(),
        if (note != null) 'note': note,
        'sur': sur,
      };

  factory Controle.depuisJson(Map<String, dynamic> j) => Controle(
        id: j['id'] as String,
        matiereId: j['matiereId'] as String,
        chapitreIds: [for (final c in j['chapitreIds'] as List) c as String],
        date: DateTime.parse(j['date'] as String),
        note: (j['note'] as num?)?.toDouble(),
        sur: (j['sur'] as num?)?.toDouble() ?? 20,
      );
}

/// Une feuille blanche : avant les questions, l'élève écrit tout ce qu'il sait
/// du chapitre, puis coche dans la liste des notions celles qu'il a écrites.
/// Les notions oubliées passent en tête du test qui suit.
/// Ne compte pas dans la note (seules les questions comptent).
class FeuilleBlanche {
  final String id;
  final String chapitreId;
  final String seanceId;
  final DateTime date;
  final List<String> notionsEcrites;
  final List<String> notionsOubliees;
  final int dureeMs;

  const FeuilleBlanche({
    required this.id,
    required this.chapitreId,
    required this.seanceId,
    required this.date,
    required this.notionsEcrites,
    required this.notionsOubliees,
    required this.dureeMs,
  });

  Map<String, dynamic> versJson() => {
        'id': id,
        'chapitreId': chapitreId,
        'seanceId': seanceId,
        'date': date.toIso8601String(),
        'notionsEcrites': notionsEcrites,
        'notionsOubliees': notionsOubliees,
        'dureeMs': dureeMs,
      };

  factory FeuilleBlanche.depuisJson(Map<String, dynamic> j) => FeuilleBlanche(
        id: j['id'] as String,
        chapitreId: j['chapitreId'] as String,
        seanceId: j['seanceId'] as String,
        date: DateTime.parse(j['date'] as String),
        notionsEcrites: [for (final x in j['notionsEcrites'] as List) x as String],
        notionsOubliees: [for (final x in j['notionsOubliees'] as List) x as String],
        dureeMs: j['dureeMs'] as int,
      );
}
