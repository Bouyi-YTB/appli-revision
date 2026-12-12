import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';

enum _Phase { choix, feuille, grille, questions }

/// Le test cours caché.
///
/// 1. (si le chapitre a des notions) Feuille blanche : l'élève écrit tout ce
///    qu'il sait, puis coche les notions écrites. But : trouver les oublis
///    sans aucun indice (rappel libre, « détecteur de trous », 5,0/5).
/// 2. Questions une à une, réponse sur la feuille, correction, auto-correction.
///    Après une erreur, sa cause en un geste (but : bilan du soir).
/// 3. Reprise des erreurs.
class EcranTest extends StatefulWidget {
  final Stockage stockage;
  final String chapitreId;
  final List<Question> questions;

  /// Tout le chapitre, des notions choisies, ou les erreurs seulement.
  /// Les erreurs seules passent sans feuille blanche.
  final Portee portee;

  const EcranTest({
    super.key,
    required this.stockage,
    required this.chapitreId,
    required this.questions,
    this.portee = Portee.chapitre,
  });

  @override
  State<EcranTest> createState() => _EcranTestState();
}

class _EcranTestState extends State<EcranTest> {
  late _Phase _phase;
  late final List<Notion> _notions;
  final String _seanceId = nouvelId();
  SeanceDeTest? _seance;

  // Feuille blanche
  int _minutes = 10;
  final Stopwatch _chronoFeuille = Stopwatch();
  Timer? _tic;
  final Set<String> _ecrites = {};

  // Questions
  bool _reponseVisible = false;
  Resultat? _resultatEnAttente; // faux ou à moitié, en attente de la cause
  final Stopwatch _chrono = Stopwatch();
  Duration? _duree;
  int _dejaEnregistres = 0;

  @override
  void initState() {
    super.initState();
    final ids = widget.questions.map((q) => q.notionId).toSet();
    _notions = [
      for (final n in widget.stockage.donnees.notionsDe(widget.chapitreId))
        if (ids.contains(n.id)) n,
    ];
    if (_notions.isEmpty || widget.portee == Portee.erreurs) {
      _demarrerQuestions({});
    } else {
      _phase = _Phase.choix;
    }
  }

  @override
  void dispose() {
    _tic?.cancel();
    super.dispose();
  }

  SeanceDeTest get s => _seance!;

  void _demarrerQuestions(Set<String> prioritaires) {
    _seance = SeanceDeTest(
      id: _seanceId,
      chapitreId: widget.chapitreId,
      questions: widget.questions,
      notionsPrioritaires: prioritaires,
      portee: widget.portee,
    );
    _phase = _Phase.questions;
    _chrono
      ..reset()
      ..start();
  }

  // ---------- Feuille blanche ----------

  void _demarrerFeuille() {
    setState(() => _phase = _Phase.feuille);
    _chronoFeuille.start();
    _tic = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  void _finirFeuille() {
    _tic?.cancel();
    _chronoFeuille.stop();
    setState(() => _phase = _Phase.grille);
  }

  Future<void> _validerGrille() async {
    final oubliees = [for (final n in _notions) if (!_ecrites.contains(n.id)) n.id];
    final f = FeuilleBlanche(
      id: nouvelId(),
      chapitreId: widget.chapitreId,
      seanceId: _seanceId,
      date: DateTime.now(),
      notionsEcrites: [for (final n in _notions) if (_ecrites.contains(n.id)) n.id],
      notionsOubliees: oubliees,
      dureeMs: _chronoFeuille.elapsedMilliseconds,
    );
    await widget.stockage.changer((d) => d.ajouterFeuille(f));
    setState(() => _demarrerQuestions(oubliees.toSet()));
  }

  // ---------- Questions ----------

  Future<void> _enregistrer() async {
    if (_seance == null) return;
    final nouveaux = s.essais.skip(_dejaEnregistres).toList();
    if (nouveaux.isEmpty) return;
    _dejaEnregistres = s.essais.length;
    await widget.stockage.changer((d) => d.ajouterEssais(nouveaux));
  }

  void _choisir(Resultat r) {
    if (r == Resultat.juste) {
      _repondre(r, null);
    } else {
      setState(() => _resultatEnAttente = r);
    }
  }

  void _repondre(Resultat r, CauseErreur? cause) {
    setState(() {
      s.repondre(r, duree: _duree, cause: cause);
      _reponseVisible = false;
      _resultatEnAttente = null;
      _duree = null;
      _chrono
        ..reset()
        ..start();
    });
    // Chaque réponse est enregistrée tout de suite : rien n'est perdu
    // si l'appli se ferme en plein test.
    _enregistrer();
  }

  Future<void> _quitter() async {
    final premierPassageEnCours =
        _seance != null && !s.enReprise && !s.passageFini && s.essais.isNotEmpty;
    if (premierPassageEnCours) {
      final arreter = await confirmer(
        context,
        'Arrêter le test ?',
        'Tu n\'as pas fini le premier passage. Tes réponses restent dans l\'historique, '
            'mais ce test ne comptera pas pour la note ni pour les couleurs.',
        bouton: 'Arrêter',
      );
      if (!arreter) return;
    }
    await _enregistrer();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final titre = switch (_phase) {
      _Phase.choix || _Phase.feuille || _Phase.grille => 'Feuille blanche',
      _Phase.questions => s.enReprise ? 'Reprise ${s.passage - 1}' : 'Test cours caché',
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _quitter();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(titre),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: _quitter),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: switch (_phase) {
              _Phase.choix => _choix(context),
              _Phase.feuille => _feuille(context),
              _Phase.grille => _grille(context),
              _Phase.questions => s.passageFini ? _fin(context) : _question(context),
            },
          ),
        ),
      ),
    );
  }

  Widget _grandBouton(String texte, VoidCallback? action, {bool principal = true}) => principal
      ? FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          child: Text(texte))
      : OutlinedButton(
          onPressed: action,
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          child: Text(texte));

  Widget _choix(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Commence par une feuille blanche', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        const Text('Sur ta feuille, écris tout ce que tu sais du chapitre, sans rien regarder. '
            'Ensuite tu cocheras les notions que tu as écrites : celles que tu as oubliées '
            'passeront en premier dans les questions.'),
        const SizedBox(height: 8),
        Text('Pourquoi : sans aucune question pour t\'aider, tu vois vraiment ce que tu as oublié.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        const Text('Durée :'),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 5, label: Text('5 min')),
            ButtonSegment(value: 10, label: Text('10 min')),
            ButtonSegment(value: 15, label: Text('15 min')),
          ],
          selected: {_minutes},
          onSelectionChanged: (v) => setState(() => _minutes = v.first),
        ),
        const Spacer(),
        _grandBouton('Passer : directement les questions',
            () => setState(() => _demarrerQuestions({})),
            principal: false),
        const SizedBox(height: 8),
        _grandBouton('Commencer la feuille blanche', _demarrerFeuille),
      ],
    );
  }

  Widget _feuille(BuildContext context) {
    final theme = Theme.of(context);
    final total = Duration(minutes: _minutes);
    final reste = total - _chronoFeuille.elapsed;
    final fini = reste <= Duration.zero;
    String mmss(Duration d) =>
        '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(
            value: (_chronoFeuille.elapsedMilliseconds / total.inMilliseconds).clamp(0, 1)),
        const Spacer(),
        Text(fini ? 'Temps écoulé' : mmss(reste),
            textAlign: TextAlign.center, style: theme.textTheme.displayMedium),
        const SizedBox(height: 16),
        Text(
          fini
              ? 'Finis ta phrase, puis passe à la liste des notions.'
              : 'Écris tout ce que tu sais du chapitre : définitions, dates, exemples, schémas.',
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        _grandBouton(fini ? 'Voir la liste des notions' : 'J\'ai fini', _finirFeuille),
      ],
    );
  }

  Widget _grille(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Qu\'as-tu écrit ?', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Coche seulement les notions que tu as vraiment écrites, même en partie. '
            'Pas celles que tu « connais ».'),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(children: [
            for (final n in _notions)
              CheckboxListTile(
                value: _ecrites.contains(n.id),
                title: Text(n.titre),
                onChanged: (v) => setState(() => v! ? _ecrites.add(n.id) : _ecrites.remove(n.id)),
              ),
          ]),
        ),
        Text('${_ecrites.length} sur ${_notions.length} notions écrites',
            textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        _grandBouton('Passer aux questions', _validerGrille),
      ],
    );
  }

  Widget _question(BuildContext context) {
    final q = s.questionActuelle;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(value: (s.rang - 1) / s.nombreDansCePassage),
        const SizedBox(height: 8),
        Text('Question ${s.rang} sur ${s.nombreDansCePassage}', style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(q.enonce, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 32),
                if (!_reponseVisible)
                  Text('Écris ta réponse sur ta feuille, puis regarde la correction.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor))
                else
                  Card(
                    color: theme.colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(q.reponse, style: theme.textTheme.titleMedium),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!_reponseVisible)
          _grandBouton('Voir la correction', () {
            setState(() {
              _duree = _chrono.elapsed;
              _reponseVisible = true;
            });
          })
        else if (_resultatEnAttente == null)
          ..._boutonsResultat()
        else
          ..._boutonsCause(),
      ],
    );
  }

  /// Les trois boutons empilés, « Faux » en bas, sous le pouce : quand on
  /// hésite, le geste le plus facile est le plus sévère (on se juge souvent
  /// trop bien). Tous de la même taille, pour ne pousser vers aucun.
  List<Widget> _boutonsResultat() => [
        const Text('Compare avec ta feuille. Tu avais :', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        _bouton('Juste', Colors.green, Resultat.juste),
        const SizedBox(height: 8),
        _bouton('À moitié', Colors.orange, Resultat.moitie),
        const SizedBox(height: 8),
        _bouton('Faux', Colors.red, Resultat.faux),
      ];

  Widget _bouton(String texte, Color couleur, Resultat r) => OutlinedButton(
        onPressed: () => _choisir(r),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: couleur,
          side: BorderSide(color: couleur, width: 2),
        ),
        child: Text(texte, style: const TextStyle(fontWeight: FontWeight.bold)),
      );

  List<Widget> _boutonsCause() => [
        const Text('Pourquoi ?', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in CauseErreur.values)
              ActionChip(label: Text(c.libelle), onPressed: () => _repondre(_resultatEnAttente!, c)),
          ],
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _repondre(_resultatEnAttente!, null),
          child: const Text('Je ne sais pas'),
        ),
      ];

  Widget _fin(BuildContext context) {
    final theme = Theme.of(context);
    final note = s.notePremierPassage!;
    final donnees = widget.stockage.donnees;
    final chapitre = donnees.chapitre(s.chapitreId);
    final matiere = donnees.matiere(chapitre?.matiereId ?? '');
    final objectif = matiere?.objectif ?? 10;
    final limite = matiere?.limiteRouge ?? 10;
    final aReprendre = s.aReprendre.length;
    final notionsFaibles = [
      for (final e in s.notesDesNotions.entries)
        if (e.key != null && e.value < objectif) (donnees.notion(e.key!)?.titre ?? '?', e.value),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final causes = s.causes;
    return ListView(
      children: [
        const SizedBox(height: 16),
        Text('Premier passage', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Pastille(couleurPour(note, objectif, limiteRouge: limite)),
          const SizedBox(width: 12),
          Text(texteNote(note), style: theme.textTheme.displayMedium),
        ]),
        const SizedBox(height: 8),
        Text('C\'est cette note qui compte : elle mesure ce que tu sais vraiment, '
            'avant d\'avoir vu les corrections.',
            textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        if (notionsFaibles.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Notions sous ton objectif :', style: theme.textTheme.titleSmall),
          for (final (titre, n) in notionsFaibles)
            Row(children: [
              Pastille(couleurPour(n, objectif, limiteRouge: limite), taille: 12),
              const SizedBox(width: 8),
              Expanded(child: Text(titre)),
              Text(texteNote(n)),
            ]),
        ],
        if (causes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Tes erreurs :', style: theme.textTheme.titleSmall),
          Text(causes.entries.map((e) => '${e.key.libelle} × ${e.value}').join(' · ')),
        ],
        const SizedBox(height: 24),
        if (aReprendre > 0)
          Text(
            s.enReprise
                ? 'Encore $aReprendre question(s) pas juste(s) dans cette reprise.'
                : '$aReprendre question(s) à reprendre.',
            textAlign: TextAlign.center,
          )
        else
          Text(s.enReprise ? 'Tout est juste maintenant. Bravo.' : 'Tout juste du premier coup !',
              textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 24),
        if (aReprendre > 0) ...[
          _grandBouton('Reprendre les $aReprendre erreur(s)', () {
            setState(() {
              s.lancerReprise();
              _chrono
                ..reset()
                ..start();
            });
          }),
          const SizedBox(height: 8),
        ],
        _grandBouton('Terminer', _quitter, principal: false),
      ],
    );
  }
}
