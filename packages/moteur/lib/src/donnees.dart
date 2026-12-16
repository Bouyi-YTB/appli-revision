import 'dart:convert';

import 'bilan_soir.dart';
import 'modeles.dart';
import 'taches.dart';

/// Toutes les données de l'élève. Elles tiennent dans un seul fichier JSON,
/// qu'on peut exporter et réimporter (sauvegarde).
class Donnees {
  /// 2 : notions, contrôles, coefficient et limite du rouge.
  /// 3 : feuilles blanches, cause des erreurs.
  /// 4 : tâches et réglages.
  /// 5 : portée des tests (notions choisies, erreurs), liens des tâches.
  /// 6 : jours de répétition (ronds L M M J V S D).
  /// 7 : lieux à toi.
  /// 8 : objectifs, bilans du soir, causes, solutions, tes cases.
  static const versionFormat = 8;

  final List<Matiere> matieres;
  final List<Chapitre> chapitres;
  final List<Notion> notions;
  final List<Question> questions;
  final List<Essai> _essais;
  final List<Controle> controles;
  final List<FeuilleBlanche> _feuilles;
  final List<Tache> taches;
  Reglages reglages;

  /// Tes lieux (« Maison », « Lycée »…), dans l'ordre où ils s'affichent.
  final List<Lieu> lieux;

  /// Tes objectifs, dans l'ordre de leur classement (le premier compte
  /// le plus à égalité d'importance, et passe en premier dans le bilan).
  final List<Objectif> objectifs;

  /// Les cases de « Pourquoi ? » (4 de départ + les tiennes).
  final List<Cause> causes;
  final List<Solution> solutions;

  /// Un bilan par soir (commencé ou terminé).
  final List<BilanJour> bilans;

  /// Tes cases de « Ce qui est fait » (« pause sans écran »).
  final List<String> casesPerso;

  /// Date du dernier export, pour rappeler de faire une sauvegarde.
  DateTime? dernierExport;

  Donnees({
    List<Matiere>? matieres,
    List<Chapitre>? chapitres,
    List<Notion>? notions,
    List<Question>? questions,
    List<Essai>? essais,
    List<Controle>? controles,
    List<FeuilleBlanche>? feuilles,
    List<Tache>? taches,
    Reglages? reglages,
    List<Lieu>? lieux,
    List<Objectif>? objectifs,
    List<Cause>? causes,
    List<Solution>? solutions,
    List<BilanJour>? bilans,
    List<String>? casesPerso,
    this.dernierExport,
  })  : matieres = matieres ?? [],
        chapitres = chapitres ?? [],
        notions = notions ?? [],
        questions = questions ?? [],
        _essais = essais ?? [],
        controles = controles ?? [],
        _feuilles = feuilles ?? [],
        taches = taches ?? [],
        reglages = reglages ?? Reglages(),
        lieux = lieux ?? lieuxParDefaut(),
        objectifs = objectifs ?? [],
        causes = causes ?? causesParDefaut(),
        solutions = solutions ?? [],
        bilans = bilans ?? [],
        casesPerso = casesPerso ?? [];

  /// Le journal, en lecture seule.
  List<Essai> get essais => List.unmodifiable(_essais);

  bool get estVide => matieres.isEmpty && taches.isEmpty;

  // ---------- Matières ----------

  Matiere ajouterMatiere(String nom, {double objectif = 14, double coefficient = 1}) {
    final m = Matiere(id: nouvelId(), nom: nom.trim(), objectif: objectif, coefficient: coefficient);
    matieres.add(m);
    return m;
  }

  /// Supprime une matière avec ses chapitres, notions, questions, essais et contrôles.
  void supprimerMatiere(String id) {
    for (final c in chapitresDe(id).toList()) {
      supprimerChapitre(c.id);
    }
    for (final c in controles.where((c) => c.matiereId == id).toList()) {
      supprimerControle(c.id);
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
    notions.removeWhere((n) => n.chapitreId == id);
    questions.removeWhere((q) => q.chapitreId == id);
    _essais.removeWhere((e) => e.chapitreId == id);
    _feuilles.removeWhere((f) => f.chapitreId == id);
    for (final c in controles) {
      c.chapitreIds.remove(id);
    }
    for (final t in taches.where((t) => t.chapitreId == id)) {
      t
        ..chapitreId = null
        ..notionIds.clear()
        ..seulementErreurs = false;
    }
  }

  // ---------- Notions ----------

  Notion ajouterNotion(String chapitreId, String titre, {TypeNotion? type}) {
    final n = Notion(id: nouvelId(), chapitreId: chapitreId, titre: titre.trim(), type: type);
    notions.add(n);
    return n;
  }

  List<Notion> notionsDe(String chapitreId) =>
      notions.where((n) => n.chapitreId == chapitreId).toList();

  Notion? notion(String id) => _trouver(notions, (n) => n.id == id);

  /// Notion du chapitre qui porte ce titre (sans tenir compte des majuscules).
  Notion? notionParTitre(String chapitreId, String titre) {
    final t = titre.trim().toLowerCase();
    return _trouver(notions, (n) => n.chapitreId == chapitreId && n.titre.toLowerCase() == t);
  }

  /// Supprime la notion ; ses questions restent, sans notion.
  void supprimerNotion(String id) {
    for (final q in questions.where((q) => q.notionId == id)) {
      q.notionId = null;
    }
    for (final t in taches) {
      t.notionIds.remove(id);
    }
    notions.removeWhere((n) => n.id == id);
  }

  // ---------- Questions ----------

  Question ajouterQuestion(String chapitreId, String enonce, String reponse, {String? notionId}) {
    final q = Question(
      id: nouvelId(),
      chapitreId: chapitreId,
      notionId: notionId,
      enonce: enonce.trim(),
      reponse: reponse.trim(),
    );
    questions.add(q);
    return q;
  }

  Question? question(String id) => _trouver(questions, (q) => q.id == id);

  /// Questions actives d'un chapitre (sans les retirées).
  List<Question> questionsDe(String chapitreId) =>
      questions.where((q) => q.chapitreId == chapitreId && !q.retiree).toList();

  /// Questions actives d'une notion.
  List<Question> questionsDeNotion(String notionId) =>
      questions.where((q) => q.notionId == notionId && !q.retiree).toList();

  /// Si la question a déjà servi dans un test, on la retire au lieu de
  /// l'effacer, pour garder un journal juste.
  void supprimerQuestion(String id) {
    final dejaTestee = _essais.any((e) => e.questionId == id);
    if (dejaTestee) {
      question(id)?.retiree = true;
    } else {
      questions.removeWhere((q) => q.id == id);
    }
  }

  /// Ajoute ce qui a été lu par [lireFiche] dans un chapitre.
  /// Un titre qui existe déjà comme notion la réutilise.
  /// Une question dont l'énoncé existe déjà dans le chapitre n'est pas
  /// ajoutée une 2e fois (fiche recollée).
  ({int notionsCreees, int questionsAjoutees, int doublons}) importerFiche(
      String chapitreId, FicheLue fiche) {
    var nNotions = 0;
    var nQuestions = 0;
    var nDoublons = 0;
    String cle(String e) => e.trim().toLowerCase();
    final existantes = {for (final q in questionsDe(chapitreId)) cle(q.enonce)};
    final parTitre = <String, String>{};
    for (final titre in fiche.notions) {
      var n = notionParTitre(chapitreId, titre);
      if (n == null) {
        n = ajouterNotion(chapitreId, titre);
        nNotions++;
      }
      parTitre[titre] = n.id;
    }
    for (final q in fiche.questions) {
      if (!existantes.add(cle(q.enonce))) {
        nDoublons++;
        continue;
      }
      ajouterQuestion(chapitreId, q.enonce, q.reponse,
          notionId: q.notion == null ? null : parTitre[q.notion]);
      nQuestions++;
    }
    return (notionsCreees: nNotions, questionsAjoutees: nQuestions, doublons: nDoublons);
  }

  // ---------- Journal ----------

  void ajouterEssais(Iterable<Essai> nouveaux) => _essais.addAll(nouveaux);

  // ---------- Feuilles blanches (ajout seul, comme le journal) ----------

  List<FeuilleBlanche> get feuilles => List.unmodifiable(_feuilles);

  void ajouterFeuille(FeuilleBlanche f) => _feuilles.add(f);

  List<FeuilleBlanche> feuillesDe(String chapitreId) =>
      _feuilles.where((f) => f.chapitreId == chapitreId).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  // ---------- Contrôles ----------

  Controle ajouterControle(String matiereId, DateTime date, List<String> chapitreIds) {
    final c = Controle(id: nouvelId(), matiereId: matiereId, chapitreIds: [...chapitreIds], date: date);
    controles.add(c);
    return c;
  }

  void noterControle(String controleId, double note, {double sur = 20}) {
    if (sur <= 0 || note < 0 || note > sur) {
      throw ArgumentError('Note impossible : $note / $sur');
    }
    final c = _trouver(controles, (c) => c.id == controleId);
    if (c == null) throw ArgumentError('Contrôle inconnu');
    c.note = note;
    c.sur = sur;
  }

  void supprimerControle(String id) {
    controles.removeWhere((c) => c.id == id);
    for (final t in taches.where((t) => t.controleId == id)) {
      t.controleId = null;
    }
  }

  Controle? controle(String id) => _trouver(controles, (c) => c.id == id);

  /// Contrôles d'une matière, du plus proche au plus lointain.
  List<Controle> controlesDe(String matiereId) =>
      controles.where((c) => c.matiereId == matiereId).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  List<Controle> controlesDuChapitre(String chapitreId) =>
      controles.where((c) => c.chapitreIds.contains(chapitreId)).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  /// Prochain contrôle d'une matière à partir d'aujourd'hui (ou null).
  Controle? prochainControle(String matiereId, {DateTime? maintenant}) {
    final jour = _jour(maintenant ?? DateTime.now());
    for (final c in controlesDe(matiereId)) {
      if (!_jour(c.date).isBefore(jour)) return c;
    }
    return null;
  }

  // ---------- Tâches ----------

  void ajouterTache(Tache t) => taches.add(t);

  // ---------- Objectifs et bilan du soir ----------

  List<Objectif> get objectifsActifs => [for (final o in objectifs) if (o.actif) o];

  Objectif? objectif(String id) => _trouver(objectifs, (o) => o.id == id);

  Objectif ajouterObjectif(String titre, {String? pourquoi, Importance importance = Importance.important}) {
    final o = Objectif(id: nouvelId(), titre: titre.trim(), pourquoi: pourquoi, importance: importance);
    objectifs.add(o);
    return o;
  }

  /// Classement : déplace un objectif actif de [ancien] à [nouveau]
  /// (indices dans [objectifsActifs], comme ReorderableListView).
  /// Les objectifs arrêtés passent à la fin.
  void deplacerObjectif(int ancien, int nouveau) {
    final actifs = objectifsActifs;
    final arretes = [for (final o in objectifs) if (!o.actif) o];
    if (nouveau > ancien) nouveau--;
    actifs.insert(nouveau, actifs.removeAt(ancien));
    objectifs
      ..clear()
      ..addAll(actifs)
      ..addAll(arretes);
  }

  /// Supprime l'objectif. Les bilans passés le gardent (titre recopié).
  void supprimerObjectif(String id) {
    objectifs.removeWhere((o) => o.id == id);
    for (final c in causes) {
      c.objectifIds?.remove(id);
    }
  }

  /// Causes proposées pour cet objectif.
  List<Cause> causesPour(String objectifId) => [for (final c in causes) if (c.pour(objectifId)) c];

  /// [objectifIds] null : pour tous les objectifs.
  Cause ajouterCause(String texte, {List<String>? objectifIds}) {
    final c = Cause(id: nouvelId(), texte: texte.trim(), objectifIds: objectifIds);
    causes.add(c);
    return c;
  }

  Solution ajouterSolution(String texte, DateTime jour, {String? objectifId}) {
    final s = Solution(id: nouvelId(), texte: texte.trim(), creeLe: jour, objectifId: objectifId);
    solutions.add(s);
    return s;
  }

  /// Solutions à juger ce soir : actives et créées un soir d'avant, ou
  /// déjà jugées ce soir (pour pouvoir changer d'avis).
  List<Solution> solutionsEnCours(DateTime jour) {
    final deja = bilanDu(jour)?.verdicts ?? const {};
    return [
      for (final s in solutions)
        if (deja.containsKey(s.id) || (s.active && s.creeLe.isBefore(jourDe(jour)))) s
    ];
  }

  BilanJour? bilanDu(DateTime jour) => _trouver(bilans, (b) => b.jour == jourDe(jour));

  /// Le bilan de ce soir, créé s'il n'existe pas encore.
  BilanJour bilan(DateTime jour) {
    final b = bilanDu(jour);
    if (b != null) return b;
    final n = BilanJour(jour: jour);
    bilans.add(n);
    bilans.sort((a, b) => a.jour.compareTo(b.jour));
    return n;
  }

  /// Compte du minimum de ce soir, avec les tâches retirées.
  ({int fait, int total, int siTempsFait}) compte(DateTime jour) =>
      compteDuJour(taches, jour, minimumRetire: bilanDu(jour)?.minimumRetire ?? 0);

  /// Note de ce soir, calculée en direct tant que le bilan n'est pas terminé.
  double? noteDe(DateTime jour) {
    final b = bilanDu(jour);
    if (b != null && b.termine) return b.note;
    final c = compte(jour);
    return noteDuJour(
      reponses: b?.reponses ?? const [],
      minimumFait: c.fait,
      minimumTotal: c.total,
      siTempsFait: c.siTempsFait,
    );
  }

  /// « Terminer » : fige la note et les chiffres, et crée les solutions
  /// écrites ce soir (« Que changer demain ? », points d'amélioration).
  void terminerBilan(DateTime jour) {
    final b = bilan(jour);
    final c = compte(jour);
    b
      ..minimumFait = c.fait
      ..minimumTotal = c.total
      ..siTempsFait = c.siTempsFait
      ..note = noteDuJour(
          reponses: b.reponses, minimumFait: c.fait, minimumTotal: c.total, siTempsFait: c.siTempsFait);
    if (!b.termine) {
      for (final r in b.reponses) {
        final t = r.changerDemain?.trim() ?? '';
        if (t.isNotEmpty) ajouterSolution(t, jour, objectifId: r.objectifId);
      }
      for (final p in b.points) {
        if (p.solution.trim().isNotEmpty) ajouterSolution(p.solution, jour);
      }
    }
    // « Non, ça n'a pas marché » : plus proposée les soirs suivants.
    for (final s in solutions) {
      final v = b.verdicts[s.id];
      if (v != null) s.active = v != Verdict.non;
    }
    b.termine = true;
  }

  /// À appeler avant de supprimer ou de reporter une tâche : une tâche du
  /// minimum d'aujourd'hui retirée sans être faite compte comme pas faite.
  void noterRetrait(Tache t, DateTime jour) {
    final d = jourDe(jour);
    if (t.niveau != Niveau.minimum || t.faiteLe(d) || !t.concerne(d)) return;
    if (!t.repetee && t.echeance.isAfter(d)) return;
    bilan(d).minimumRetire++;
  }

  /// Bilan de la semaine qui contient [jour].
  Semaine semaine(DateTime jour) {
    final lundi = lundiDe(jour);
    final fin = lundi.add(const Duration(days: 7));
    return Semaine(lundi, [
      for (final b in bilans)
        if (b.termine && !b.jour.isBefore(lundi) && b.jour.isBefore(fin)) b
    ]);
  }

  // ---------- Lieux ----------

  Lieu? lieu(String id) => _trouver(lieux, (l) => l.id == id);

  /// id → nom, pour écrire les lieux d'une tâche.
  Map<String, String> get nomsLieux => {for (final l in lieux) l.id: l.nom};

  Lieu ajouterLieu(String nom) {
    final l = Lieu(id: nouvelId(), nom: nom.trim());
    lieux.add(l);
    return l;
  }

  /// Retire le lieu de partout : des tâches (qui deviennent « n'importe
  /// où » si c'était leur seul lieu) et du filtre « Où es-tu ? ».
  void supprimerLieu(String id) {
    lieux.removeWhere((l) => l.id == id);
    for (final t in taches) {
      t.lieux.remove(id);
    }
    if (reglages.filtreLieu == id) reglages.choisirLieu(null, DateTime.now());
  }

  Tache? tache(String id) => _trouver(taches, (t) => t.id == id);

  void supprimerTache(String id) => taches.removeWhere((t) => t.id == id);

  /// Ce qui a déjà servi dans « Il faut », du plus utilisé au moins utilisé.
  List<String> choixIlFaut() {
    final compte = <String, int>{};
    for (final t in taches) {
      for (final x in t.ilFaut) {
        compte[x] = (compte[x] ?? 0) + 1;
      }
    }
    return compte.keys.toList()..sort((a, b) => compte[b]!.compareTo(compte[a]!));
  }

  // ---------- Fichier ----------

  Map<String, dynamic> versJson() => {
        'format': 'appli-revision',
        'version': versionFormat,
        'exporteLe': DateTime.now().toIso8601String(),
        if (dernierExport != null) 'dernierExport': dernierExport!.toIso8601String(),
        'matieres': matieres.map((m) => m.versJson()).toList(),
        'chapitres': chapitres.map((c) => c.versJson()).toList(),
        'notions': notions.map((n) => n.versJson()).toList(),
        'questions': questions.map((q) => q.versJson()).toList(),
        'essais': _essais.map((e) => e.versJson()).toList(),
        'controles': controles.map((c) => c.versJson()).toList(),
        'feuilles': _feuilles.map((f) => f.versJson()).toList(),
        'taches': taches.map((t) => t.versJson()).toList(),
        'lieux': lieux.map((l) => l.versJson()).toList(),
        'objectifs': objectifs.map((o) => o.versJson()).toList(),
        'causes': causes.map((c) => c.versJson()).toList(),
        'solutions': solutions.map((s) => s.versJson()).toList(),
        'bilans': bilans.map((b) => b.versJson()).toList(),
        'casesPerso': casesPerso,
        'reglages': reglages.versJson(),
      };

  String versTexte() => const JsonEncoder.withIndent(' ').convert(versJson());

  factory Donnees.depuisJson(Map<String, dynamic> j) {
    if (j['format'] != 'appli-revision') {
      throw const FormatException("Ce fichier n'est pas une sauvegarde de l'appli.");
    }
    final version = j['version'] as int? ?? 0;
    if (version > versionFormat) {
      throw const FormatException("Sauvegarde faite par une version plus récente de l'appli.");
    }
    List<T> liste<T>(String cle, T Function(Map<String, dynamic>) f) =>
        ((j[cle] as List?) ?? []).map((e) => f(e as Map<String, dynamic>)).toList();
    final chapitres = liste('chapitres', Chapitre.depuisJson);
    final controles = liste('controles', Controle.depuisJson);

    // Version 1 : les vraies notes étaient rangées par chapitre.
    for (final n in (j['notesReelles'] as List?) ?? const []) {
      final m = n as Map<String, dynamic>;
      final ch = _trouver(chapitres, (c) => c.id == m['chapitreId']);
      if (ch == null) continue;
      controles.add(Controle(
        id: m['id'] as String,
        matiereId: ch.matiereId,
        chapitreIds: [ch.id],
        date: DateTime.parse(m['date'] as String),
        note: (m['note'] as num).toDouble(),
        sur: (m['sur'] as num).toDouble(),
      ));
    }

    final questions = liste('questions', Question.depuisJson);
    final notionDe = {for (final q in questions) q.id: q.notionId};
    // Essais d'avant la version 3 : sans notion enregistrée. On leur donne
    // une fois la notion actuelle de leur question, puis elle reste figée.
    final essais = [
      for (final e in liste('essais', Essai.depuisJson))
        e.notionId != null || notionDe[e.questionId] == null
            ? e
            : Essai(
                id: e.id,
                questionId: e.questionId,
                chapitreId: e.chapitreId,
                seanceId: e.seanceId,
                passage: e.passage,
                resultat: e.resultat,
                date: e.date,
                dureeMs: e.dureeMs,
                notionId: notionDe[e.questionId],
                prevues: e.prevues,
                cause: e.cause,
                portee: e.portee,
              ),
    ];
    return Donnees(
      matieres: liste('matieres', Matiere.depuisJson),
      chapitres: chapitres,
      notions: liste('notions', Notion.depuisJson),
      questions: questions,
      essais: essais,
      controles: controles,
      feuilles: liste('feuilles', FeuilleBlanche.depuisJson),
      taches: liste('taches', Tache.depuisJson),
      reglages: Reglages.depuisJson(j['reglages'] as Map<String, dynamic>?),
      lieux: j['lieux'] == null ? null : liste('lieux', Lieu.depuisJson),
      objectifs: liste('objectifs', Objectif.depuisJson),
      causes: j['causes'] == null ? null : liste('causes', Cause.depuisJson),
      solutions: liste('solutions', Solution.depuisJson),
      bilans: liste('bilans', BilanJour.depuisJson),
      casesPerso: (j['casesPerso'] as List?)?.cast<String>().toList(),
      dernierExport:
          j['dernierExport'] == null ? null : DateTime.parse(j['dernierExport'] as String),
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
    try {
      return Donnees.depuisJson(j);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Sauvegarde abîmée : des informations manquent ou sont fausses.');
    }
  }
}

DateTime _jour(DateTime d) => DateTime(d.year, d.month, d.day);

T? _trouver<T>(Iterable<T> liste, bool Function(T) test) {
  for (final x in liste) {
    if (test(x)) return x;
  }
  return null;
}

/// Résultat de [lireFiche].
class FicheLue {
  /// Titres de notions, dans l'ordre de la fiche.
  final List<String> notions;
  final List<({String? notion, String enonce, String reponse})> questions;

  /// Numéros des lignes de texte qui ne sont ni un titre ni une question.
  final List<int> lignesIgnorees;

  const FicheLue(this.notions, this.questions, this.lignesIgnorees);
}

/// Lit une fiche de chapitre ou une liste de questions collée d'un coup.
///
/// - Une ligne qui commence par `#` est un **titre** : elle devient une notion.
///   Les questions qui suivent sont rangées dans cette notion.
/// - Une ligne `question | réponse` est une **question**.
/// - Les autres lignes (texte du cours, puces…) sont ignorées et comptées.
///
/// Exemple :
/// ```
/// # Les croisades
/// Qui lance l'appel en 1095 ? | Le pape Urbain II, au concile de Clermont
/// # La Reconquista
/// Jusqu'à quand dure-t-elle ? | 1492
/// ```
FicheLue lireFiche(String texte) {
  final notions = <String>[];
  final questions = <({String? notion, String enonce, String reponse})>[];
  final ignorees = <int>[];
  String? notionActuelle;
  final lignes = texte.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lignes.length; i++) {
    final ligne = lignes[i].trim();
    if (ligne.isEmpty) continue;
    if (ligne.startsWith('#')) {
      final titre = ligne.replaceFirst(RegExp(r'^#+'), '').trim();
      if (titre.isEmpty) {
        ignorees.add(i + 1);
        continue;
      }
      if (!notions.contains(titre)) notions.add(titre);
      notionActuelle = titre;
      continue;
    }
    final pos = ligne.indexOf('|');
    final q = pos > 0 ? ligne.substring(0, pos).trim() : '';
    final r = pos > 0 ? ligne.substring(pos + 1).trim() : '';
    if (q.isEmpty || r.isEmpty) {
      ignorees.add(i + 1);
    } else {
      questions.add((notion: notionActuelle, enonce: q, reponse: r));
    }
  }
  return FicheLue(notions, questions, ignorees);
}
