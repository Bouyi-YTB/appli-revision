import 'modeles.dart';
import 'taches.dart';

/// Importance d'un objectif (doc du 12 déc. : 1 Bonus … 4 Principal).
/// [poids] : part dans la note des objectifs. [partiel] : part gagnée
/// quand l'objectif est « partiellement » réussi (proposé par Claude le
/// 12 déc. : plus l'objectif compte, moins un « à moitié » rapporte).
enum Importance {
  bonus('Bonus', 0, 0),
  secondaire('Secondaire', 1, 0.50),
  important('Important', 2, 0.35),
  principal('Principal', 3, 0.25);

  final String libelle;
  final int poids;
  final double partiel;
  const Importance(this.libelle, this.poids, this.partiel);
}

/// Réponse du soir pour un objectif.
enum Reussite {
  reussi('Réussi'),
  partiel('Partiellement'),
  rate('Non réussi');

  final String libelle;
  const Reussite(this.libelle);
}

/// Un objectif (« ne pas scroller »). Il ne se coche pas dans la journée :
/// on y répond dans le bilan du soir. Actif jusqu'à ce qu'on l'arrête.
class Objectif {
  final String id;
  String titre;

  /// Pourquoi cet objectif, écrit par l'élève (affiché sous le titre).
  String? pourquoi;
  Importance importance;
  bool actif;
  final DateTime creeLe;

  Objectif({
    required this.id,
    required this.titre,
    this.pourquoi,
    this.importance = Importance.important,
    this.actif = true,
    DateTime? creeLe,
  }) : creeLe = creeLe ?? DateTime.now();

  Map<String, dynamic> versJson() => {
        'id': id,
        'titre': titre,
        if (pourquoi != null) 'pourquoi': pourquoi,
        'importance': importance.name,
        'actif': actif,
        'creeLe': creeLe.toIso8601String(),
      };

  factory Objectif.depuisJson(Map<String, dynamic> j) => Objectif(
        id: j['id'] as String,
        titre: j['titre'] as String,
        pourquoi: j['pourquoi'] as String?,
        importance: Importance.values.byName(j['importance'] as String? ?? 'important'),
        actif: j['actif'] as bool? ?? true,
        creeLe: DateTime.parse(j['creeLe'] as String),
      );
}

/// Une cause possible d'un objectif raté (case de « Pourquoi ? »).
/// [objectifIds] null : proposée pour tous les objectifs.
class Cause {
  final String id;
  String texte;
  List<String>? objectifIds;

  Cause({required this.id, required this.texte, this.objectifIds});

  bool pour(String objectifId) => objectifIds == null || objectifIds!.contains(objectifId);

  Map<String, dynamic> versJson() => {
        'id': id,
        'texte': texte,
        if (objectifIds != null) 'objectifIds': objectifIds,
      };

  factory Cause.depuisJson(Map<String, dynamic> j) => Cause(
        id: j['id'] as String,
        texte: j['texte'] as String,
        objectifIds: (j['objectifIds'] as List?)?.cast<String>().toList(),
      );
}

/// Les 4 causes de départ (doc du 12 déc.).
List<Cause> causesParDefaut() => [
      Cause(id: 'difficile', texte: 'Objectif trop difficile'),
      Cause(id: 'oublie', texte: 'Oublié'),
      Cause(id: 'fatigue', texte: 'Fatigue'),
      Cause(id: 'plan', texte: 'Pas de plan pour le tenir'),
    ];

/// Une solution qu'on essaie (« laisser le téléphone dans le salon »).
/// Elle vient de « Que changer demain ? » ou d'un point d'amélioration,
/// et revient dans les bilans suivants : « Est-ce que ça a marché ? ».
class Solution {
  final String id;
  String texte;
  final String? objectifId;
  final DateTime creeLe;

  /// false quand l'élève répond « Non » : elle n'est plus proposée.
  bool active;

  Solution({
    required this.id,
    required this.texte,
    this.objectifId,
    required DateTime creeLe,
    this.active = true,
  }) : creeLe = jourDe(creeLe);

  Map<String, dynamic> versJson() => {
        'id': id,
        'texte': texte,
        if (objectifId != null) 'objectifId': objectifId,
        'creeLe': creeLe.toIso8601String(),
        'active': active,
      };

  factory Solution.depuisJson(Map<String, dynamic> j) => Solution(
        id: j['id'] as String,
        texte: j['texte'] as String,
        objectifId: j['objectifId'] as String?,
        creeLe: DateTime.parse(j['creeLe'] as String),
        active: j['active'] as bool? ?? true,
      );
}

enum Verdict {
  oui('Oui'),
  non('Non'),
  ajuster('À ajuster');

  final String libelle;
  const Verdict(this.libelle);
}

/// Réponse pour un objectif, un soir. Titre et importance sont recopiés :
/// l'historique reste juste si l'objectif change ensuite.
class ReponseObjectif {
  final String objectifId;
  final String titre;
  final Importance importance;
  Reussite reussite;
  List<String> causeIds;
  String? changerDemain;

  ReponseObjectif({
    required this.objectifId,
    required this.titre,
    required this.importance,
    required this.reussite,
    List<String>? causeIds,
    this.changerDemain,
  }) : causeIds = causeIds ?? [];

  Map<String, dynamic> versJson() => {
        'objectifId': objectifId,
        'titre': titre,
        'importance': importance.name,
        'reussite': reussite.name,
        if (causeIds.isNotEmpty) 'causeIds': causeIds,
        if (changerDemain != null) 'changerDemain': changerDemain,
      };

  factory ReponseObjectif.depuisJson(Map<String, dynamic> j) => ReponseObjectif(
        objectifId: j['objectifId'] as String,
        titre: j['titre'] as String,
        importance: Importance.values.byName(j['importance'] as String),
        reussite: Reussite.values.byName(j['reussite'] as String),
        causeIds: (j['causeIds'] as List?)?.cast<String>().toList(),
        changerDemain: j['changerDemain'] as String?,
      );
}

/// Un point d'amélioration : l'erreur, les petites erreurs qui y ont
/// mené, et une solution (qui devient une [Solution] à essayer).
class PointAmelioration {
  String erreur;
  String petitesErreurs;
  String solution;

  PointAmelioration({required this.erreur, this.petitesErreurs = '', this.solution = ''});

  Map<String, dynamic> versJson() =>
      {'erreur': erreur, 'petitesErreurs': petitesErreurs, 'solution': solution};

  factory PointAmelioration.depuisJson(Map<String, dynamic> j) => PointAmelioration(
        erreur: j['erreur'] as String,
        petitesErreurs: j['petitesErreurs'] as String? ?? '',
        solution: j['solution'] as String? ?? '',
      );
}

/// Le bilan d'un soir. Enregistré au fur et à mesure : on peut le
/// commencer à 17 h et le reprendre à 21 h.
class BilanJour {
  final DateTime jour;
  final List<ReponseObjectif> reponses;

  /// Tes propres cases (« pause sans écran ») cochées ce soir.
  final List<String> casesCochees;
  final List<PointAmelioration> points;

  /// Avis sur les solutions en cours : id de la solution → verdict.
  final Map<String, Verdict> verdicts;
  String pointFort;
  String comment;
  String conseil;

  /// Tâches du minimum reportées ou supprimées ce jour-là sans être
  /// faites : elles comptent comme pas faites (doc du 12 déc.).
  int minimumRetire;

  /// Vrai après « Terminer ». La note et les chiffres sont alors figés.
  bool termine;
  double? note;
  int? minimumFait;
  int? minimumTotal;
  int? siTempsFait;

  BilanJour({
    required DateTime jour,
    List<ReponseObjectif>? reponses,
    List<String>? casesCochees,
    List<PointAmelioration>? points,
    Map<String, Verdict>? verdicts,
    this.pointFort = '',
    this.comment = '',
    this.conseil = '',
    this.minimumRetire = 0,
    this.termine = false,
    this.note,
    this.minimumFait,
    this.minimumTotal,
    this.siTempsFait,
  })  : jour = jourDe(jour),
        reponses = reponses ?? [],
        casesCochees = casesCochees ?? [],
        points = points ?? [],
        verdicts = verdicts ?? {};

  ReponseObjectif? reponse(String objectifId) {
    for (final r in reponses) {
      if (r.objectifId == objectifId) return r;
    }
    return null;
  }

  /// Le bilan a-t-il été commencé (au moins une réponse) ?
  bool get commence =>
      termine ||
      reponses.isNotEmpty ||
      casesCochees.isNotEmpty ||
      points.isNotEmpty ||
      verdicts.isNotEmpty ||
      pointFort.isNotEmpty ||
      comment.isNotEmpty ||
      conseil.isNotEmpty;

  Map<String, dynamic> versJson() => {
        'jour': jour.toIso8601String(),
        if (reponses.isNotEmpty) 'reponses': reponses.map((r) => r.versJson()).toList(),
        if (casesCochees.isNotEmpty) 'casesCochees': casesCochees,
        if (points.isNotEmpty) 'points': points.map((p) => p.versJson()).toList(),
        if (verdicts.isNotEmpty) 'verdicts': verdicts.map((k, v) => MapEntry(k, v.name)),
        if (pointFort.isNotEmpty) 'pointFort': pointFort,
        if (comment.isNotEmpty) 'comment': comment,
        if (conseil.isNotEmpty) 'conseil': conseil,
        if (minimumRetire > 0) 'minimumRetire': minimumRetire,
        if (termine) 'termine': true,
        if (note != null) 'note': note,
        if (minimumFait != null) 'minimumFait': minimumFait,
        if (minimumTotal != null) 'minimumTotal': minimumTotal,
        if (siTempsFait != null) 'siTempsFait': siTempsFait,
      };

  factory BilanJour.depuisJson(Map<String, dynamic> j) => BilanJour(
        jour: DateTime.parse(j['jour'] as String),
        reponses: [
          for (final r in (j['reponses'] as List?) ?? const [])
            ReponseObjectif.depuisJson(r as Map<String, dynamic>)
        ],
        casesCochees: (j['casesCochees'] as List?)?.cast<String>().toList(),
        points: [
          for (final p in (j['points'] as List?) ?? const [])
            PointAmelioration.depuisJson(p as Map<String, dynamic>)
        ],
        verdicts: {
          for (final e in ((j['verdicts'] as Map?) ?? const {}).entries)
            e.key as String: Verdict.values.byName(e.value as String)
        },
        pointFort: j['pointFort'] as String? ?? '',
        comment: j['comment'] as String? ?? '',
        conseil: j['conseil'] as String? ?? '',
        minimumRetire: j['minimumRetire'] as int? ?? 0,
        termine: j['termine'] as bool? ?? false,
        note: (j['note'] as num?)?.toDouble(),
        minimumFait: j['minimumFait'] as int?,
        minimumTotal: j['minimumTotal'] as int?,
        siTempsFait: j['siTempsFait'] as int?,
      );
}

/// Le minimum du jour : combien fait, sur combien. Les tâches reportées
/// ou supprimées ce jour-là comptent dans le total, pas dans les faites.
({int fait, int total, int siTempsFait}) compteDuJour(
    Iterable<Tache> taches, DateTime jour, {int minimumRetire = 0}) {
  final j = journee(taches, jour);
  final d = jourDe(jour);
  // Une tâche pour plus tard n'est pas encore dans le minimum du jour.
  final restant = [...j.minimum, ...j.pasFaisable]
      .where((t) => t.niveau == Niveau.minimum && (t.repetee || !t.echeance.isAfter(d)))
      .length;
  final fait = j.faites.where((t) => t.niveau == Niveau.minimum).length;
  final siTemps = j.faites.where((t) => t.niveau == Niveau.siTemps).length;
  return (fait: fait, total: fait + restant + minimumRetire, siTempsFait: siTemps);
}

/// Bonus au plus (sur 20) : « 10 % max » (élève, 12 déc.).
const bonusMax = 2.0;

/// Note du jour sur 20, ou null s'il n'y a rien à noter.
///
/// - Objectifs (Secondaire, Important, Principal) : moyenne pondérée
///   (poids 1, 2, 3) ; « Partiellement » rapporte 50 %, 35 % ou 25 %.
/// - Minimum du jour : tâches faites / tâches prévues.
/// - Les deux : 60 % objectifs, 40 % minimum. Un seul : lui seul.
/// - Bonus : objectif Bonus réussi +0,5 (partiellement +0,25),
///   tâche « Si j'ai le temps » faite +0,5 ; 2 points au plus, et la
///   note ne dépasse jamais 20.
double? noteDuJour({
  required List<ReponseObjectif> reponses,
  required int minimumFait,
  required int minimumTotal,
  int siTempsFait = 0,
}) {
  var poids = 0, points = 0.0, bonus = 0.0;
  for (final r in reponses) {
    if (r.importance == Importance.bonus) {
      bonus += switch (r.reussite) { Reussite.reussi => 0.5, Reussite.partiel => 0.25, Reussite.rate => 0.0 };
      continue;
    }
    poids += r.importance.poids;
    points += r.importance.poids *
        switch (r.reussite) { Reussite.reussi => 1.0, Reussite.partiel => r.importance.partiel, Reussite.rate => 0.0 };
  }
  final objectifs = poids == 0 ? null : 20 * points / poids;
  final minimum = minimumTotal == 0 ? null : 20 * minimumFait / minimumTotal;
  final double base;
  if (objectifs != null && minimum != null) {
    base = 0.6 * objectifs + 0.4 * minimum;
  } else if (objectifs != null) {
    base = objectifs;
  } else if (minimum != null) {
    base = minimum;
  } else {
    return null;
  }
  bonus += 0.5 * siTempsFait;
  if (bonus > bonusMax) bonus = bonusMax;
  final n = base + bonus;
  return n > 20 ? 20 : n;
}

/// Écrit une note : « 12,5 sur 20 » ou « 3,1 sur 5 ».
String texteNoteDuJour(double note, {String echelle = '20'}) {
  final v = echelle == '5' ? note / 4 : note;
  final arrondi = (v * 10).round() / 10;
  final s = arrondi == arrondi.roundToDouble()
      ? arrondi.toStringAsFixed(0)
      : arrondi.toStringAsFixed(1).replaceAll('.', ',');
  return '$s sur $echelle';
}

/// Les phrases du bilan, construites sur un modèle fixe (pas d'IA pour
/// l'instant, choix du 12 déc.).
/// [compte] : le minimum de ce soir, pour un bilan pas encore terminé.
List<String> phrasesDuBilan(BilanJour b,
    {required List<Cause> causes,
    required List<Solution> solutions,
    ({int fait, int total, int siTempsFait})? compte}) {
  final minFait = compte?.fait ?? b.minimumFait;
  final minTotal = compte?.total ?? b.minimumTotal;
  final siTemps = compte?.siTempsFait ?? b.siTempsFait;
  final texteCause = {for (final c in causes) c.id: c.texte};
  final phrases = <String>[];
  final ordre = [...b.reponses]..sort((x, y) => y.importance.index.compareTo(x.importance.index));
  for (final r in ordre) {
    var p = 'Objectif ${r.importance.libelle.toLowerCase()}, ${r.titre} : ${r.reussite.libelle.toLowerCase()}.';
    final cs = r.reussite == Reussite.reussi
        ? const <String>[]
        : [for (final id in r.causeIds) if (texteCause[id] != null) texteCause[id]!];
    if (cs.isNotEmpty) p += ' Cause : ${cs.join(', ').toLowerCase()}.';
    phrases.add(p);
  }
  if (minTotal != null && minTotal > 0) {
    phrases.add('Minimum du jour : $minFait sur $minTotal.');
  }
  if (siTemps != null && siTemps > 0) {
    phrases.add('En plus : $siTemps tâche${siTemps > 1 ? 's' : ''} « Si j\'ai le temps ».');
  }
  for (final e in b.verdicts.entries) {
    final s = solutions.where((s) => s.id == e.key);
    if (s.isEmpty) continue;
    final quoi = switch (e.value) { Verdict.oui => 'a marché', Verdict.non => "n'a pas marché", Verdict.ajuster => 'à ajuster' };
    phrases.add('« ${s.first.texte} » : $quoi.');
  }
  final demain = [
    for (final r in b.reponses)
      if (r.changerDemain != null && r.changerDemain!.isNotEmpty) r.changerDemain!,
    for (final p in b.points)
      if (p.solution.isNotEmpty) p.solution,
  ];
  if (demain.isNotEmpty) phrases.add('Demain : ${demain.join(' ; ')}.');
  if (b.pointFort.isNotEmpty) phrases.add('Point fort : ${b.pointFort}.');
  return phrases;
}

/// Lundi de la semaine de [jour].
DateTime lundiDe(DateTime jour) {
  final j = jourDe(jour);
  return j.subtract(Duration(days: j.weekday - 1));
}

/// Bilan de la semaine (le dimanche soir).
class Semaine {
  final DateTime lundi;

  /// Les bilans terminés de la semaine, du lundi au dimanche.
  final List<BilanJour> bilans;

  Semaine(this.lundi, this.bilans);

  /// Moyenne des notes du soir. Les soirs sans bilan ne comptent pas.
  double? get note {
    final ns = [for (final b in bilans) if (b.note != null) b.note!];
    if (ns.isEmpty) return null;
    return ns.reduce((a, b) => a + b) / ns.length;
  }

  /// « 5 bilans sur 7 ».
  int get nbBilans => bilans.length;

  /// Pour chaque objectif (par id) : sa réussite jour par jour (1 = lundi).
  Map<String, Map<int, Reussite>> get parObjectif {
    final m = <String, Map<int, Reussite>>{};
    for (final b in bilans) {
      for (final r in b.reponses) {
        (m[r.objectifId] ??= {})[b.jour.weekday] = r.reussite;
      }
    }
    return m;
  }

  /// Causes cochées, de la plus fréquente à la moins fréquente.
  List<MapEntry<String, int>> get causesFrequentes {
    final c = <String, int>{};
    for (final b in bilans) {
      for (final r in b.reponses) {
        if (r.reussite == Reussite.reussi) continue;
        for (final id in r.causeIds) {
          c[id] = (c[id] ?? 0) + 1;
        }
      }
    }
    return c.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Solutions jugées « Oui, ça a marché » au moins un soir.
  Set<String> get solutionsQuiMarchent => {
        for (final b in bilans)
          for (final e in b.verdicts.entries)
            if (e.value == Verdict.oui) e.key
      };
}

/// Historique d'un objectif : réussi n jours sur m bilans.
({int reussi, int partiel, int rate}) historiqueObjectif(Iterable<BilanJour> bilans, String objectifId) {
  var r = 0, p = 0, x = 0;
  for (final b in bilans) {
    final rep = b.reponse(objectifId);
    if (rep == null || !b.termine) continue;
    switch (rep.reussite) {
      case Reussite.reussi:
        r++;
      case Reussite.partiel:
        p++;
      case Reussite.rate:
        x++;
    }
  }
  return (reussi: r, partiel: p, rate: x);
}

/// Faits proposés comme points d'amélioration : chaque tâche du minimum
/// pas faite, et les erreurs des tests du jour par cause (« Oubli × 3 »).
List<String> faitsDuJour(Iterable<Tache> taches, Iterable<Essai> essais, DateTime jour) {
  final j = journee(taches, jour);
  final faits = <String>[
    for (final t in [...j.minimum, ...j.pasFaisable])
      if (t.niveau == Niveau.minimum && (t.repetee || !t.echeance.isAfter(jourDe(jour))))
        'Pas fait : ${t.titre}',
  ];
  final causes = <CauseErreur, int>{};
  final d = jourDe(jour);
  for (final e in essais) {
    if (jourDe(e.date) != d || e.cause == null) continue;
    causes[e.cause!] = (causes[e.cause!] ?? 0) + 1;
  }
  final tri = causes.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final e in tri) {
    faits.add('Erreurs aux tests : ${e.key.libelle} × ${e.value}');
  }
  return faits;
}
