import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';

class _Morceau {
  final TextEditingController nom = TextEditingController();
  Niveau niveau;
  DateTime echeance;
  _Morceau(this.niveau, this.echeance);
}

/// Ajouter ou modifier une tâche.
///
/// Seul le titre est obligatoire : le reste a une valeur par défaut, pour
/// qu'ajouter une tâche prenne 5 secondes. Les options (lieu, échéance,
/// il faut, morceaux, chapitre, répéter) existent en deux versions à
/// comparer (demande du 12 déc.) :
/// - A : repliées sous « Plus d'options » ;
/// - B : toujours visibles, en plus discret (fond plus sombre, texte plus petit).
class EcranTache extends StatefulWidget {
  final Stockage stockage;
  final String? tacheId;

  /// Pour les tests : le jour d'aujourd'hui.
  final DateTime? jour;

  const EcranTache({super.key, required this.stockage, this.tacheId, this.jour});

  @override
  State<EcranTache> createState() => _EcranTacheState();
}

class _EcranTacheState extends State<EcranTache> {
  final _titre = TextEditingController();
  final _nouvelIlFaut = TextEditingController();
  final _lien = TextEditingController();
  final List<String> _notionIds = [];
  bool _seulementErreurs = false;
  String? _controleId;
  Niveau _niveau = Niveau.siTemps;
  int _duree = 15;
  Lieu _lieu = Lieu.partout;
  late DateTime _auj;
  late DateTime _echeance;
  final List<String> _ilFaut = [];
  String? _chapitreId;
  Repetition _repetition = Repetition.jamais;
  final List<_Morceau> _morceaux = [];

  Tache? get _tache => widget.tacheId == null ? null : widget.stockage.donnees.tache(widget.tacheId!);

  @override
  void initState() {
    super.initState();
    _auj = jourDe(widget.jour ?? DateTime.now());
    _echeance = _auj;
    final t = _tache;
    if (t != null) {
      _titre.text = t.titre;
      _niveau = t.niveau;
      _duree = t.dureeMin;
      _lieu = t.lieu;
      _echeance = t.echeance;
      _ilFaut.addAll(t.ilFaut);
      _chapitreId = t.chapitreId;
      _repetition = t.repetition;
      _notionIds.addAll(t.notionIds);
      _seulementErreurs = t.seulementErreurs;
      _controleId = t.controleId;
      _lien.text = t.lien ?? '';
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _nouvelIlFaut.dispose();
    _lien.dispose();
    for (final m in _morceaux) {
      m.nom.dispose();
    }
    super.dispose();
  }

  String get _version => widget.stockage.donnees.reglages.optionsTache;

  Future<void> _enregistrer() async {
    final titre = _titre.text.trim();
    if (titre.isEmpty) {
      message(context, 'Écris un titre.');
      return;
    }
    final t = _tache;
    final morceaux = [
      for (final m in _morceaux)
        if (m.nom.text.trim().isNotEmpty) m,
    ];
    await widget.stockage.changer((d) {
      void remplir(Tache x) {
        x
          ..dureeMin = _duree
          ..lieu = _lieu
          ..ilFaut = [..._ilFaut]
          ..chapitreId = _chapitreId
          ..notionIds = _chapitreId == null ? [] : [..._notionIds]
          ..seulementErreurs = _chapitreId != null && _seulementErreurs
          ..controleId = _controleId
          ..lien = _lien.text.trim().isEmpty ? null : _lien.text.trim()
          ..repetition = _repetition;
      }

      if (t != null) {
        t
          ..titre = titre
          ..niveau = _niveau
          ..echeance = jourDe(_echeance);
        remplir(t);
      } else if (morceaux.isEmpty) {
        final x = nouvelleTache(titre, echeance: _echeance)..niveau = _niveau;
        remplir(x);
        d.ajouterTache(x);
      } else {
        // Un morceau = une tâche, avec son niveau et son échéance.
        final groupe = nouvelId();
        for (final m in morceaux) {
          final x = nouvelleTache('$titre : ${m.nom.text.trim()}', echeance: m.echeance)
            ..niveau = m.niveau
            ..groupe = groupe;
          remplir(x);
          d.ajouterTache(x);
        }
      }
    });
    if (mounted) Navigator.pop(context);
  }

  Future<void> _supprimer() async {
    final t = _tache;
    if (t == null) return;
    final ok = await confirmer(context, 'Supprimer « ${t.titre} » ?', 'La tâche sera effacée.');
    if (!ok) return;
    await widget.stockage.changer((d) => d.supprimerTache(t.id));
    if (mounted) Navigator.pop(context);
  }

  Future<DateTime?> _choisirDate(DateTime depart) => showDatePicker(
        context: context,
        initialDate: depart.isBefore(_auj) ? _auj : depart,
        firstDate: _auj,
        lastDate: _auj.add(const Duration(days: 365)),
      );

  void _ajouterIlFaut(String texte) {
    final x = texte.trim();
    if (x.isEmpty) return;
    setState(() {
      if (!_ilFaut.contains(x)) _ilFaut.add(x);
      _nouvelIlFaut.clear();
    });
  }

  // ---------- Affichage ----------

  @override
  Widget build(BuildContext context) {
    final edition = _tache != null;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(edition ? 'Modifier la tâche' : 'Nouvelle tâche'),
        actions: [
          FilledButton(
            onPressed: _enregistrer,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14)),
            child: const Text('Enregistrer'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'supprimer') {
                await _supprimer();
              } else {
                await widget.stockage.changer((d) => d.reglages.optionsTache = v);
                setState(() {});
              }
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                  value: 'A',
                  checked: _version == 'A',
                  child: const Text('Réglages facultatifs : repliés')),
              CheckedPopupMenuItem(
                  value: 'B',
                  checked: _version == 'B',
                  child: const Text('Réglages facultatifs : toujours visibles')),
              if (edition) const PopupMenuItem(value: 'supprimer', child: Text('Supprimer la tâche')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _etiquette(context, 'Quoi faire ?'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _titre,
              autofocus: !edition,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  hintText: 'ex. DM de maths', border: OutlineInputBorder()),
            ),
          ),
          _etiquette(context, 'Obligatoire ce jour-là ?'),
          _rangee([
            for (final n in Niveau.values)
              ChoiceChip(
                label: Text(n == Niveau.minimum ? 'Oui : minimum du jour' : "Non : si j'ai le temps"),
                selected: _niveau == n,
                onSelected: (_) => setState(() => _niveau = n),
              ),
          ]),
          _etiquette(context, 'Combien de temps ça prend ?'),
          _rangee([
            for (final m in dureesProposees)
              ChoiceChip(
                label: Text(m == dureePlus ? "Plus d'1 h" : texteDuree(m)),
                selected: _duree == m,
                onSelected: (_) => setState(() => _duree = m),
              ),
          ]),
          const SizedBox(height: 16),
          if (_version == 'A') _versionA(context) else _versionB(context),
        ],
      ),
    );
  }

  /// A : un bloc replié qui résume ce qui est choisi.
  Widget _versionA(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Card.filled(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            title: const Text('Réglages facultatifs'),
            subtitle: Text(_resume(), maxLines: 2, overflow: TextOverflow.ellipsis),
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.only(bottom: 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            expandedAlignment: Alignment.centerLeft,
            children: _options(context, discret: false),
          ),
        ),
      );

  /// B : toujours visible, sur un fond plus sombre, texte plus petit.
  /// Le titre dit pourquoi cette zone est plus sombre : rien n'y est obligatoire.
  Widget _versionB(BuildContext context) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text('Réglages facultatifs', style: Theme.of(context).textTheme.titleSmall),
            ),
            ..._options(context, discret: true),
          ],
        ),
      );

  String _resume() {
    final morceaux = <String>[_lieu.libelle, 'pour ${_texteEcheance(_echeance).toLowerCase()}'];
    if (_ilFaut.isNotEmpty) morceaux.add('il te faut : ${_ilFaut.join(', ')}');
    if (_chapitreId != null) morceaux.add(_seulementErreurs ? 'test de mes erreurs' : 'test du chapitre');
    if (_controleId != null) morceaux.add('contrôle à préparer');
    if (_lien.text.trim().isNotEmpty) morceaux.add('lien');
    if (_repetition != Repetition.jamais) morceaux.add(_texteRepetition(_repetition).toLowerCase());
    if (_morceaux.isNotEmpty) morceaux.add('${_morceaux.length} morceau(x)');
    return morceaux.join(' · ');
  }

  String _texteEcheance(DateTime e) {
    final n = jourDe(e).difference(_auj).inDays;
    if (n == 0) return "Aujourd'hui";
    if (n == 1) return 'Demain';
    return texteDateCourte(e);
  }

  String _texteRepetition(Repetition r) {
    const jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
    return r == Repetition.chaqueSemaine ? 'Chaque ${jours[_echeance.weekday - 1]}' : r.libelle;
  }

  List<Widget> _options(BuildContext context, {required bool discret}) {
    final d = widget.stockage.donnees;
    final compact = discret ? VisualDensity.compact : VisualDensity.standard;
    Widget lab(String t) => _etiquette(context, t, petit: discret);
    final demain = _auj.add(const Duration(days: 1));
    final autreDate = jourDe(_echeance) != _auj && jourDe(_echeance) != demain;
    final suggestions = [
      for (final x in d.choixIlFaut())
        if (!_ilFaut.contains(x)) x,
    ].take(8);
    final chapitres = [
      for (final m in d.matieres)
        for (final c in d.chapitresDe(m.id)) (c.id, '${m.nom} · ${c.titre}'),
    ];
    // Contrôles à venir (ou celui déjà lié), du plus proche au plus lointain.
    final controles = [
      for (final c in [...d.controles]..sort((a, b) => a.date.compareTo(b.date)))
        if (!jourDe(c.date).isBefore(_auj) || c.id == _controleId)
          (c.id, '${d.matiere(c.matiereId)?.nom ?? '?'} · ${texteDateCourte(c.date)}'),
    ];
    return [
      lab('Il faut être où ?'),
      _rangee([
        for (final l in Lieu.values)
          ChoiceChip(
            visualDensity: compact,
            label: Text(l.libelle),
            selected: _lieu == l,
            onSelected: (_) => setState(() => _lieu = l),
          ),
      ]),
      lab('Pour quand ?'),
      _rangee([
        ChoiceChip(
          visualDensity: compact,
          label: const Text("Aujourd'hui"),
          selected: jourDe(_echeance) == _auj,
          onSelected: (_) => setState(() => _echeance = _auj),
        ),
        ChoiceChip(
          visualDensity: compact,
          label: const Text('Demain'),
          selected: jourDe(_echeance) == demain,
          onSelected: (_) => setState(() => _echeance = demain),
        ),
        ChoiceChip(
          visualDensity: compact,
          label: Text(autreDate ? texteDateCourte(_echeance) : 'Autre jour…'),
          selected: autreDate,
          onSelected: (_) async {
            final r = await _choisirDate(_echeance);
            if (r != null) setState(() => _echeance = r);
          },
        ),
      ]),
      lab('Ce qu\'il te faut pour la faire'),
      _rangee([
        for (final x in _ilFaut)
          InputChip(
            visualDensity: compact,
            label: Text(x),
            selected: true,
            showCheckmark: false,
            onDeleted: () => setState(() => _ilFaut.remove(x)),
          ),
        for (final x in suggestions)
          // Le « + » montre qu'un appui l'ajoute (déjà utilisé dans une autre tâche).
          ActionChip(
              visualDensity: compact,
              avatar: const Icon(Icons.add, size: 16),
              label: Text(x),
              onPressed: () => _ajouterIlFaut(x)),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: TextField(
          controller: _nouvelIlFaut,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: _ajouterIlFaut,
          style: discret ? const TextStyle(fontSize: 14) : null,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Un objet ou une personne (écris ou dicte)',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Ajouter',
              icon: const Icon(Icons.add),
              onPressed: () => _ajouterIlFaut(_nouvelIlFaut.text),
            ),
          ),
        ),
      ),
      if (_tache == null) ..._partieMorceaux(context, discret: discret),
      lab('Chapitre à tester'),
      _aide(context, 'La tâche aura un bouton « Faire le test ».', discret),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButton<String?>(
          isExpanded: true,
          value: chapitres.any((c) => c.$1 == _chapitreId) ? _chapitreId : null,
          style: discret
              ? Theme.of(context).textTheme.bodyMedium
              : Theme.of(context).textTheme.bodyLarge,
          items: [
            const DropdownMenuItem(value: null, child: Text('Aucun')),
            for (final c in chapitres) DropdownMenuItem(value: c.$1, child: Text(c.$2)),
          ],
          onChanged: (v) => setState(() {
            _chapitreId = v;
            _notionIds.clear();
          }),
        ),
      ),
      if (_chapitreId != null) ..._partieTest(context, discret: discret),
      lab('Contrôle à préparer'),
      _aide(context, 'La tâche aura un bouton pour tester ses chapitres, et sera pour le jour du contrôle.', discret),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButton<String?>(
          isExpanded: true,
          value: controles.any((c) => c.$1 == _controleId) ? _controleId : null,
          style: discret
              ? Theme.of(context).textTheme.bodyMedium
              : Theme.of(context).textTheme.bodyLarge,
          items: [
            const DropdownMenuItem(value: null, child: Text('Aucun')),
            for (final c in controles) DropdownMenuItem(value: c.$1, child: Text(c.$2)),
          ],
          onChanged: (v) => setState(() {
            _controleId = v;
            // L'échéance devient la date du contrôle.
            final c = v == null ? null : d.controle(v);
            if (c != null && !jourDe(c.date).isBefore(_auj)) _echeance = jourDe(c.date);
          }),
        ),
      ),
      lab('Lien à ouvrir (vidéo, PDF du cours, site)'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: _lien,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          style: discret ? const TextStyle(fontSize: 14) : null,
          decoration: const InputDecoration(
              isDense: true, hintText: 'https://…', border: OutlineInputBorder()),
        ),
      ),
      lab('À refaire ?'),
      _rangee([
        for (final r in Repetition.values)
          ChoiceChip(
            visualDensity: compact,
            label: Text(_texteRepetition(r)),
            selected: _repetition == r,
            onSelected: (_) => setState(() => _repetition = r),
          ),
      ]),
    ];
  }

  /// Idées 1 et 2 : tester seulement des notions, ou seulement ses erreurs.
  List<Widget> _partieTest(BuildContext context, {required bool discret}) {
    final notions = widget.stockage.donnees.notionsDe(_chapitreId!);
    return [
      _etiquette(context, 'Quelles questions ?', petit: discret),
      _rangee([
        ChoiceChip(
          visualDensity: VisualDensity.compact,
          label: const Text('Toutes'),
          selected: !_seulementErreurs,
          onSelected: (_) => setState(() => _seulementErreurs = false),
        ),
        ChoiceChip(
          visualDensity: VisualDensity.compact,
          label: const Text('Celles ratées au dernier test'),
          selected: _seulementErreurs,
          onSelected: (_) => setState(() => _seulementErreurs = true),
        ),
      ]),
      if (notions.isNotEmpty) ...[
        _etiquette(context, 'Seulement certaines notions ? (rien coché = tout le chapitre)', petit: discret),
        _rangee([
          for (final n in notions)
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: Text(n.titre),
              selected: _notionIds.contains(n.id),
              onSelected: (oui) => setState(() => oui ? _notionIds.add(n.id) : _notionIds.remove(n.id)),
            ),
        ]),
      ],
    ];
  }

  List<Widget> _partieMorceaux(BuildContext context, {required bool discret}) => [
        _etiquette(context, 'Trop longue ? Coupe-la en morceaux', petit: discret),
        _aide(context, 'Chaque morceau devient une tâche à part (ex. « DM de maths : exercice 1 »).', discret),
        for (final m in _morceaux)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: m.nom,
                        style: discret ? const TextStyle(fontSize: 14) : null,
                        decoration: const InputDecoration(
                            isDense: true, hintText: 'ex. exercices 1 et 2'),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final n in Niveau.values)
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(n == Niveau.minimum ? 'Obligatoire' : "Si j'ai le temps"),
                              selected: m.niveau == n,
                              onSelected: (_) => setState(() => m.niveau = n),
                            ),
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.event, size: 16),
                            label: Text(_texteEcheance(m.echeance)),
                            onPressed: () async {
                              final r = await _choisirDate(m.echeance);
                              if (r != null) setState(() => m.echeance = r);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Retirer ce morceau',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _morceaux.remove(m)),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.content_cut, size: 18),
              label: const Text('Ajouter un morceau'),
              onPressed: () => setState(() => _morceaux.add(_Morceau(_niveau, _echeance))),
            ),
          ),
        ),
      ];

  Widget _etiquette(BuildContext context, String texte, {bool petit = false}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Text(texte,
            style: (petit
                    ? Theme.of(context).textTheme.labelMedium
                    : Theme.of(context).textTheme.labelLarge)
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  /// Une ligne d'explication sous un titre, quand le titre seul ne dit pas
  /// ce que le choix change.
  Widget _aide(BuildContext context, String texte, bool discret) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: Text(texte,
            style: TextStyle(
                fontSize: discret ? 12 : 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _rangee(List<Widget> enfants) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, runSpacing: 4, children: enfants),
      );
}
