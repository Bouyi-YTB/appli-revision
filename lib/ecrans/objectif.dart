import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'outils.dart';

/// Nouvel objectif, ou modifier un objectif (titre, pourquoi, importance).
class EcranObjectif extends StatefulWidget {
  final Stockage stockage;
  final String? objectifId;
  const EcranObjectif({super.key, required this.stockage, this.objectifId});

  @override
  State<EcranObjectif> createState() => _EcranObjectifState();
}

class _EcranObjectifState extends State<EcranObjectif> {
  final _titre = TextEditingController();
  final _pourquoi = TextEditingController();
  var _importance = Importance.important;

  Objectif? get _objectif =>
      widget.objectifId == null ? null : widget.stockage.donnees.objectif(widget.objectifId!);

  @override
  void initState() {
    super.initState();
    final o = _objectif;
    if (o != null) {
      _titre.text = o.titre;
      _pourquoi.text = o.pourquoi ?? '';
      _importance = o.importance;
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _pourquoi.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final titre = _titre.text.trim();
    if (titre.isEmpty) {
      message(context, "Écris l'objectif.");
      return;
    }
    final pourquoi = _pourquoi.text.trim().isEmpty ? null : _pourquoi.text.trim();
    await widget.stockage.changer((d) {
      final o = _objectif;
      if (o == null) {
        d.ajouterObjectif(titre, pourquoi: pourquoi, importance: _importance);
      } else {
        o
          ..titre = titre
          ..pourquoi = pourquoi
          ..importance = _importance;
      }
    });
    if (mounted) Navigator.pop(context);
  }

  Future<void> _supprimer() async {
    final o = _objectif!;
    final ok = await confirmer(context, 'Supprimer « ${o.titre} » ?',
        'Les bilans passés le gardent. Pour seulement le mettre en pause, choisis « Arrêter ».');
    if (!ok) return;
    await widget.stockage.changer((d) => d.supprimerObjectif(o.id));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final o = _objectif;
    final gris = TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        title: Text(o == null ? 'Nouvel objectif' : 'Objectif'),
        actions: [
          if (o != null)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'arreter') {
                  await widget.stockage.changer((_) => o.actif = !o.actif);
                  if (context.mounted) Navigator.pop(context);
                } else {
                  await _supprimer();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'arreter', child: Text(o.actif ? 'Arrêter' : 'Reprendre')),
                const PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titre,
            autofocus: o == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Objectif', hintText: 'ex. Ne pas scroller'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pourquoi,
            textCapitalization: TextCapitalization.sentences,
            maxLines: null,
            decoration: const InputDecoration(labelText: 'Pourquoi ? (facultatif)'),
          ),
          const SizedBox(height: 20),
          Text('Importance', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final i in Importance.values.reversed)
                ChoiceChip(
                  label: Text(i.libelle),
                  selected: _importance == i,
                  onSelected: (_) => setState(() => _importance = i),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(switch (_importance) {
            Importance.principal => 'Compte 3 fois dans la note.',
            Importance.important => 'Compte 2 fois dans la note.',
            Importance.secondaire => 'Compte 1 fois dans la note.',
            Importance.bonus => 'Ajoute seulement des points.',
          }, style: gris),
          const SizedBox(height: 24),
          FilledButton(onPressed: _enregistrer, child: const Text('Enregistrer')),
        ],
      ),
    );
  }
}
