import 'package:appli_revision/ecrans/accueil.dart';
import 'package:appli_revision/ecrans/aujourdhui.dart';
import 'package:appli_revision/ecrans/bilan.dart';
import 'package:appli_revision/ecrans/bilan_soir.dart';
import 'package:appli_revision/ecrans/tache.dart';
import 'package:appli_revision/ecrans/ronds_jours.dart';
import 'package:appli_revision/ecrans/principal.dart';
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
    await tester.pump();
    await tester.tap(find.text('Je ne sais pas'));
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
    expect(find.textContaining('jamais testé · 2 question(s)'), findsOneWidget);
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
    await tester.tap(find.text('Confusion'));
    await tester.pump();
    expect(st.donnees.essais.length, 1); // enregistré tout de suite
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arrêter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('test arrêté (ne compte pas)'), findsOneWidget);
    expect(find.textContaining('Dernier test : jamais testé'), findsOneWidget);
  });

  testWidgets('feuille blanche puis notion oubliée en premier, cause de l\'erreur', (tester) async {
    final st = StockageMemoire();
    final m = st.donnees.ajouterMatiere('Histoire', objectif: 15);
    final c = st.donnees.ajouterChapitre(m.id, 'Méditerranée');
    final a = st.donnees.ajouterNotion(c.id, 'Croisades');
    final b = st.donnees.ajouterNotion(c.id, 'Reconquista');
    st.donnees.ajouterQuestion(c.id, 'Appel de 1095 ?', 'Urbain II', notionId: a.id);
    st.donnees.ajouterQuestion(c.id, 'Fin de la Reconquista ?', '1492', notionId: b.id);
    await tester.pumpWidget(MaterialApp(home: EcranChapitre(stockage: st, chapitreId: c.id)));
    await tester.tap(find.textContaining('Test cours caché'));
    await tester.pumpAndSettle();
    expect(find.text('Commence par une feuille blanche'), findsOneWidget);
    await tester.tap(find.text('Commencer la feuille blanche'));
    await tester.pump();
    await tester.tap(find.text("J'ai fini"));
    await tester.pump();
    await tester.tap(find.text('Croisades')); // écrite ; Reconquista oubliée
    await tester.pump();
    await tester.tap(find.text('Passer aux questions'));
    await tester.pumpAndSettle();
    expect(st.donnees.feuillesDe(c.id).single.notionsOubliees, [b.id]);
    // La notion oubliée passe en premier.
    expect(find.text('Fin de la Reconquista ?'), findsOneWidget);
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Faux'));
    await tester.pump();
    expect(find.text('Pourquoi ?'), findsOneWidget);
    await tester.tap(find.text('Oubli'));
    await tester.pump();
    expect(st.donnees.essais.single.cause, CauseErreur.oubli);
  });

  testWidgets('réponses cachées par défaut dans la page du chapitre', (tester) async {
    final st = StockageMemoire();
    final m = st.donnees.ajouterMatiere('SVT');
    final c = st.donnees.ajouterChapitre(m.id, 'Cellules');
    st.donnees.ajouterQuestion(c.id, 'Q ?', 'REPONSE-SECRETE');
    await tester.pumpWidget(MaterialApp(home: EcranChapitre(stockage: st, chapitreId: c.id)));
    await tester.tap(find.text('Sans notion'));
    await tester.pumpAndSettle();
    expect(find.text('Q ?'), findsOneWidget);
    expect(find.text('REPONSE-SECRETE'), findsNothing);
    await tester.tap(find.byIcon(Icons.visibility_off).first);
    await tester.pumpAndSettle();
    expect(find.text('REPONSE-SECRETE'), findsOneWidget);
  });

  final lundi = DateTime(2026, 12, 14);

  testWidgets('ajouter une tâche du minimum, puis la cocher', (tester) async {
    final st = StockageMemoire();
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: lundi)));
    expect(find.text('Rien à faire.'), findsOneWidget);
    // Aucun bloc à dérouler quand il n'y a rien dedans.
    expect(find.byType(ExpansionTile), findsNothing);
    await tester.tap(find.byTooltip('Ajouter une tâche'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Sortir les poubelles');
    await tester.tap(find.text('Minimum du jour'));
    // Curseur tout à gauche : 5 min (premier cran).
    await tester.drag(find.byType(Slider), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(find.text('5 min'), findsWidgets);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final t = st.donnees.taches.single;
    expect(t.niveau, Niveau.minimum);
    expect(t.dureeMin, 5);
    expect(t.lieux, isEmpty); // n'importe où par défaut
    expect(find.text('Sortir les poubelles'), findsOneWidget);
    expect(find.textContaining("5 min · pour aujourd'hui"), findsOneWidget);

    await tester.tap(find.byTooltip("Cocher : c'est fait"));
    await tester.pumpAndSettle();
    expect(t.faiteLe(lundi), isTrue);
    expect(find.text('Fait (1)'), findsOneWidget);
    expect(find.text('Rien à faire : minimum fini.'), findsOneWidget);
  });

  testWidgets('filtre « Où es-tu ? » : au lycée, une tâche de la maison passe en pas possible', (tester) async {
    final st = StockageMemoire();
    st.donnees.ajouterTache(Tache(
        id: 'e', titre: 'Exposé', niveau: Niveau.minimum, lieux: ['maison'], echeance: lundi)
      ..ilFaut.add('Léo'));
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: lundi)));
    expect(find.text('Exposé'), findsOneWidget);
    expect(find.textContaining("Maison · pour aujourd'hui · il te faut : Léo"), findsOneWidget);
    await tester.tap(find.text('Lycée'));
    await tester.pumpAndSettle();
    expect(st.donnees.reglages.lieuDuJour(lundi), 'lycee');
    expect(find.text('Pas possible maintenant (1)'), findsOneWidget);
    expect(find.text('Rien à faire ici.'), findsOneWidget);
    expect(find.text('Exposé'), findsNothing); // replié
    await tester.tap(find.text('Pas possible maintenant (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Seulement : Maison'), findsOneWidget);
  });

  testWidgets('fiche tâche : plusieurs lieux, et un nouveau lieu', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final st = StockageMemoire();
    await tester.pumpWidget(MaterialApp(home: EcranTache(stockage: st, jour: lundi)));
    await tester.enterText(find.byType(TextField).first, 'DM');
    await tester.tap(find.text('Maison'));
    await tester.tap(find.text('Lieu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'CDI');
    await tester.tap(find.text('Ajouter').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final cdi = st.donnees.lieux.last;
    expect(cdi.nom, 'CDI');
    expect(st.donnees.taches.single.lieux, ['maison', cdi.id]);
  });

  testWidgets('curseur « Combien de temps as-tu » : accroche sur les crans', (tester) async {
    final st = StockageMemoire();
    st.donnees.ajouterTache(Tache(id: 'a', titre: 'Court', niveau: Niveau.minimum, dureeMin: 5, echeance: lundi));
    st.donnees.ajouterTache(Tache(id: 'b', titre: 'Long', niveau: Niveau.minimum, dureeMin: 60, echeance: lundi));
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: lundi)));
    expect(find.text('Pas de limite'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(st.donnees.reglages.filtreMinutes, 5);
    expect(find.text('Pas possible maintenant (1)'), findsOneWidget);
    await tester.tap(find.text('Pas possible maintenant (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Trop long (1 h)'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(2000, 0));
    await tester.pumpAndSettle();
    expect(st.donnees.reglages.filtreMinutes, isNull); // tout à droite = filtre enlevé
  });

  testWidgets('ronds des jours : glisser de L à V choisit la semaine', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final st = StockageMemoire();
    await tester.pumpWidget(MaterialApp(home: EcranTache(stockage: st, jour: lundi)));
    await tester.enterText(find.byType(TextField).first, 'Vocabulaire');
    final ronds = find.byType(RondsJours);
    await tester.ensureVisible(ronds);
    await tester.pumpAndSettle();
    final l = tester.getCenter(find.descendant(of: ronds, matching: find.text('L')));
    final v = tester.getCenter(find.descendant(of: ronds, matching: find.text('V')));
    final geste = await tester.startGesture(l);
    for (var i = 1; i <= 10; i++) {
      await geste.moveTo(Offset.lerp(l, v, i / 10)!);
      await tester.pump();
    }
    await geste.up();
    await tester.pump();
    // Un appui sur V l'enlève, un 2e le remet.
    await tester.tap(find.descendant(of: ronds, matching: find.text('V')));
    await tester.pump();
    await tester.tap(find.descendant(of: ronds, matching: find.text('V')));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(st.donnees.taches.single.jours, [1, 2, 3, 4, 5]);
    expect(st.donnees.taches.single.texteRepetition, 'en semaine');
  });

  testWidgets('glisser le doigt passe d\'un onglet à l\'autre', (tester) async {
    final st = StockageMemoire();
    await tester.pumpWidget(MaterialApp(home: EcranPrincipal(stockage: st)));
    expect(find.text("Aujourd'hui"), findsWidgets);
    // Glisser vers la gauche, en bas de l'écran (hors du curseur).
    await tester.fling(find.text('Rien à faire.'), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    final barre = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(barre.selectedIndex, 1);
  });

  testWidgets('versions A et B des options, et morceaux', (tester) async {
    final st = StockageMemoire();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    st.donnees.ajouterTache(Tache(id: 'x', titre: 'Ancienne', echeance: lundi)..ilFaut.add('cahier de maths'));
    await tester.pumpWidget(MaterialApp(home: EcranTache(stockage: st, jour: lundi)));
    // B par défaut : les options se voient sans rien ouvrir.
    expect(find.text('Où ? (rien = partout)'), findsOneWidget);
    expect(find.widgetWithText(ExpansionTile, 'Options'), findsNothing);
    expect(find.text('cahier de maths'), findsOneWidget); // déjà utilisé : proposé

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Options repliées'));
    await tester.pumpAndSettle();
    expect(st.donnees.reglages.optionsTache, 'A');
    expect(find.widgetWithText(ExpansionTile, 'Options'), findsOneWidget);
    expect(find.text('Où ? (rien = partout)'), findsNothing);

    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'DM de maths');
    await tester.tap(find.text('cahier de maths'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Diviser la tâche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diviser la tâche'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Diviser la tâche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diviser la tâche'));
    await tester.pumpAndSettle();
    final champs = find.widgetWithText(TextField, 'ex. exercices 1 et 2');
    await tester.enterText(champs.at(0), 'ex. 1 et 2');
    await tester.enterText(champs.at(1), 'ex. 3');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final nouvelles = st.donnees.taches.where((t) => t.id != 'x').toList();
    expect(nouvelles.map((t) => t.titre), ['DM de maths : ex. 1 et 2', 'DM de maths : ex. 3']);
    expect(nouvelles.every((t) => t.ilFaut.contains('cahier de maths')), isTrue);
    expect(nouvelles[0].groupe, nouvelles[1].groupe);
  });

  testWidgets('« Refaire mes erreurs » puis la tâche se coche toute seule', (tester) async {
    final st = StockageMemoire();
    final d = st.donnees;
    final m = d.ajouterMatiere('Histoire', objectif: 15);
    final c = d.ajouterChapitre(m.id, 'Croisades');
    final n = d.ajouterNotion(c.id, 'Appel de 1095');
    final q1 = d.ajouterQuestion(c.id, 'Qui lance l\'appel ?', 'Urbain II', notionId: n.id);
    final q2 = d.ajouterQuestion(c.id, 'Où ?', 'Clermont', notionId: n.id);
    // Un premier test : q1 fausse, q2 juste.
    final s = SeanceDeTest(chapitreId: c.id, questions: [q1, q2]);
    while (!s.passageFini) {
      s.repondre(s.questionActuelle.id == q1.id ? Resultat.faux : Resultat.juste);
    }
    d.ajouterEssais(s.essais);
    final noteAvant = d.derniereNote(c.id);
    final t = Tache(id: 't', titre: 'Revoir les croisades', niveau: Niveau.minimum, echeance: DateTime.now())
      ..chapitreId = c.id
      ..seulementErreurs = true;
    d.ajouterTache(t);

    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st)));
    await tester.tap(find.text('Mes erreurs : Croisades'));
    await tester.pumpAndSettle();
    // Pas de feuille blanche, une seule question : celle ratée.
    expect(find.text('Qui lance l\'appel ?'), findsOneWidget);
    await tester.tap(find.text('Voir la correction'));
    await tester.pump();
    await tester.tap(find.text('Juste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();

    expect(t.faiteLe(DateTime.now()), isTrue);
    expect(find.textContaining('Revoir les croisades » cochée'), findsOneWidget);
    expect(d.derniereNote(c.id), noteAvant); // les erreurs seules ne changent pas la note
    expect(d.seancesDe(c.id).last.portee, Portee.erreurs);
  });

  testWidgets('minuteur de la durée prévue, puis tâche faite', (tester) async {
    final st = StockageMemoire();
    final t = Tache(id: 't', titre: 'DM de maths', niveau: Niveau.minimum, dureeMin: 30, echeance: lundi);
    st.donnees.ajouterTache(t);
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: lundi)));
    await tester.tap(find.byTooltip('Lancer un minuteur'));
    await tester.pumpAndSettle();
    expect(find.text('Temps restant'), findsOneWidget);
    expect(find.text('Prévu : 30:00'), findsOneWidget);
    await tester.tap(find.text('+ 5 min'));
    await tester.pump();
    expect(find.text('Prévu : 35:00'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('En pause'), findsOneWidget);
    await tester.tap(find.text('Tâche faite'));
    await tester.pumpAndSettle();
    expect(t.faiteLe(lundi), isTrue);
  });

  testWidgets('choisir des notions et un contrôle dans la tâche', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final st = StockageMemoire();
    final d = st.donnees;
    final m = d.ajouterMatiere('Histoire');
    final c = d.ajouterChapitre(m.id, 'Croisades');
    final n = d.ajouterNotion(c.id, 'Appel de 1095');
    d.ajouterNotion(c.id, 'Reconquista');
    final ctrl = d.ajouterControle(m.id, DateTime(2026, 12, 18), [c.id]);
    await tester.pumpWidget(MaterialApp(home: EcranTache(stockage: st, jour: lundi)));
    await tester.enterText(find.byType(TextField).first, 'Réviser');
    await tester.ensureVisible(find.text('Aucun').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aucun').first); // chapitre lié
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histoire · Croisades').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Appel de 1095'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appel de 1095'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Aucun').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aucun').first); // contrôle lié
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Histoire · ven. 18').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'https://…'), 'exemple.fr/cours.pdf');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final t = d.taches.single;
    expect(t.chapitreId, c.id);
    expect(t.notionIds, [n.id]);
    expect(t.controleId, ctrl.id);
    expect(t.echeance, DateTime(2026, 12, 17)); // la veille du contrôle (2a)
    expect(t.lien, 'exemple.fr/cours.pdf');
  });

  testWidgets('bilan du soir : objectif, cause, case, solution, note', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final st = StockageMemoire();
    final mardi = DateTime(2026, 12, 15);
    final o = st.donnees.ajouterObjectif('Ne pas scroller', importance: Importance.principal);
    st.donnees.ajouterTache(nouvelleTache('DM', echeance: mardi)..niveau = Niveau.minimum);
    await tester.pumpWidget(MaterialApp(home: EcranBilanSoir(stockage: st, jour: mardi)));

    // 1. L'objectif : partiellement, une cause, « Que changer demain ? ».
    expect(find.text('Ne pas scroller'), findsOneWidget);
    expect(find.text('Note : 0 sur 20'), findsOneWidget); // minimum pas fait : 0
    await tester.tap(find.text('Partiellement'));
    await tester.pump();
    await tester.tap(find.text('Fatigue'));
    await tester.enterText(find.widgetWithText(TextField, 'Que changer demain ?'), 'Me coucher tôt');
    await tester.pump();
    expect(find.text('Note : 3 sur 20'), findsOneWidget); // 0,6 × 5 + 0,4 × 0
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();

    // 2. Ce qui est fait : cocher le DM ici, ajouter une case à soi.
    expect(find.text('Minimum du jour : 0 sur 1'), findsOneWidget);
    await tester.tap(find.text('DM'));
    await tester.pump();
    expect(find.text('Note : 11 sur 20'), findsOneWidget); // 0,6 × 5 + 0,4 × 20
    await tester.tap(find.text('Case'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Goûter');
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(st.donnees.casesPerso, ['Goûter']);
    expect(st.donnees.bilanDu(mardi)!.casesCochees, ['Goûter']);

    // 3 à 6 : passer.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Suivant'));
      await tester.pumpAndSettle();
    }
    // 7. Ton bilan.
    expect(find.text('Ton bilan'), findsOneWidget);
    expect(find.textContaining('Objectif principal, Ne pas scroller : partiellement. Cause : fatigue.'),
        findsOneWidget);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    final b = st.donnees.bilanDu(mardi)!;
    expect(b.termine, isTrue);
    expect(b.note, 11);
    expect(st.donnees.solutions.single.texte, 'Me coucher tôt');
    expect(st.donnees.solutions.single.objectifId, o.id);
  });

  testWidgets('onglet Bilan : objectifs, historique ; bandeau à 20 h 30', (tester) async {
    final st = StockageMemoire();
    final mardi = DateTime(2026, 12, 15);
    st.donnees.ajouterObjectif('Sport', importance: Importance.secondaire);
    await tester.pumpWidget(MaterialApp(home: EcranBilan(stockage: st, jour: mardi)));
    expect(find.text('Commencer mon bilan'), findsOneWidget);
    expect(find.text('Sport'), findsOneWidget);
    expect(find.text('Secondaire'), findsOneWidget);
    expect(find.text('Aucun bilan terminé.'), findsOneWidget);

    st.donnees.bilan(mardi).reponses.add(ReponseObjectif(
        objectifId: st.donnees.objectifs.single.id,
        titre: 'Sport',
        importance: Importance.secondaire,
        reussite: Reussite.reussi));
    await st.changer((d) => d.terminerBilan(mardi));
    await tester.pump();
    expect(find.text('Ce soir : 20 sur 20'), findsOneWidget);
    expect(find.text('Secondaire · réussi 1 fois sur 1'), findsOneWidget);
    expect(find.text('Objectifs : 1 réussi sur 1'), findsOneWidget);

    // Bandeau sur Aujourd'hui : rien à 20 h, présent à 20 h 30 si pas terminé.
    final mercredi = DateTime(2026, 12, 16);
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: mercredi, heureTest: 20 * 60)));
    expect(find.text("C'est l'heure de ton bilan."), findsNothing);
    expect(find.text('Objectifs : Sport'), findsOneWidget);
    await tester.pumpWidget(
        MaterialApp(home: EcranAujourdhui(stockage: st, jour: mercredi, heureTest: 20 * 60 + 30)));
    expect(find.text("C'est l'heure de ton bilan."), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: EcranAujourdhui(stockage: st, jour: mardi, heureTest: 22 * 60)));
    expect(find.text("C'est l'heure de ton bilan."), findsNothing); // mardi : terminé
  });
}
