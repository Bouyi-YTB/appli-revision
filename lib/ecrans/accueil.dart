import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

import '../stockage/stockage.dart';
import 'maj.dart';
import 'matiere.dart';
import 'outils.dart';

class EcranAccueil extends StatelessWidget {
  final Stockage stockage;
  const EcranAccueil({super.key, required this.stockage});

  Future<void> _ajouterMatiere(BuildContext context) async {
    final r = await demanderTextes(context,
        titre: 'Nouvelle matière',
        libelles: ['Nom (ex. Histoire)', 'Ton objectif sur 20', 'Coefficient'],
        valeurs: ['', '14', '1'],
        claviers: [
          TextInputType.text,
          const TextInputType.numberWithOptions(decimal: true),
          const TextInputType.numberWithOptions(decimal: true),
        ]);
    if (r == null || r[0].isEmpty) return;
    final objectif = lireNombre(r[1]);
    final coef = lireNombre(r[2]);
    if (objectif == null || objectif < 0 || objectif > 20) {
      if (context.mounted) message(context, "L'objectif doit être entre 0 et 20.");
      return;
    }
    if (coef == null || coef <= 0) {
      if (context.mounted) message(context, 'Le coefficient doit être plus grand que 0.');
      return;
    }
    await stockage.changer((d) => d.ajouterMatiere(r[0], objectif: objectif, coefficient: coef));
  }

  Future<void> _importer(BuildContext context) async {
    try {
      final nouvelles = await stockage.lireSauvegarde();
      if (nouvelles == null || !context.mounted) return;
      final ok = await confirmer(
        context,
        'Remplacer tes données ?',
        'La sauvegarde contient ${nouvelles.matieres.length} matière(s), '
            '${nouvelles.questions.length} question(s) et ${nouvelles.essais.length} réponse(s). '
            'Tout ce qui est dans l\'appli maintenant sera remplacé '
            '(une copie est gardée sur le téléphone). Exporte d\'abord si tu veux en être sûr.',
        bouton: 'Remplacer',
      );
      if (ok) {
        await stockage.remplacerPar(nouvelles);
        if (context.mounted) message(context, 'Sauvegarde importée.');
      }
    } on FormatException catch (e) {
      if (context.mounted) message(context, e.message);
    } catch (e) {
      if (context.mounted) message(context, 'Import impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: stockage,
      builder: (context, _) {
        final d = stockage.donnees;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Mes matières'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'exporter') {
                    await stockage.exporter();
                  } else if (v == 'importer') {
                    await _importer(context);
                  } else if (v == 'maj' && context.mounted) {
                    await Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const EcranMiseAJour()));
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'exporter', child: Text('Exporter une sauvegarde')),
                  PopupMenuItem(value: 'importer', child: Text('Importer une sauvegarde')),
                  PopupMenuItem(value: 'maj', child: Text('Mettre à jour l\'appli')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _ajouterMatiere(context),
            icon: const Icon(Icons.add),
            label: const Text('Matière'),
          ),
          body: Column(
            children: [
              if (stockage.erreurChargement != null)
                MaterialBanner(
                  content: Text('Tes données n\'ont pas pu être lues, rien n\'est enregistré '
                      'pour ne pas les écraser. Importe une sauvegarde. (${stockage.erreurChargement})'),
                  actions: [
                    TextButton(onPressed: () => _importer(context), child: const Text('Importer')),
                  ],
                ),
              if (stockage.majDispo != null)
                MaterialBanner(
                  content: Text('Nouvelle version de l\'appli : ${stockage.majDispo!.nom}.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const EcranMiseAJour())),
                      child: const Text('Mettre à jour'),
                    ),
                  ],
                ),
              if (stockage.erreurEcriture != null)
                MaterialBanner(
                  content: Text('Enregistrement impossible sur le téléphone : '
                      'exporte une sauvegarde tout de suite. (${stockage.erreurEcriture})'),
                  actions: [
                    TextButton(onPressed: stockage.exporter, child: const Text('Exporter')),
                  ],
                ),
              if (stockage.erreurChargement == null && stockage.sauvegardeConseillee)
                MaterialBanner(
                  content: Text(d.dernierExport == null
                      ? 'Tu n\'as jamais exporté de sauvegarde. Si tu perds ou changes de téléphone, '
                          'tout serait perdu.'
                      : 'Dernière sauvegarde exportée ${texteDans(d.dernierExport!)}.'),
                  actions: [
                    TextButton(onPressed: stockage.exporter, child: const Text('Exporter')),
                  ],
                ),
              Expanded(
                child: d.matieres.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Ajoute ta première matière avec le bouton en bas.\n\n'
                            'Ensuite : un chapitre, ses questions, et lance un test cours caché.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 96),
                        children: [
                          for (final m in d.matieres) _ligneMatiere(context, d, m),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _ligneMatiere(BuildContext context, Donnees d, Matiere m) {
    final chapitres = d.chapitresDe(m.id).toList();
    final prochain = d.prochainControle(m.id);
    return ListTile(
      title: Text(m.nom),
      subtitle: Text('Objectif ${texteNote(m.objectif)} · coef ${texteNombre(m.coefficient)} · '
          '${chapitres.length} chapitre(s)'
          '${prochain == null ? '' : '\nContrôle ${texteDans(prochain.date)} (${texteDateCourte(prochain.date)})'}'),
      trailing: Wrap(
        spacing: 4,
        children: [for (final c in chapitres) Pastille(d.couleurChapitre(c.id))],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EcranMatiere(stockage: stockage, matiereId: m.id)),
      ),
    );
  }
}
