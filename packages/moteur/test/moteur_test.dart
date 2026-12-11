import 'dart:math';

import 'package:moteur/moteur.dart';
import 'package:test/test.dart';

void main() {
  late Donnees d;
  late Chapitre chap;

  setUp(() {
    d = Donnees();
    final m = d.ajouterMatiere('Histoire', objectif: 15);
    chap = d.ajouterChapitre(m.id, 'La Méditerranée médiévale');
    d.ajouterQuestion(chap.id, 'Date du schisme ?', '1054');
    d.ajouterQuestion(chap.id, 'Tolède reprise en ?', '1085');
    d.ajouterQuestion(chap.id, 'Appel d\'Urbain II ?', '1095, concile de Clermont');
    d.ajouterQuestion(chap.id, 'Fin de la Reconquista ?', '1492');
  });

  SeanceDeTest seance() =>
      SeanceDeTest(chapitreId: chap.id, questions: d.questionsDe(chap.id), alea: Random(1));

  group('Séance de test', () {
    test('premier passage puis reprises jusqu\'à tout juste', () {
      final s = seance();
      expect(s.nombreDansCePassage, 4);
      expect(s.notePremierPassage, isNull);
      s.repondre(Resultat.juste);
      s.repondre(Resultat.faux);
      s.repondre(Resultat.moitie);
      s.repondre(Resultat.juste);
      expect(s.passageFini, isTrue);
      expect(s.notePremierPassage, 12.5); // 2,5 / 4 × 20
      expect(s.aReprendre.length, 2);

      s.lancerReprise();
      expect(s.passage, 2);
      expect(s.nombreDansCePassage, 2);
      s.repondre(Resultat.juste);
      s.repondre(Resultat.faux);
      expect(s.aReprendre.length, 1);

      s.lancerReprise();
      s.repondre(Resultat.juste);
      expect(s.toutEstJuste, isTrue);
      // La reprise ne change pas la note.
      expect(s.notePremierPassage, 12.5);
      expect(s.essais.length, 7);
    });

    test('refuse un test sans question', () {
      expect(() => SeanceDeTest(chapitreId: chap.id, questions: []), throwsArgumentError);
    });

    test('pas de reprise si tout est juste', () {
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.juste);
      }
      expect(s.toutEstJuste, isTrue);
      expect(s.lancerReprise, throwsStateError);
    });
  });

  group('Bilan et couleurs', () {
    test('couleur selon l\'objectif et la limite de 10/20', () {
      expect(couleurPour(null, 15), Couleur.gris);
      expect(couleurPour(9.9, 15), Couleur.rouge);
      expect(couleurPour(10, 15), Couleur.orange);
      expect(couleurPour(15, 15), Couleur.vert);
    });

    test('la note d\'un chapitre est celle du dernier test, premier passage', () {
      expect(d.couleurChapitre(chap.id), Couleur.gris);

      final s1 = SeanceDeTest(
          chapitreId: chap.id, questions: d.questionsDe(chap.id), debut: DateTime(2026, 12, 1));
      for (var i = 0; i < 4; i++) {
        s1.repondre(i == 0 ? Resultat.juste : Resultat.faux, date: DateTime(2026, 12, 1));
      }
      d.ajouterEssais(s1.essais);
      expect(d.derniereNote(chap.id), 5);
      expect(d.couleurChapitre(chap.id), Couleur.rouge);

      final s2 = SeanceDeTest(chapitreId: chap.id, questions: d.questionsDe(chap.id));
      for (var i = 0; i < 4; i++) {
        s2.repondre(Resultat.juste, date: DateTime(2026, 12, 5));
      }
      d.ajouterEssais(s2.essais);
      expect(d.seancesDe(chap.id).length, 2);
      expect(d.derniereNote(chap.id), 20);
      expect(d.couleurChapitre(chap.id), Couleur.vert);
    });
  });

  group('Données', () {
    test('export puis import redonne les mêmes données', () {
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.moitie);
      }
      d.ajouterEssais(s.essais);
      d.ajouterNoteReelle(chap.id, 14, sur: 20);

      final copie = Donnees.depuisTexte(d.versTexte());
      expect(copie.matieres.single.nom, 'Histoire');
      expect(copie.matieres.single.objectif, 15);
      expect(copie.questionsDe(chap.id).length, 4);
      expect(copie.essais.length, 4);
      expect(copie.derniereNote(chap.id), 10);
      expect(copie.notesReellesDe(chap.id).single.sur20, 14);
    });

    test('refuse un fichier qui n\'est pas une sauvegarde', () {
      expect(() => Donnees.depuisTexte('bonjour'), throwsFormatException);
      expect(() => Donnees.depuisTexte('{"a":1}'), throwsFormatException);
    });

    test('une question déjà testée est retirée, pas effacée', () {
      final q = d.questionsDe(chap.id).first;
      final s = seance();
      for (var i = 0; i < 4; i++) {
        s.repondre(Resultat.juste);
      }
      d.ajouterEssais(s.essais);
      d.supprimerQuestion(q.id);
      expect(d.questionsDe(chap.id).length, 3);
      expect(d.questions.length, 4);
      expect(d.essais.length, 4);

      final neuve = d.ajouterQuestion(chap.id, 'Nouvelle ?', 'Oui');
      d.supprimerQuestion(neuve.id);
      expect(d.questions.length, 4);
    });

    test('le journal ne se modifie pas de l\'extérieur', () {
      expect(() => d.essais.clear(), throwsUnsupportedError);
    });

    test('supprimer une matière supprime tout ce qui va avec', () {
      d.supprimerMatiere(d.matieres.single.id);
      expect(d.chapitres, isEmpty);
      expect(d.questions, isEmpty);
    });

    test('note réelle impossible refusée', () {
      expect(() => d.ajouterNoteReelle(chap.id, 25), throwsArgumentError);
    });

    test('questions collées : une par ligne, réponse après |', () {
      final r = lireQuestionsCollees('Date du schisme ? | 1054\n\nSans réponse\nTolède ? | 1085 ');
      expect(r.questions, [('Date du schisme ?', '1054'), ('Tolède ?', '1085')]);
      expect(r.lignesSansReponse, [3]);
    });
  });
}
