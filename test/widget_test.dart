import 'package:appli_revision/ecrans/accueil.dart';
import 'package:appli_revision/ecrans/chapitre.dart';
import 'package:appli_revision/stockage/stockage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moteur/moteur.dart';

/// Stockage qui n'écrit rien sur le disque, pour les tests.
class StockageMemoire extends Stockage {
  @override
  Future<void> changer(void Function(Donnees d) modif) async {
    modif(donnees);
    notifyListeners();
  }
}

void main() {
  testWidgets('accueil vide puis matière affichée', (tester) async {
    final st = StockageMemoire();
    await tester.pumpWidget(MaterialApp(home: EcranAccueil(stockage: st)));
    expect(find.textContaining('Ajoute ta première matière'), findsOneWidget);
    st.donnees.ajouterMatiere('Histoire', objectif: 15);
    st.notifyListeners();
    await tester.pump();
    expect(find.text('Histoire'), findsOneWidget);
    expect(find.textContaining('Objectif 15/20'), findsOneWidget);
  });

  testWidgets('test cours caché complet, avec une reprise', (tester) async {
    final st = StockageMemoire();
    final m = st.donnees.ajouterMatiere('Histoire', objectif: 15);
    final c = st.donnees.ajouterChapitre(m.id, 'Méditerranée');
    st.donnees.ajouterQuestion(c.id, 'Date du schisme ?', '1054');
    st.donnees.ajouterQuestion(c.id, 'Tolède reprise en ?', '1085');

    await tester.pumpWidget(MaterialApp(home: EcranChapitre(stockage: st, chapitreId: c.id)));
    await tester.tap(find.textContaining('Test cours caché'));
    await tester.pumpAndSettle();

    // Premier passage : une juste, une fausse.
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Juste'));
    await tester.pump();
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Faux'));
    await tester.pumpAndSettle();

    expect(find.text('10/20'), findsOneWidget);
    expect(st.donnees.essais.length, 2); // enregistré dès la fin du passage

    await tester.tap(find.textContaining('Reprendre les 1'));
    await tester.pump();
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Juste'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tout est juste maintenant'), findsOneWidget);
    expect(find.text('10/20'), findsOneWidget); // la reprise ne change pas la note

    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(st.donnees.essais.length, 3);
    expect(find.textContaining('Dernier test : 10/20'), findsOneWidget);
  });

  testWidgets('coller une fiche crée les notions et range les questions', (tester) async {
    final st = StockageMemoire();
    final m = st.donnees.ajouterMatiere('Histoire', objectif: 15);
    final c = st.donnees.ajouterChapitre(m.id, 'Méditerranée');
    await tester.pumpWidget(MaterialApp(home: EcranChapitre(stockage: st, chapitreId: c.id)));
    await tester.tap(find.text('Coller'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),
        '# Les croisades\nAppel de 1095 ? | Urbain II\n# La Reconquista\nFin ? | 1492\nTolède ? | 1085');
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Les croisades'), findsOneWidget);
    expect(find.text('La Reconquista'), findsOneWidget);
    expect(find.textContaining('Type non choisi · jamais testé · 2 question(s)'), findsOneWidget);
    expect(st.donnees.notionsDe(c.id).length, 2);
  });

  testWidgets('test arrêté en route : gardé, mais ne compte pas', (tester) async {
    final st = StockageMemoire();
    final m = st.donnees.ajouterMatiere('SVT');
    final c = st.donnees.ajouterChapitre(m.id, 'Cellules');
    st.donnees.ajouterQuestion(c.id, 'Q1 ?', 'R1');
    st.donnees.ajouterQuestion(c.id, 'Q2 ?', 'R2');
    await tester.pumpWidget(MaterialApp(home: EcranChapitre(stockage: st, chapitreId: c.id)));
    await tester.tap(find.textContaining('Test cours caché'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Faux'));
    await tester.pump();
    expect(st.donnees.essais.length, 1); // enregistré tout de suite
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arrêter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('test arrêté (ne compte pas)'), findsOneWidget);
    expect(find.textContaining('Dernier test : jamais testé'), findsOneWidget);
  });
}
