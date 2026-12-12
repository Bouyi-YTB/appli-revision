import 'package:material_ui/material_ui.dart';

import '../stockage/stockage.dart';
import 'maj.dart';
import 'outils.dart';

/// Choisit une sauvegarde et remplace les données après confirmation.
Future<void> importerSauvegarde(BuildContext context, Stockage stockage) async {
  try {
    final nouvelles = await stockage.lireSauvegarde();
    if (nouvelles == null || !context.mounted) return;
    final ok = await confirmer(
      context,
      'Remplacer tes données ?',
      'La sauvegarde contient ${nouvelles.matieres.length} matière(s), '
          '${nouvelles.questions.length} question(s), ${nouvelles.taches.length} tâche(s) '
          'et ${nouvelles.essais.length} réponse(s). '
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

/// Menu ⋮ commun : exporter, importer, mettre à jour.
class MenuSauvegarde extends StatelessWidget {
  final Stockage stockage;
  const MenuSauvegarde({super.key, required this.stockage});

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        onSelected: (v) async {
          if (v == 'exporter') {
            await stockage.exporter();
          } else if (v == 'importer') {
            await importerSauvegarde(context, stockage);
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
      );
}

/// Bandeaux d'alerte : données illisibles, mise à jour, écriture
/// impossible, sauvegarde conseillée.
class Bandeaux extends StatelessWidget {
  final Stockage stockage;
  const Bandeaux({super.key, required this.stockage});

  @override
  Widget build(BuildContext context) {
    final d = stockage.donnees;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (stockage.erreurChargement != null)
          MaterialBanner(
            content: Text('Tes données n\'ont pas pu être lues, rien n\'est enregistré '
                'pour ne pas les écraser. Importe une sauvegarde. (${stockage.erreurChargement})'),
            actions: [
              TextButton(
                  onPressed: () => importerSauvegarde(context, stockage),
                  child: const Text('Importer')),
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
      ],
    );
  }
}
