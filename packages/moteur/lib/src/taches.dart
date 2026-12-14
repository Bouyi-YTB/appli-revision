import 'modeles.dart';

/// Deux niveaux de priorité (demande du 9 déc.).
enum Niveau {
  minimum('Minimum du jour'),
  siTemps("Si j'ai le temps");

  final String libelle;
  const Niveau(this.libelle);
}

/// Où la tâche peut se faire. Les lieux s'emboîtent : ce qui se fait
/// n'importe où se fait aussi chez toi, et chez toi devant l'ordi.
///
/// Trois textes, parce que la même valeur répond à trois questions
/// différentes (revu le 12 déc. : « Partout » ne répondait pas à
/// « Où es-tu ? ») :
/// - [libelle] : « Il faut être où ? » (fiche de la tâche) ;
/// - [libelleFiltre] : « Où es-tu en ce moment ? » (écran Aujourd'hui) ;
/// - [besoin] : la raison affichée quand la tâche n'est pas possible.
enum Lieu {
  partout("N'importe où", 'Pas chez moi', ''),
  chezMoi('Chez moi', 'Chez moi', 'chez toi seulement'),
  avecOrdi("Devant l'ordi", "Devant l'ordi", "sur l'ordi seulement");

  final String libelle;
  final String libelleFiltre;
  final String besoin;
  const Lieu(this.libelle, this.libelleFiltre, this.besoin);
}

/// Initiales des jours, lundi d'abord (ronds de « Répéter »).
const initialesJours = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
const nomsJours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];

/// Les crans du curseur de temps, en minutes (demande du 12 déc. : un
/// curseur qui accroche sur 5, 10, 15… puis plus espacé). De 5 en 5
/// jusqu'à 30 min, puis de plus en plus espacé jusqu'à 4 h.
const paliersMinutes = [5, 10, 15, 20, 25, 30, 40, 45, 50, 60, 75, 90, 120, 150, 180, 240];

/// Une tâche (« sortir les poubelles », « DM de maths »).
class Tache {
  final String id;
  String titre;
  Niveau niveau;
  int dureeMin;
  Lieu lieu;

  /// Ce dont la tâche a besoin : un objet (« cahier de maths ») ou une
  /// personne (« Léo »). Demande du 12 déc.
  List<String> ilFaut;

  /// Jour de l'échéance. Pour une tâche répétée : le premier jour.
  DateTime echeance;

  /// Chapitre à réviser : la tâche propose « Lancer le test ».
  String? chapitreId;

  /// Notions choisies dans ce chapitre : le test ne porte que sur elles.
  List<String> notionIds;

  /// Le test ne reprend que les erreurs du dernier test.
  bool seulementErreurs;

  /// Contrôle à préparer : la tâche propose ses chapitres.
  String? controleId;

  /// Lien à ouvrir (vidéo, PDF du cours, site).
  String? lien;

  /// Jours où la tâche revient (1 = lundi … 7 = dimanche). Vide : une
  /// seule fois. Remplace « Jamais / Chaque jour / Chaque semaine »
  /// (demande du 14 déc. : des ronds L M M J V S D).
  List<int> jours;

  /// Les morceaux d'une même tâche partagent ce groupe.
  String? groupe;

  final DateTime creeLe;

  /// Jours où la tâche a été faite. Une tâche non répétée en a au plus un.
  final List<DateTime> faites;

  Tache({
    required this.id,
    required this.titre,
    this.niveau = Niveau.siTemps,
    this.dureeMin = 15,
    this.lieu = Lieu.partout,
    List<String>? ilFaut,
    required DateTime echeance,
    this.chapitreId,
    List<String>? notionIds,
    this.seulementErreurs = false,
    this.controleId,
    this.lien,
    List<int>? jours,
    this.groupe,
    DateTime? creeLe,
    List<DateTime>? faites,
  })  : ilFaut = ilFaut ?? [],
        notionIds = notionIds ?? [],
        echeance = jourDe(echeance),
        creeLe = creeLe ?? DateTime.now(),
        faites = faites ?? [],
        jours = ([...{...?jours}]..sort());

  bool get repetee => jours.isNotEmpty;

  /// « chaque jour », « chaque lundi », « lun., mer., ven. », ou null.
  String? get texteRepetition {
    if (jours.isEmpty) return null;
    if (jours.length == 7) return 'chaque jour';
    if (jours.length == 1) return 'chaque ${nomsJours[jours.first - 1]}';
    if (jours.length == 5 && jours.last == 5) return 'en semaine';
    if (jours.length == 2 && jours.first == 6) return 'le week-end';
    return jours.map((j) => '${nomsJours[j - 1].substring(0, 3)}.').join(', ');
  }

  /// Faite pour ce jour-là (tâche répétée) ou faite tout court.
  bool faiteLe(DateTime jour) {
    if (!repetee) return faites.isNotEmpty;
    final j = jourDe(jour);
    return faites.any((f) => f == j);
  }

  /// Date à laquelle une tâche non répétée a été faite (ou null).
  DateTime? get faiteLeJour => !repetee && faites.isNotEmpty ? faites.first : null;

  void cocher(DateTime jour, bool fait) {
    final j = jourDe(jour);
    if (!repetee) {
      faites.clear();
      if (fait) faites.add(j);
      return;
    }
    faites.removeWhere((f) => f == j);
    if (fait) faites.add(j);
  }

  /// La tâche concerne-t-elle ce jour ?
  /// - non répétée : tant qu'elle n'est pas faite, ou si elle a été faite ce jour-là ;
  /// - répétée : à partir de son premier jour, les jours choisis.
  bool concerne(DateTime jour) {
    final j = jourDe(jour);
    if (!repetee) {
      final f = faiteLeJour;
      return f == null || f == j;
    }
    return !j.isBefore(echeance) && jours.contains(j.weekday);
  }

  /// Faisable là où tu es et dans le temps que tu as ?
  /// [ou] ou [minutes] à null : pas de filtre.
  bool faisable(Lieu? ou, int? minutes) {
    if (ou != null && lieu.index > ou.index) return false;
    if (minutes != null && dureeMin > minutes) return false;
    return true;
  }

  /// Pourquoi elle n'est pas faisable maintenant (texte court), ou null.
  /// Pourquoi la tâche n'est pas possible maintenant, en phrase entière :
  /// « Chez toi seulement », « Trop long (1 h) » (courts : demande du 14 déc.).
  String? raisonPasFaisable(Lieu? ou, int? minutes) {
    final raisons = [
      if (ou != null && lieu.index > ou.index) lieu.besoin,
      if (minutes != null && dureeMin > minutes)
        'trop long (${texteDuree(dureeMin)})',
    ];
    if (raisons.isEmpty) return null;
    final texte = raisons.join(' · ');
    return texte[0].toUpperCase() + texte.substring(1);
  }

  Map<String, dynamic> versJson() => {
        'id': id,
        'titre': titre,
        'niveau': niveau.name,
        'dureeMin': dureeMin,
        'lieu': lieu.name,
        if (ilFaut.isNotEmpty) 'ilFaut': ilFaut,
        'echeance': echeance.toIso8601String(),
        if (chapitreId != null) 'chapitreId': chapitreId,
        if (notionIds.isNotEmpty) 'notionIds': notionIds,
        if (seulementErreurs) 'seulementErreurs': true,
        if (controleId != null) 'controleId': controleId,
        if (lien != null) 'lien': lien,
        if (jours.isNotEmpty) 'jours': jours,
        if (groupe != null) 'groupe': groupe,
        'creeLe': creeLe.toIso8601String(),
        if (faites.isNotEmpty) 'faites': faites.map((f) => f.toIso8601String()).toList(),
      };

  factory Tache.depuisJson(Map<String, dynamic> j) => Tache(
        id: j['id'] as String,
        titre: j['titre'] as String,
        niveau: Niveau.values.byName(j['niveau'] as String),
        dureeMin: j['dureeMin'] as int,
        lieu: Lieu.values.byName(j['lieu'] as String),
        ilFaut: [for (final x in (j['ilFaut'] as List?) ?? const []) x as String],
        echeance: DateTime.parse(j['echeance'] as String),
        chapitreId: j['chapitreId'] as String?,
        notionIds: [for (final x in (j['notionIds'] as List?) ?? const []) x as String],
        seulementErreurs: j['seulementErreurs'] as bool? ?? false,
        controleId: j['controleId'] as String?,
        lien: j['lien'] as String?,
        jours: _joursDepuisJson(j),
        groupe: j['groupe'] as String?,
        creeLe: DateTime.parse(j['creeLe'] as String),
        faites: [for (final f in (j['faites'] as List?) ?? const []) DateTime.parse(f as String)],
      );
}

/// Jours de répétition ; lit aussi l'ancien format (version 5 :
/// « chaqueJour », « chaqueSemaine » le jour de la 1re échéance).
List<int> _joursDepuisJson(Map<String, dynamic> j) {
  if (j['jours'] is List) return [for (final x in j['jours'] as List) x as int];
  switch (j['repetition']) {
    case 'chaqueJour':
      return [1, 2, 3, 4, 5, 6, 7];
    case 'chaqueSemaine':
      return [DateTime.parse(j['echeance'] as String).weekday];
    default:
      return [];
  }
}

/// « 5 min », « 1 h », « 1 h 15 ».
String texteDuree(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60, m = minutes % 60;
  return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
}

/// Le cran le plus proche d'une durée (pour placer le curseur).
int indexPalier(int minutes) {
  var meilleur = 0;
  for (var i = 1; i < paliersMinutes.length; i++) {
    if ((paliersMinutes[i] - minutes).abs() < (paliersMinutes[meilleur] - minutes).abs()) meilleur = i;
  }
  return meilleur;
}

DateTime jourDe(DateTime d) => DateTime(d.year, d.month, d.day);

/// Ce que montre l'écran « Aujourd'hui ».
class Journee {
  /// Minimum du jour, faisable maintenant, pas encore fait.
  final List<Tache> minimum;

  /// Si j'ai le temps, faisable maintenant, pas encore fait.
  final List<Tache> siTemps;

  /// Pas fait, mais pas faisable là où tu es ou dans le temps que tu as.
  final List<Tache> pasFaisable;

  /// Fait aujourd'hui (pour pouvoir décocher).
  final List<Tache> faites;

  const Journee(this.minimum, this.siTemps, this.pasFaisable, this.faites);

  /// Tout le minimum du jour est fait, même celui pas faisable maintenant.
  bool get minimumFini =>
      minimum.isEmpty && !pasFaisable.any((t) => t.niveau == Niveau.minimum);
}

/// Range les tâches d'un jour. Dans chaque bloc, l'échéance la plus proche
/// d'abord, puis la plus ancienne créée.
Journee journee(Iterable<Tache> taches, DateTime jour, {Lieu? ou, int? minutes}) {
  final minimum = <Tache>[], siTemps = <Tache>[], pasFaisable = <Tache>[], faites = <Tache>[];
  for (final t in taches) {
    if (!t.concerne(jour)) continue;
    if (t.faiteLe(jour)) {
      faites.add(t);
    } else if (!t.faisable(ou, minutes)) {
      pasFaisable.add(t);
    } else if (t.niveau == Niveau.minimum) {
      minimum.add(t);
    } else {
      siTemps.add(t);
    }
  }
  int ordre(Tache a, Tache b) {
    final ea = a.repetee ? jourDe(jour) : a.echeance;
    final eb = b.repetee ? jourDe(jour) : b.echeance;
    final c = ea.compareTo(eb);
    return c != 0 ? c : a.creeLe.compareTo(b.creeLe);
  }

  for (final l in [minimum, siTemps, pasFaisable, faites]) {
    l.sort(ordre);
  }
  return Journee(minimum, siTemps, pasFaisable, faites);
}

/// Réglages de l'appli, gardés avec les données.
class Reglages {
  /// Écran Nouvelle tâche : 'A' = options repliées, 'B' = visibles en plus
  /// discret. À comparer en vrai (demande du 12 déc.).
  String optionsTache;

  /// Dernier filtre choisi sur « Aujourd'hui » (null = pas de filtre).
  Lieu? filtreLieu;
  int? filtreMinutes;

  Reglages({this.optionsTache = 'B', this.filtreLieu, this.filtreMinutes});

  Map<String, dynamic> versJson() => {
        'optionsTache': optionsTache,
        if (filtreLieu != null) 'filtreLieu': filtreLieu!.name,
        if (filtreMinutes != null) 'filtreMinutes': filtreMinutes,
      };

  factory Reglages.depuisJson(Map<String, dynamic>? j) => j == null
      ? Reglages()
      : Reglages(
          optionsTache: j['optionsTache'] as String? ?? 'B',
          filtreLieu: j['filtreLieu'] == null ? null : Lieu.values.byName(j['filtreLieu'] as String),
          filtreMinutes: j['filtreMinutes'] as int?,
        );
}

/// Crée une tâche avec un nouvel identifiant.
Tache nouvelleTache(String titre, {required DateTime echeance}) =>
    Tache(id: nouvelId(), titre: titre.trim(), echeance: echeance);
