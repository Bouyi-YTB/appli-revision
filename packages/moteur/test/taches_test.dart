import 'package:moteur/moteur.dart';
import 'package:test/test.dart';

void main() {
  final lundi = DateTime(2026, 12, 14);
  final mardi = DateTime(2026, 12, 15);
  final mercredi = DateTime(2026, 12, 16);

  Tache t(String titre,
          {Niveau niveau = Niveau.siTemps,
          int duree = 15,
          List<String> lieux = const [],
          DateTime? echeance,
          List<int> rep = const []}) =>
      Tache(
          id: titre,
          titre: titre,
          niveau: niveau,
          dureeMin: duree,
          lieux: [...lieux],
          echeance: echeance ?? lundi,
          jours: rep);

  test('valeurs par défaut : si j\'ai le temps, 15 min, partout, jamais', () {
    final x = nouvelleTache('  DM  ', echeance: DateTime(2026, 12, 14, 17, 30));
    expect(x.titre, 'DM');
    expect(x.niveau, Niveau.siTemps);
    expect(x.dureeMin, 15);
    expect(x.lieux, isEmpty); // n'importe où
    expect(x.jours, isEmpty);
    expect(x.echeance, lundi); // l'heure est retirée
  });

  test('filtre lieu : tes lieux, plusieurs par tâche, rien = n\'importe où', () {
    final partout = t('a'), maison = t('b', lieux: ['maison']), deux = t('c', lieux: ['maison', 'cdi']);
    expect([partout, maison, deux].map((x) => x.faisable('cdi', null)), [true, false, true]);
    expect([partout, maison, deux].map((x) => x.faisable('maison', null)), [true, true, true]);
    expect([partout, maison, deux].map((x) => x.faisable('bus', null)), [true, false, false]);
    expect([partout, maison, deux].map((x) => x.faisable(null, null)), [true, true, true]);
  });

  test('le lieu choisi s\'efface la nuit', () {
    final r = Reglages()..choisirLieu('lycee', DateTime(2026, 12, 14, 8));
    expect(r.lieuDuJour(DateTime(2026, 12, 14, 23, 59)), 'lycee');
    expect(r.lieuDuJour(DateTime(2026, 12, 15, 0, 1)), isNull);
  });

  test('lieux : par défaut Maison et Lycée ; supprimer un lieu le retire des tâches', () {
    final d = Donnees();
    expect(d.lieux.map((l) => l.nom), ['Maison', 'Lycée']);
    final cdi = d.ajouterLieu(' CDI ');
    final x = t('DM', lieux: ['maison', cdi.id]);
    d.ajouterTache(x);
    d.reglages.choisirLieu(cdi.id, DateTime.now());
    d.supprimerLieu(cdi.id);
    expect(x.lieux, ['maison']);
    expect(d.reglages.filtreLieu, isNull);
  });

  test('ancien lieu converti : devant l\'ordi = Maison + ordinateur', () {
    Map<String, dynamic> ancienne(String lieu) => {
          'id': lieu, 'titre': lieu, 'niveau': 'minimum', 'dureeMin': 5, 'lieu': lieu,
          'echeance': lundi.toIso8601String(), 'creeLe': lundi.toIso8601String(),
        };
    expect(Tache.depuisJson(ancienne('partout')).lieux, isEmpty);
    expect(Tache.depuisJson(ancienne('chezMoi')).lieux, ['maison']);
    final ordi = Tache.depuisJson(ancienne('avecOrdi'));
    expect(ordi.lieux, ['maison']);
    expect(ordi.ilFaut, ['ordinateur']);
  });

  test('filtre temps et raison affichée', () {
    final long = t('exposé', duree: 60, lieux: ['maison']);
    expect(long.faisable(null, 30), isFalse);
    expect(long.faisable(null, 60), isTrue);
    expect(long.raisonPasFaisable('lycee', 30, noms: {'maison': 'Maison'}),
        'Seulement : Maison · trop long (1 h)');
    expect(long.raisonPasFaisable(null, null), isNull);
    expect(texteDuree(120), '2 h');
    expect(texteDuree(75), '1 h 15');
    expect(texteDuree(25), '25 min');
    expect(paliersMinutes[indexPalier(33)], 30);
    expect(paliersMinutes[indexPalier(1000)], 240);
  });

  test('journée : blocs, ordre par échéance, minimum fini', () {
    final dm = t('DM', niveau: Niveau.minimum, echeance: mardi);
    final poubelles = t('Poubelles', niveau: Niveau.minimum, echeance: lundi);
    final lecture = t('Lecture');
    final ordi = t('Exposé', niveau: Niveau.minimum, lieux: ['maison']);
    var j = journee([dm, poubelles, lecture, ordi], lundi, ou: 'lycee');
    expect(j.minimum.map((x) => x.titre), ['Poubelles', 'DM']);
    expect(j.siTemps.map((x) => x.titre), ['Lecture']);
    expect(j.pasFaisable.map((x) => x.titre), ['Exposé']);
    expect(j.minimumFini, isFalse);

    dm.cocher(lundi, true);
    poubelles.cocher(lundi, true);
    j = journee([dm, poubelles, lecture, ordi], lundi, ou: 'lycee');
    expect(j.faites.length, 2);
    // L'exposé (minimum) n'est pas faisable ici, mais pas fait non plus.
    expect(j.minimumFini, isFalse);
    ordi.cocher(lundi, true);
    expect(journee([dm, poubelles, lecture, ordi], lundi).minimumFini, isTrue);

    // Le lendemain, les tâches faites hier ne s'affichent plus du tout.
    final demain = journee([dm, poubelles, lecture, ordi], mardi);
    expect(demain.faites, isEmpty);
    expect(demain.siTemps.map((x) => x.titre), ['Lecture']);
  });

  test('décocher remet la tâche dans sa liste', () {
    final x = t('DM', niveau: Niveau.minimum);
    x.cocher(lundi, true);
    x.cocher(lundi, false);
    expect(journee([x], lundi).minimum, [x]);
  });

  test('répétition : chaque jour et chaque semaine', () {
    final chaqueJour = t('Vocabulaire', rep: [1, 2, 3, 4, 5, 6, 7], echeance: mardi);
    expect(chaqueJour.texteRepetition, 'chaque jour');
    expect(chaqueJour.concerne(lundi), isFalse); // pas avant le premier jour
    expect(chaqueJour.concerne(mercredi), isTrue);
    chaqueJour.cocher(mardi, true);
    expect(chaqueJour.faiteLe(mardi), isTrue);
    expect(chaqueJour.faiteLe(mercredi), isFalse); // à refaire le lendemain

    final mardis = t('Poubelles', rep: [2], echeance: mardi);
    expect(mardis.texteRepetition, 'chaque mardi');
    expect(t('x', rep: [5, 1, 3, 1]).jours, [1, 3, 5]); // triés, sans doublon
    expect(t('x', rep: [1, 3, 5]).texteRepetition, 'lun., mer., ven.');
    expect(mardis.concerne(mardi), isTrue);
    expect(mardis.concerne(mercredi), isFalse);
    expect(mardis.concerne(mardi.add(const Duration(days: 7))), isTrue);
  });

  test('il faut : choix déjà utilisés, du plus fréquent au moins fréquent', () {
    final d = Donnees();
    d.ajouterTache(t('a')..ilFaut.addAll(['ordinateur', 'Léo']));
    d.ajouterTache(t('b')..ilFaut.add('ordinateur'));
    expect(d.choixIlFaut(), ['ordinateur', 'Léo']);
  });

  test('sauvegarde : tâches et réglages gardés, version 3 lue sans tâches', () {
    final d = Donnees();
    final m = d.ajouterMatiere('Histoire');
    final c = d.ajouterChapitre(m.id, 'Croisades');
    final x = t('Réviser', niveau: Niveau.minimum, duree: 30, lieux: ['maison'], rep: [1, 4])
      ..ilFaut.add('cahier d\'histoire')
      ..chapitreId = c.id
      ..groupe = 'g1';
    x.cocher(lundi, true);
    d.ajouterTache(x);
    d.reglages
      ..optionsTache = 'A'
      ..filtreLieu = 'maison'
      ..filtreLieuLe = lundi
      ..filtreMinutes = 30;
    final d2 = Donnees.depuisTexte(d.versTexte());
    final y = d2.taches.single;
    expect(y.versJson(), x.versJson());
    expect(d2.reglages.optionsTache, 'A');
    expect(d2.reglages.lieuDuJour(lundi), 'maison');
    expect(d2.lieux.map((l) => l.nom), ['Maison', 'Lycée']);
    expect(d2.reglages.filtreMinutes, 30);

    // Ancien format (version 5) : « chaqueSemaine » = le jour de l'échéance.
    final v5 = Tache.depuisJson({
      'id': 'p', 'titre': 'Poubelles', 'niveau': 'minimum', 'dureeMin': 5, 'lieu': 'partout',
      'echeance': mardi.toIso8601String(), 'repetition': 'chaqueSemaine', 'creeLe': lundi.toIso8601String(),
    });
    expect(v5.jours, [2]);

    final v3 = '{"format":"appli-revision","version":3,"matieres":[]}';
    final d3 = Donnees.depuisTexte(v3);
    expect(d3.taches, isEmpty);
    expect(d3.reglages.optionsTache, 'B');
  });

  test('supprimer un chapitre détache les tâches liées', () {
    final d = Donnees();
    final m = d.ajouterMatiere('Histoire');
    final c = d.ajouterChapitre(m.id, 'Croisades');
    d.ajouterTache(t('Réviser')..chapitreId = c.id);
    d.supprimerChapitre(c.id);
    expect(d.taches.single.chapitreId, isNull);
  });

  group('liens d\'une tâche', () {
    late Donnees d;
    late Chapitre c;
    late Notion n1, n2;
    late Question q1, q2, q3;
    setUp(() {
      d = Donnees();
      final m = d.ajouterMatiere('Histoire', objectif: 14);
      c = d.ajouterChapitre(m.id, 'Croisades');
      n1 = d.ajouterNotion(c.id, 'Appel de 1095');
      n2 = d.ajouterNotion(c.id, 'Reconquista');
      q1 = d.ajouterQuestion(c.id, 'Qui ?', 'Urbain II', notionId: n1.id);
      q2 = d.ajouterQuestion(c.id, 'Où ?', 'Clermont', notionId: n1.id);
      q3 = d.ajouterQuestion(c.id, 'Fin ?', '1492', notionId: n2.id);
    });

    void passer(Portee portee, List<Question> qs, Map<String, Resultat> r, DateTime date) {
      final s = SeanceDeTest(chapitreId: c.id, questions: qs, portee: portee, debut: date);
      while (!s.passageFini) {
        s.repondre(r[s.questionActuelle.id]!, date: date);
      }
      d.ajouterEssais(s.essais);
    }

    test('un test sur des notions choisies ne change pas la note du chapitre', () {
      passer(Portee.chapitre, [q1, q2, q3],
          {q1.id: Resultat.juste, q2.id: Resultat.faux, q3.id: Resultat.juste}, lundi);
      expect(d.derniereNote(c.id), 15); // (10 + 20) / 2
      passer(Portee.notions, [q1, q2], {q1.id: Resultat.juste, q2.id: Resultat.juste}, mardi);
      expect(d.derniereNote(c.id), 15); // inchangée
      expect(d.derniereNoteNotion(n1.id), 20); // la notion, elle, est à jour
      expect(d.seancesDe(c.id).last.portee, Portee.notions);
    });

    test('mes erreurs : questions ratées au dernier test, qui ne comptent pour aucune note', () {
      passer(Portee.chapitre, [q1, q2, q3],
          {q1.id: Resultat.moitie, q2.id: Resultat.juste, q3.id: Resultat.faux}, lundi);
      expect(d.questionsRatees(c.id).map((q) => q.enonce), ['Qui ?', 'Fin ?']);
      final noteNotion = d.derniereNoteNotion(n1.id);
      passer(Portee.erreurs, d.questionsRatees(c.id),
          {q1.id: Resultat.juste, q3.id: Resultat.juste}, mardi);
      expect(d.derniereNoteNotion(n1.id), noteNotion);
      expect(d.derniereNote(c.id), closeTo((13.5 + 0) / 2, 0.01));
      expect(d.questionsRatees(c.id), isEmpty); // tout est juste à la reprise
    });

    test('test fini depuis un moment donné (pour cocher la tâche toute seule)', () {
      expect(d.testFiniDepuis(c.id, lundi), isFalse);
      passer(Portee.chapitre, [q1, q2, q3],
          {q1.id: Resultat.juste, q2.id: Resultat.juste, q3.id: Resultat.juste}, mardi);
      expect(d.testFiniDepuis(c.id, lundi), isTrue);
      expect(d.testFiniDepuis(c.id, mercredi), isFalse);
    });

    test('sauvegarde et suppressions : notions, contrôle, lien', () {
      final ctrl = d.ajouterControle(c.matiereId, mercredi, [c.id]);
      final x = Tache(id: 'x', titre: 'Réviser', echeance: lundi)
        ..chapitreId = c.id
        ..notionIds.addAll([n1.id, n2.id])
        ..seulementErreurs = true
        ..controleId = ctrl.id
        ..lien = 'https://exemple.fr/cours.pdf';
      d.ajouterTache(x);
      final y = Donnees.depuisTexte(d.versTexte()).taches.single;
      expect(y.versJson(), x.versJson());

      d.supprimerNotion(n1.id);
      expect(x.notionIds, [n2.id]);
      d.supprimerControle(ctrl.id);
      expect(x.controleId, isNull);
      d.supprimerChapitre(c.id);
      expect(x.chapitreId, isNull);
      expect(x.notionIds, isEmpty);
      expect(x.seulementErreurs, isFalse);
    });
  });
}
