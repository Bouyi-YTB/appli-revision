import 'modeles.dart';

/// Deux niveaux de priorité (demande du 9 déc.).
enum Niveau {
  minimum('Minimum du jour'),
  siTemps("Si j'ai le temps");

  final String libelle;
  const Niveau(this.libelle);
}

/// Un lieu à toi (« Maison », « Lycée », « CDI »…). Choix de l'élève du
/// 15 déc. (option A) : remplace les 3 lieux imposés qui s'emboîtaient
/// (« N'importe où », « Chez moi », « Devant l'ordi »), jugés brouillons.
class Lieu {
  final String id;
  String nom;

  Lieu({required this.id, required this.nom});

  Map<String, dynamic> versJson() => {'id': id, 'nom': nom};

  factory Lieu.depuisJson(Map<String, dynamic> j) => Lieu(id: j['id'] as String, nom: j['nom'] as String);
}

/// Les lieux déjà là au premier lancement.
List<Lieu> lieuxParDefaut() => [Lieu(id: 'maison', nom: 'Maison'), Lieu(id: 'lycee', nom: 'Lycée')];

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
  /// Lieux où la tâche se fait. Vide : n'importe où.
  List<String> lieux;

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

  /// Place choisie en glissant dans son bloc (choix 1a, 16 déc.).
  /// Null : jamais classée, elle passe après les tâches classées.
  int? rang;

  final DateTime creeLe;

  /// Jours où la tâche a été faite. Une tâche non répétée en a au plus un.
  final List<DateTime> faites;

  Tache({
    required this.id,
    required this.titre,
    this.niveau = Niveau.siTemps,
    this.dureeMin = 15,
    List<String>? lieux,
    List<String>? ilFaut,
    required DateTime echeance,
    this.chapitreId,
    List<String>? notionIds,
    this.seulementErreurs = false,
    this.controleId,
    this.lien,
    List<int>? jours,
    this.groupe,
    this.rang,
    DateTime? creeLe,
    List<DateTime>? faites,
  })  : ilFaut = ilFaut ?? [],
        notionIds = notionIds ?? [],
        echeance = jourDe(echeance),
        creeLe = creeLe ?? DateTime.now(),
        faites = faites ?? [],
        lieux = lieux ?? [],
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
  bool faisable(String? ou, int? minutes) {
    if (!_faisableA(ou)) return false;
    if (minutes != null && dureeMin > minutes) return false;
    return true;
  }

  bool _faisableA(String? ou) => ou == null || lieux.isEmpty || lieux.contains(ou);

  /// Pourquoi la tâche n'est pas possible maintenant, en court :
  /// « Seulement : Maison », « Trop long (1 h) » (demande du 14 déc.).
  /// [noms] donne le nom de chaque lieu.
  String? raisonPasFaisable(String? ou, int? minutes, {Map<String, String> noms = const {}}) {
    final raisons = [
      if (!_faisableA(ou)) 'seulement : ${lieux.map((id) => noms[id] ?? '?').join(', ')}',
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
        if (lieux.isNotEmpty) 'lieux': lieux,
        if (ilFaut.isNotEmpty) 'ilFaut': ilFaut,
        'echeance': echeance.toIso8601String(),
        if (chapitreId != null) 'chapitreId': chapitreId,
        if (notionIds.isNotEmpty) 'notionIds': notionIds,
        if (seulementErreurs) 'seulementErreurs': true,
        if (controleId != null) 'controleId': controleId,
        if (lien != null) 'lien': lien,
        if (jours.isNotEmpty) 'jours': jours,
        if (groupe != null) 'groupe': groupe,
        if (rang != null) 'rang': rang,
        'creeLe': creeLe.toIso8601String(),
        if (faites.isNotEmpty) 'faites': faites.map((f) => f.toIso8601String()).toList(),
      };

  factory Tache.depuisJson(Map<String, dynamic> j) => Tache(
        id: j['id'] as String,
        titre: j['titre'] as String,
        niveau: Niveau.values.byName(j['niveau'] as String),
        dureeMin: j['dureeMin'] as int,
        lieux: _lieuxDepuisJson(j),
        ilFaut: _ilFautDepuisJson(j),
        echeance: DateTime.parse(j['echeance'] as String),
        chapitreId: j['chapitreId'] as String?,
        notionIds: [for (final x in (j['notionIds'] as List?) ?? const []) x as String],
        seulementErreurs: j['seulementErreurs'] as bool? ?? false,
        controleId: j['controleId'] as String?,
        lien: j['lien'] as String?,
        jours: _joursDepuisJson(j),
        groupe: j['groupe'] as String?,
        rang: j['rang'] as int?,
        creeLe: DateTime.parse(j['creeLe'] as String),
        faites: [for (final f in (j['faites'] as List?) ?? const []) DateTime.parse(f as String)],
      );
}

/// Lieux d'une tâche ; convertit l'ancien format (version 6 et avant) :
/// « Chez moi » et « Devant l'ordi » deviennent « Maison ».
List<String> _lieuxDepuisJson(Map<String, dynamic> j) {
  if (j['lieux'] is List) return [for (final x in j['lieux'] as List) x as String];
  return j['lieu'] == 'chezMoi' || j['lieu'] == 'avecOrdi' ? ['maison'] : [];
}

/// « Il te faut » ; l'ancien « Devant l'ordi » y ajoute « ordinateur ».
List<String> _ilFautDepuisJson(Map<String, dynamic> j) {
  final x = [for (final x in (j['ilFaut'] as List?) ?? const []) x as String];
  if (j['lieu'] == 'avecOrdi' && !x.any((e) => e.toLowerCase().startsWith('ordi'))) x.add('ordinateur');
  return x;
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

/// Classement à la main : déplace la tâche de [ancien] à [nouveau] dans
/// [bloc] ([nouveau] compté après le retrait, comme onReorderItem), puis
/// numérote tout le bloc.
void classerTaches(List<Tache> bloc, int ancien, int nouveau) {
  final l = [...bloc];
  l.insert(nouveau, l.removeAt(ancien));
  for (final (i, t) in l.indexed) {
    t.rang = i;
  }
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
Journee journee(Iterable<Tache> taches, DateTime jour, {String? ou, int? minutes}) {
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
    final ra = a.rang, rb = b.rang;
    if (ra != null || rb != null) {
      if (ra == null) return 1;
      if (rb == null) return -1;
      if (ra != rb) return ra.compareTo(rb);
    }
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

  /// « Où es-tu ? » : l'id du lieu et le jour où il a été choisi. Il ne
  /// vaut que ce jour-là : le choix s'efface chaque nuit (option A, 15 déc.),
  /// pour ne pas cacher de tâches avec un filtre oublié de la veille.
  String? filtreLieu;
  DateTime? filtreLieuLe;

  /// Dernier « Combien de temps as-tu ? » (null = pas de limite).
  int? filtreMinutes;

  /// Note du jour affichée « sur 20 » ou « sur 5 » (l'élève veut tester
  /// les deux, 12 déc.). La note est toujours calculée sur 20.
  String echelle;

  /// Heure du bandeau « C'est l'heure de ton bilan », en minutes après
  /// minuit. 20 h 30 par défaut (élève, 12 déc.).
  int heureBilan;

  Reglages({
    this.optionsTache = 'B',
    this.filtreLieu,
    this.filtreLieuLe,
    this.filtreMinutes,
    this.echelle = '20',
    this.heureBilan = 20 * 60 + 30,
  });

  /// Le lieu choisi aujourd'hui, ou null.
  String? lieuDuJour(DateTime jour) =>
      filtreLieuLe != null && jourDe(filtreLieuLe!) == jourDe(jour) ? filtreLieu : null;

  void choisirLieu(String? id, DateTime jour) {
    filtreLieu = id;
    filtreLieuLe = id == null ? null : jourDe(jour);
  }

  Map<String, dynamic> versJson() => {
        'optionsTache': optionsTache,
        if (filtreLieu != null) 'filtreLieu': filtreLieu,
        if (filtreLieuLe != null) 'filtreLieuLe': filtreLieuLe!.toIso8601String(),
        if (filtreMinutes != null) 'filtreMinutes': filtreMinutes,
        'echelle': echelle,
        'heureBilan': heureBilan,
      };

  factory Reglages.depuisJson(Map<String, dynamic>? j) => j == null
      ? Reglages()
      : Reglages(
          optionsTache: j['optionsTache'] as String? ?? 'B',
          // Sans date (ancien format, lieux imposés) : filtre oublié.
          filtreLieu: j['filtreLieuLe'] == null ? null : j['filtreLieu'] as String?,
          filtreLieuLe: j['filtreLieuLe'] == null ? null : DateTime.parse(j['filtreLieuLe'] as String),
          filtreMinutes: j['filtreMinutes'] as int?,
          echelle: j['echelle'] as String? ?? '20',
          heureBilan: j['heureBilan'] as int? ?? 20 * 60 + 30,
        );
}

/// Crée une tâche avec un nouvel identifiant.
Tache nouvelleTache(String titre, {required DateTime echeance}) =>
    Tache(id: nouvelId(), titre: titre.trim(), echeance: echeance);
