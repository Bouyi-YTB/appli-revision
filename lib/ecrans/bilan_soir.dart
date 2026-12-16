import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';
import 'semaine.dart';

/// Couleur d'une note du jour : vert dès 14, orange dès 10, rouge en dessous.
Color couleurNoteJour(double? n) => couleurAffichee(couleurPour(n, 14));

/// Le bilan du soir, une étape par écran (doc du 12 déc.) :
/// chaque objectif, ce qui est fait, points d'amélioration, solutions en
/// cours, ce qui a marché, demain, ton bilan. Toutes les étapes se passent.
/// Tout est enregistré au fur et à mesure : on peut le reprendre plus tard.
class EcranBilanSoir extends StatefulWidget {
  final Stockage stockage;

  /// Le soir du bilan (sinon, aujourd'hui).
  final DateTime? jour;

  /// Ouvrir directement sur « Ton bilan » (depuis l'historique).
  final bool surLeResultat;

  const EcranBilanSoir({super.key, required this.stockage, this.jour, this.surLeResultat = false});

  @override
  State<EcranBilanSoir> createState() => _EcranBilanSoirState();
}

enum _Etape { objectif, fait, points, solutions, marche, demain, resultat }

class _EcranBilanSoirState extends State<EcranBilanSoir> {
  late final DateTime _jour = jourDe(widget.jour ?? DateTime.now());
  late final PageController _pages;
  late final List<(_Etape, Objectif?)> _etapes;
  int _index = 0;

  /// Un champ de texte par clé, gardé tant que l'écran est ouvert.
  final _champs = <String, TextEditingController>{};

  Donnees get _d => widget.stockage.donnees;
  BilanJour get _b => _d.bilan(_jour);

  @override
  void initState() {
    super.initState();
    // Les objectifs déjà répondus ce soir restent, même arrêtés depuis.
    final objectifs = [
      for (final o in _d.objectifs)
        if (o.actif || _d.bilanDu(_jour)?.reponse(o.id) != null) o
    ];
    _etapes = [
      for (final o in objectifs) (_Etape.objectif, o),
      for (final e in _Etape.values.skip(1)) (e, null),
    ];
    _index = widget.surLeResultat ? _etapes.length - 1 : 0;
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _sauver();
    _pages.dispose();
    for (final c in _champs.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Les champs de texte changent les données sans les écrire à chaque
  /// lettre : on écrit en changeant d'étape et en quittant.
  void _sauver() => widget.stockage.changer((_) {});

  TextEditingController _champ(String cle, String depart) =>
      _champs.putIfAbsent(cle, () => TextEditingController(text: depart));

  void _aller(int i) {
    FocusScope.of(context).unfocus();
    _pages.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _terminer() async {
    FocusScope.of(context).unfocus();
    await widget.stockage.changer((d) => d.terminerBilan(_jour));
    if (!mounted) return;
    if (_jour.weekday == DateTime.sunday) {
      await Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => EcranSemaine(stockage: widget.stockage, jour: _jour)));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.stockage,
      builder: (context, _) {
        final note = _d.noteDe(_jour);
        final echelle = _d.reglages.echelle;
        final dernier = _index == _etapes.length - 1;
        return Scaffold(
          appBar: AppBar(
            title: Text(note == null ? 'Bilan du soir' : 'Note : ${texteNoteDuJour(note, echelle: echelle)}'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(value: (_index + 1) / _etapes.length),
            ),
          ),
          body: PageView(
            controller: _pages,
            onPageChanged: (i) {
              _sauver();
              setState(() => _index = i);
            },
            children: [
              for (final (e, o) in _etapes)
                switch (e) {
                  _Etape.objectif => _pageObjectif(context, o!),
                  _Etape.fait => _pageFait(context),
                  _Etape.points => _pagePoints(context),
                  _Etape.solutions => _pageSolutions(context),
                  _Etape.marche => _pageMarche(context),
                  _Etape.demain => _pageDemain(context),
                  _Etape.resultat => _pageResultat(context),
                },
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  if (_index > 0) TextButton(onPressed: () => _aller(_index - 1), child: const Text('Retour')),
                  const Spacer(),
                  dernier
                      ? FilledButton(onPressed: _terminer, child: const Text('Terminer'))
                      : FilledButton(onPressed: () => _aller(_index + 1), child: const Text('Suivant')),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------- Pièces communes ----------

  Widget _page(BuildContext context, String titre, List<Widget> enfants) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(titre, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          ...enfants,
        ],
      );

  Widget _sousTitre(BuildContext context, String texte) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(texte, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _gris(BuildContext context, String texte) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(texte, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _texte(String cle, String depart, String label, void Function(String) changer, {int? lignes}) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextField(
          controller: _champ(cle, depart),
          textCapitalization: TextCapitalization.sentences,
          maxLines: lignes,
          minLines: 1,
          decoration: InputDecoration(labelText: label),
          onChanged: changer,
        ),
      );

  // ---------- 1. Chaque objectif ----------

  Widget _pageObjectif(BuildContext context, Objectif o) {
    final rep = _b.reponse(o.id);
    final couleurs = Theme.of(context).colorScheme;
    return _page(context, o.titre, [
      if (o.pourquoi != null) _gris(context, o.pourquoi!),
      _gris(context, o.importance.libelle),
      const SizedBox(height: 12),
      for (final r in Reussite.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: rep?.reussite == r
              ? FilledButton(onPressed: () {}, child: Text(r.libelle))
              : OutlinedButton(
                  onPressed: () => widget.stockage.changer((_) {
                    if (rep != null) {
                      rep.reussite = r;
                    } else {
                      _b.reponses.add(ReponseObjectif(
                          objectifId: o.id, titre: o.titre, importance: o.importance, reussite: r));
                    }
                  }),
                  child: Text(r.libelle),
                ),
        ),
      if (rep != null && rep.reussite != Reussite.reussi) ...[
        _sousTitre(context, 'Pourquoi ? (facultatif)'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in _d.causesPour(o.id))
              FilterChip(
                label: Text(c.texte),
                selected: rep.causeIds.contains(c.id),
                onSelected: (oui) => widget.stockage.changer((_) {
                  oui ? rep.causeIds.add(c.id) : rep.causeIds.remove(c.id);
                }),
              ),
            ActionChip(
              avatar: Icon(Icons.add, size: 18, color: couleurs.primary),
              label: const Text('Cause'),
              onPressed: () => _nouvelleCause(context, o, rep),
            ),
          ],
        ),
        _texte('demain-${o.id}', rep.changerDemain ?? '', 'Que changer demain ?',
            (v) => rep.changerDemain = v.trim().isEmpty ? null : v.trim()),
      ],
    ]);
  }

  /// Ta propre cause : pour cet objectif, pour tous, ou pour ceux choisis.
  Future<void> _nouvelleCause(BuildContext context, Objectif o, ReponseObjectif rep) async {
    final texte = TextEditingController();
    var portee = 'cet';
    final choisis = <String>{o.id};
    final autres = _d.objectifsActifs;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Nouvelle cause'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: texte,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Cause'),
                ),
                const SizedBox(height: 16),
                Wrap(spacing: 8, children: [
                  for (final (v, l) in [('cet', 'Cet objectif'), ('tous', 'Tous'), ('choix', 'Choisir')])
                    ChoiceChip(label: Text(l), selected: portee == v, onSelected: (_) => setD(() => portee = v)),
                ]),
                if (portee == 'choix')
                  for (final x in autres)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(x.titre),
                      value: choisis.contains(x.id),
                      onChanged: (oui) => setD(() => oui! ? choisis.add(x.id) : choisis.remove(x.id)),
                    ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ajouter')),
          ],
        ),
      ),
    );
    final t = texte.text.trim();
    texte.dispose();
    if (ok != true || t.isEmpty) return;
    await widget.stockage.changer((d) {
      final ids = switch (portee) { 'tous' => null, 'choix' => [...choisis], _ => [o.id] };
      final c = d.ajouterCause(t, objectifIds: ids);
      rep.causeIds.add(c.id);
    });
  }

  // ---------- 2. Ce qui est fait ----------

  Widget _pageFait(BuildContext context) {
    final j = journee(_d.taches, _jour);
    final minimum = [
      ...j.faites.where((t) => t.niveau == Niveau.minimum),
      ...[...j.minimum, ...j.pasFaisable]
          .where((t) => t.niveau == Niveau.minimum && (t.repetee || !t.echeance.isAfter(_jour))),
    ];
    final enPlus = j.faites.where((t) => t.niveau == Niveau.siTemps).toList();
    final c = _d.compte(_jour);
    final tests = _testsDuJour();
    return _page(context, 'Ce qui est fait', [
      if (minimum.isNotEmpty) ...[
        _sousTitre(context, 'Minimum du jour : ${c.fait} sur ${c.total}'),
        for (final t in minimum) _caseTache(t),
      ],
      if (enPlus.isNotEmpty) ...[
        _sousTitre(context, "Si j'ai le temps"),
        for (final t in enPlus) _caseTache(t),
      ],
      if (tests.isNotEmpty) ...[
        _sousTitre(context, 'Tests'),
        for (final (titre, note) in tests)
          ListTile(contentPadding: EdgeInsets.zero, title: Text(titre), trailing: Text(texteNote(note))),
      ],
      _sousTitre(context, 'Tes cases'),
      for (final x in _d.casesPerso)
        GestureDetector(
          onLongPress: () => _supprimerCase(context, x),
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(x),
            value: _b.casesCochees.contains(x),
            onChanged: (oui) => widget.stockage.changer((_) {
              oui! ? _b.casesCochees.add(x) : _b.casesCochees.remove(x);
            }),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _nouvelleCase(context),
          icon: const Icon(Icons.add),
          label: const Text('Case'),
        ),
      ),
    ]);
  }

  Widget _caseTache(Tache t) => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(t.titre),
        value: t.faiteLe(_jour),
        onChanged: (oui) => widget.stockage.changer((_) => t.cocher(_jour, oui!)),
      );

  /// Chapitres testés ce soir, avec la note du premier passage.
  List<(String, double)> _testsDuJour() {
    final parChapitre = <String, List<Essai>>{};
    for (final e in _d.essais) {
      if (e.passage != 1 || jourDe(e.date) != _jour) continue;
      parChapitre.putIfAbsent(e.chapitreId, () => []).add(e);
    }
    return [
      for (final MapEntry(key: id, value: es) in parChapitre.entries)
        (
          _d.chapitre(id)?.titre ?? 'Chapitre supprimé',
          20 * es.fold(0.0, (s, e) => s + e.resultat.points) / es.length,
        )
    ];
  }

  Future<void> _nouvelleCase(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouvelle case', libelles: ['Ex. Pause sans écran'], bouton: 'Ajouter');
    final t = r?.first.trim() ?? '';
    if (t.isEmpty || _d.casesPerso.contains(t)) return;
    await widget.stockage.changer((d) {
      d.casesPerso.add(t);
      _b.casesCochees.add(t);
    });
  }

  Future<void> _supprimerCase(BuildContext context, String x) async {
    final ok = await confirmer(context, 'Supprimer « $x » ?', 'Elle ne sera plus proposée.');
    if (ok) await widget.stockage.changer((d) => d.casesPerso.remove(x));
  }

  // ---------- 3. Points d'amélioration ----------

  Widget _pagePoints(BuildContext context) {
    final b = _b;
    final dejaLa = {for (final p in b.points) p.erreur};
    final faits = [for (final f in faitsDuJour(_d.taches, _d.essais, _jour)) if (!dejaLa.contains(f)) f];
    return _page(context, "Points d'amélioration", [
      if (faits.isNotEmpty)
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final f in faits)
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: Text(f),
              onPressed: () => widget.stockage.changer((_) => b.points.add(PointAmelioration(erreur: f))),
            ),
        ]),
      for (final (i, p) in b.points.indexed)
        Card.outlined(
          key: ObjectKey(p),
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
            child: Column(children: [
              Row(children: [
                Expanded(child: _texte('erreur-${identityHashCode(p)}', p.erreur, 'Erreur', (v) => p.erreur = v)),
                IconButton(
                  tooltip: 'Retirer',
                  icon: const Icon(Icons.close),
                  onPressed: () => widget.stockage.changer((_) => b.points.removeAt(i)),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(children: [
                  _texte('petites-${identityHashCode(p)}', p.petitesErreurs, 'Petites erreurs qui y ont mené',
                      (v) => p.petitesErreurs = v, lignes: null),
                  _texte('solution-${identityHashCode(p)}', p.solution, 'Solution', (v) => p.solution = v,
                      lignes: null),
                ]),
              ),
            ]),
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => widget.stockage.changer((_) => b.points.add(PointAmelioration(erreur: ''))),
          icon: const Icon(Icons.add),
          label: const Text('Autre point'),
        ),
      ),
    ]);
  }

  // ---------- 4. Solutions en cours ----------

  Widget _pageSolutions(BuildContext context) {
    final b = _b;
    final liste = _d.solutionsEnCours(_jour);
    return _page(context, 'Solutions en cours', [
      if (liste.isEmpty) _gris(context, 'Aucune solution à juger ce soir.'),
      for (final s in liste)
        Card.outlined(
          margin: const EdgeInsets.only(top: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _gris(context, 'Tu essayais :'),
                Text('« ${s.texte} »', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                const Text('Ça a marché ?'),
                Wrap(spacing: 8, children: [
                  for (final v in Verdict.values)
                    ChoiceChip(
                      label: Text(v.libelle),
                      selected: b.verdicts[s.id] == v,
                      onSelected: (_) => widget.stockage.changer((_) => b.verdicts[s.id] = v),
                    ),
                ]),
                if (b.verdicts[s.id] == Verdict.ajuster)
                  _texte('ajuster-${s.id}', s.texte, 'Nouvelle version', (v) {
                    if (v.trim().isNotEmpty) s.texte = v.trim();
                  }),
              ],
            ),
          ),
        ),
    ]);
  }

  // ---------- 5. Ce qui a marché ----------

  Widget _pageMarche(BuildContext context) {
    final b = _b;
    return _page(context, 'Ce qui a marché', [
      _texte('fort', b.pointFort, 'Point fort', (v) => b.pointFort = v.trim(), lignes: null),
      _texte('comment', b.comment, 'Comment ?', (v) => b.comment = v.trim(), lignes: null),
      _texte('conseil', b.conseil, 'Conseil pour la suite', (v) => b.conseil = v.trim(), lignes: null),
    ]);
  }

  // ---------- 6. Demain ----------

  Widget _pageDemain(BuildContext context) {
    final j = journee(_d.taches, _jour);
    final pasFaites = [
      for (final t in [...j.minimum, ...j.siTemps, ...j.pasFaisable])
        if (!t.repetee && !t.echeance.isAfter(_jour)) t
    ];
    final demain = _jour.add(const Duration(days: 1));
    return _page(context, 'Demain', [
      if (pasFaites.isEmpty) _gris(context, 'Rien à reporter.'),
      for (final t in pasFaites)
        Card.outlined(
          margin: const EdgeInsets.only(top: 8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.titre, style: Theme.of(context).textTheme.titleMedium),
                if (t.niveau == Niveau.minimum) _gris(context, t.niveau.libelle),
                Wrap(children: [
                  TextButton(
                    onPressed: () => _reporter(t, demain),
                    child: const Text('Demain'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final r = await showDatePicker(
                        context: context,
                        initialDate: demain.add(const Duration(days: 1)),
                        firstDate: demain,
                        lastDate: _jour.add(const Duration(days: 365)),
                      );
                      if (r != null) await _reporter(t, r);
                    },
                    child: const Text('Plus tard'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final ok = await confirmer(context, 'Supprimer « ${t.titre} » ?', 'La tâche sera effacée.');
                      if (ok) {
                        await widget.stockage.changer((d) {
                          d.noterRetrait(t, _jour);
                          d.supprimerTache(t.id);
                        });
                      }
                    },
                    child: const Text('Supprimer'),
                  ),
                ]),
              ],
            ),
          ),
        ),
    ]);
  }

  Future<void> _reporter(Tache t, DateTime quand) => widget.stockage.changer((d) {
        d.noterRetrait(t, _jour);
        t.echeance = jourDe(quand);
      });

  // ---------- 7. Ton bilan ----------

  Widget _pageResultat(BuildContext context) {
    final b = _b;
    final note = _d.noteDe(_jour);
    final phrases = phrasesDuBilan(b,
        causes: _d.causes, solutions: _d.solutions, compte: b.termine ? null : _d.compte(_jour));
    return _page(context, 'Ton bilan', [
      Text(
        note == null ? 'Pas de note' : texteNoteDuJour(note, echelle: _d.reglages.echelle),
        style: Theme.of(context)
            .textTheme
            .displaySmall
            ?.copyWith(color: note == null ? null : couleurNoteJour(note), fontWeight: FontWeight.w600),
      ),
      if (note == null) _gris(context, 'Ni objectif ni minimum du jour.'),
      const SizedBox(height: 12),
      for (final p in phrases)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(p)),
      if (b.termine) _gris(context, 'Terminé. Tu peux encore le changer.'),
    ]);
  }
}
