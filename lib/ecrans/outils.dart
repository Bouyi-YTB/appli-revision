import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

/// Couleur affichée pour chaque état d'un chapitre.
Color couleurAffichee(Couleur c) => switch (c) {
      Couleur.gris => Colors.grey,
      Couleur.rouge => Colors.red,
      Couleur.orange => Colors.orange,
      Couleur.vert => Colors.green,
    };

String texteNote(double? n) {
  if (n == null) return 'jamais testé';
  final arrondi = (n * 10).round() / 10;
  final s = arrondi == arrondi.roundToDouble()
      ? arrondi.toStringAsFixed(0)
      : arrondi.toStringAsFixed(1).replaceAll('.', ',');
  return '$s/20';
}

String texteDate(DateTime d) {
  String deux(int x) => x.toString().padLeft(2, '0');
  return '${deux(d.day)}/${deux(d.month)}/${d.year}';
}

String texteDateCourte(DateTime d) {
  const jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
  const mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
  return '${jours[d.weekday - 1]} ${d.day} ${mois[d.month - 1]}';
}

/// « dans 3 jours », « demain », « aujourd'hui », « il y a 2 jours ».
String texteDans(DateTime d) {
  final auj = DateTime.now();
  final n = DateTime(d.year, d.month, d.day).difference(DateTime(auj.year, auj.month, auj.day)).inDays;
  if (n == 0) return "aujourd'hui";
  if (n == 1) return 'demain';
  if (n > 1) return 'dans $n jours';
  if (n == -1) return 'hier';
  return 'il y a ${-n} jours';
}

String texteNombre(double x) =>
    x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toString().replaceAll('.', ',');

double? lireNombre(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

/// Petite fenêtre avec un ou plusieurs champs. Renvoie les textes, ou null si annulé.
Future<List<String>?> demanderTextes(
  BuildContext context, {
  required String titre,
  required List<String> libelles,
  List<String>? valeurs,
  List<bool>? multiligne,
  List<TextInputType>? claviers,
  String bouton = 'Enregistrer',
}) {
  final ctrls = [
    for (var i = 0; i < libelles.length; i++)
      TextEditingController(text: valeurs != null ? valeurs[i] : ''),
  ];
  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < libelles.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: ctrls[i],
                  autofocus: i == 0,
                  keyboardType: claviers?[i] ??
                      ((multiligne?[i] ?? false) ? TextInputType.multiline : TextInputType.text),
                  minLines: (multiligne?[i] ?? false) ? 2 : 1,
                  maxLines: (multiligne?[i] ?? false) ? 8 : 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                      labelText: libelles[i], border: const OutlineInputBorder()),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctrls.map((c) => c.text.trim()).toList()),
          child: Text(bouton),
        ),
      ],
    ),
  );
}

Future<bool> confirmer(BuildContext context, String titre, String texte,
    {String bouton = 'Supprimer'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: Text(texte),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(bouton)),
      ],
    ),
  );
  return r ?? false;
}

void message(BuildContext context, String texte) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));

/// Pastille de couleur d'un chapitre.
class Pastille extends StatelessWidget {
  final Couleur couleur;
  final double taille;
  const Pastille(this.couleur, {super.key, this.taille = 16});

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(color: couleurAffichee(couleur), shape: BoxShape.circle),
      );
}
