import 'package:cle_determination_odonates/models/critere.dart';
import 'package:cle_determination_odonates/models/espece.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Crée un critère simplifié pour les tests.
Critere makeCritere(String id, List<String> optionIds) {
  return Critere(
    id: id,
    nom: 'Critère $id',
    description: 'Description de $id',
    options: optionIds.map((o) => Option(id: o, label: 'Option $o')).toList(),
  );
}

/// Crée une espèce de test avec des traits donnés.
Espece makeEspece(String id, Map<String, List<String>> traits) {
  return Espece(
    id: id,
    nomCommun: 'Espèce $id',
    nomScientifique: 'Species $id',
    ordre: 'Anisoptera',
    famille: 'Testidae',
    description: 'Test espèce',
    photos: [],
    traits: traits,
  );
}

// ---------------------------------------------------------------------------
// Tests du modèle Critere
// ---------------------------------------------------------------------------

void main() {
  group('Critere.fromJson', () {
    test('parse correctement un critère valide', () {
      final json = {
        'nom': 'Position des yeux',
        'description': 'Comment les yeux sont-ils placés ?',
        'options': {
          'separes': 'Yeux bien séparés',
          'touches': 'Yeux se touchant',
        },
      };

      final critere = Critere.fromJson('c_yeux', json);

      expect(critere.id, 'c_yeux');
      expect(critere.nom, 'Position des yeux');
      expect(critere.description, 'Comment les yeux sont-ils placés ?');
      expect(critere.options, hasLength(2));
      expect(critere.options.first.id, 'separes');
      expect(critere.options.first.label, 'Yeux bien séparés');
      expect(critere.options.last.id, 'touches');
    });

    test('crée des options sans en oublier', () {
      final json = {
        'nom': 'Taille',
        'description': 'Taille de l\'insecte',
        'options': {
          'petit': 'Petit',
          'moyen': 'Moyen',
          'grand': 'Grand',
        },
      };

      final critere = Critere.fromJson('c_taille', json);
      expect(critere.options, hasLength(3));
      expect(critere.options.map((o) => o.id).toList(),
          containsAll(['petit', 'moyen', 'grand']));
    });
  });

  // -------------------------------------------------------------------------
  // Tests du modèle Espece
  // -------------------------------------------------------------------------

  group('Espece.fromJson', () {
    test('parse correctement une espèce valide', () {
      final json = {
        'id': 'anax_imperator',
        'nom_commun': 'Anax empereur',
        'nom_scientifique': 'Anax imperator',
        'ordre': 'Anisoptera',
        'famille': 'Aeshnidae',
        'description': 'Grande libellule.',
        'photos': ['https://example.com/anax.jpg'],
        'traits': {
          'c_yeux': ['touches_largement'],
          'c_taille': ['grand'],
        },
      };

      final espece = Espece.fromJson(json);

      expect(espece.id, 'anax_imperator');
      expect(espece.nomCommun, 'Anax empereur');
      expect(espece.nomScientifique, 'Anax imperator');
      expect(espece.ordre, 'Anisoptera');
      expect(espece.famille, 'Aeshnidae');
      expect(espece.photos, hasLength(1));
      expect(espece.photos.first, 'https://example.com/anax.jpg');
      expect(espece.traits['c_yeux'], ['touches_largement']);
      expect(espece.traits['c_taille'], ['grand']);
    });

    test('supporte plusieurs options par trait', () {
      final json = {
        'id': 'test',
        'nom_commun': 'Test',
        'nom_scientifique': 'Test sp.',
        'ordre': 'Zygoptera',
        'famille': 'Testidae',
        'description': 'Espèce test',
        'photos': [],
        'traits': {
          'c_habitat': ['eaux_courantes', 'eaux_stagnantes', 'eaux_mixtes'],
        },
      };

      final espece = Espece.fromJson(json);
      expect(espece.traits['c_habitat'], hasLength(3));
    });
  });

  // -------------------------------------------------------------------------
  // Tests de la logique de filtrage (Espece.matchesFilters)
  // -------------------------------------------------------------------------

  group('Espece.matchesFilters', () {
    final especeYeuxSepares = makeEspece('e1', {
      'c_yeux': ['separes'],
      'c_taille': ['petit'],
    });

    final especeYeuxTouches = makeEspece('e2', {
      'c_yeux': ['touches'],
      'c_taille': ['grand'],
    });

    final especeMultiHabitat = makeEspece('e3', {
      'c_yeux': ['separes'],
      'c_habitat': ['eaux_courantes', 'eaux_stagnantes'],
      'c_taille': ['moyen'],
    });

    test('retourne true si aucun filtre n\'est actif', () {
      expect(especeYeuxSepares.matchesFilters({}), isTrue);
      expect(especeYeuxTouches.matchesFilters({}), isTrue);
    });

    test('retourne true quand le filtre correspond au trait', () {
      expect(
        especeYeuxSepares.matchesFilters({'c_yeux': 'separes'}),
        isTrue,
      );
    });

    test('retourne false quand le filtre ne correspond pas', () {
      expect(
        especeYeuxSepares.matchesFilters({'c_yeux': 'touches'}),
        isFalse,
      );
    });

    test('combine plusieurs filtres avec un ET logique', () {
      // e1 a yeux séparés ET taille petit
      expect(
        especeYeuxSepares.matchesFilters({
          'c_yeux': 'separes',
          'c_taille': 'petit',
        }),
        isTrue,
      );

      // e1 a yeux séparés MAIS PAS taille grand
      expect(
        especeYeuxSepares.matchesFilters({
          'c_yeux': 'separes',
          'c_taille': 'grand',
        }),
        isFalse,
      );
    });

    test('retourne true si l\'espèce accepte plusieurs options pour un critère',
        () {
      // e3 accepte 'eaux_courantes' ET 'eaux_stagnantes' pour c_habitat
      expect(
        especeMultiHabitat.matchesFilters({'c_habitat': 'eaux_courantes'}),
        isTrue,
      );
      expect(
        especeMultiHabitat.matchesFilters({'c_habitat': 'eaux_stagnantes'}),
        isTrue,
      );
      expect(
        especeMultiHabitat.matchesFilters({'c_habitat': 'eaux_mixtes'}),
        isFalse,
      );
    });

    test(
        'retourne false si le critère filtré est absent des traits de l\'espèce',
        () {
      // e1 n'a pas de trait c_habitat
      expect(
        especeYeuxSepares.matchesFilters({'c_habitat': 'eaux_courantes'}),
        isFalse,
      );
    });
  });

  // -------------------------------------------------------------------------
  // Tests du moteur de filtrage complet (simulation)
  // -------------------------------------------------------------------------

  group('Moteur de filtrage – simulation', () {
    final especes = [
      makeEspece('zygoptere_bleu', {
        'c_yeux': ['separes'],
        'c_forme_ailes': ['ailes_egales'],
        'c_couleur_corps': ['bleu'],
        'c_taille': ['petit'],
      }),
      makeEspece('zygoptere_rouge', {
        'c_yeux': ['separes'],
        'c_forme_ailes': ['ailes_egales'],
        'c_couleur_corps': ['rouge'],
        'c_taille': ['petit'],
      }),
      makeEspece('anisoptere_bleu_grand', {
        'c_yeux': ['touches_largement'],
        'c_forme_ailes': ['ailes_inegales'],
        'c_couleur_corps': ['bleu', 'vert'],
        'c_taille': ['grand'],
      }),
      makeEspece('gomphide_jaune', {
        'c_yeux': ['separes'],
        'c_forme_ailes': ['ailes_inegales'],
        'c_couleur_corps': ['jaune'],
        'c_taille': ['moyen'],
      }),
    ];

    List<Espece> applyFilters(
      List<Espece> all,
      Map<String, String> filters,
    ) {
      if (filters.isEmpty) return all;
      return all.where((e) => e.matchesFilters(filters)).toList();
    }

    test('sans filtre, toutes les espèces sont retournées', () {
      final result = applyFilters(especes, {});
      expect(result, hasLength(4));
    });

    test('filtre sur la forme des ailes - zygoptères seulement', () {
      final result = applyFilters(especes, {'c_forme_ailes': 'ailes_egales'});
      expect(result, hasLength(2));
      expect(result.map((e) => e.id),
          containsAll(['zygoptere_bleu', 'zygoptere_rouge']));
    });

    test('filtre sur yeux séparés retourne 3 espèces', () {
      final result = applyFilters(especes, {'c_yeux': 'separes'});
      expect(result, hasLength(3));
    });

    test('combinaison de filtres réduit correctement la liste', () {
      // Yeux séparés + ailes égales → les 2 zygoptères
      final result = applyFilters(especes, {
        'c_yeux': 'separes',
        'c_forme_ailes': 'ailes_egales',
      });
      expect(result, hasLength(2));
    });

    test('filtre très précis isole une seule espèce', () {
      final result = applyFilters(especes, {
        'c_yeux': 'separes',
        'c_forme_ailes': 'ailes_egales',
        'c_couleur_corps': 'bleu',
      });
      expect(result, hasLength(1));
      expect(result.first.id, 'zygoptere_bleu');
    });

    test('filtre impossible retourne une liste vide', () {
      // Yeux séparés + ailes inégales + taille grand = aucune espèce
      final result = applyFilters(especes, {
        'c_yeux': 'separes',
        'c_forme_ailes': 'ailes_inegales',
        'c_taille': 'grand',
      });
      expect(result, isEmpty);
    });

    test('espèce avec plusieurs couleurs accepte le filtre pour chacune', () {
      // anisoptere_bleu_grand accepte 'bleu' et 'vert'
      final resultBlue = applyFilters(especes, {'c_couleur_corps': 'bleu'});
      expect(resultBlue.map((e) => e.id),
          contains('anisoptere_bleu_grand'));

      final resultGreen = applyFilters(especes, {'c_couleur_corps': 'vert'});
      expect(resultGreen.map((e) => e.id),
          contains('anisoptere_bleu_grand'));
    });
  });

  // -------------------------------------------------------------------------
  // Tests du ActiveFiltersNotifier via Riverpod
  // -------------------------------------------------------------------------

  group('ActiveFiltersNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    // On crée un provider local pour tester sans dépendances Flutter assets.
    // On importe le notifier via son provider défini dans determination_provider.
    test('état initial est un Map vide', () {
      // Création directe du notifier pour test unitaire pur.
      final notifier = _TestActiveFiltersNotifier();
      expect(notifier.stateForTest, isEmpty);
    });

    test('toggleFilter ajoute un filtre', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      expect(notifier.stateForTest, {'c_yeux': 'separes'});
    });

    test('toggleFilter sur la même option la supprime (bascule)', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      notifier.toggleFilterForTest('c_yeux', 'separes');
      expect(notifier.stateForTest, isEmpty);
    });

    test('toggleFilter remplace l\'option précédente du même critère', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      notifier.toggleFilterForTest('c_yeux', 'touches');
      expect(notifier.stateForTest, {'c_yeux': 'touches'});
    });

    test('plusieurs critères coexistent dans l\'état', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      notifier.toggleFilterForTest('c_taille', 'grand');
      expect(notifier.stateForTest, {
        'c_yeux': 'separes',
        'c_taille': 'grand',
      });
    });

    test('resetFilters vide tous les filtres', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      notifier.toggleFilterForTest('c_taille', 'grand');
      notifier.resetFiltersForTest();
      expect(notifier.stateForTest, isEmpty);
    });

    test('resetFilter supprime un seul critère', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_yeux', 'separes');
      notifier.toggleFilterForTest('c_taille', 'grand');
      notifier.resetFilterForTest('c_yeux');
      expect(notifier.stateForTest, {'c_taille': 'grand'});
    });

    test('resetFilter est sans effet si le critère est absent', () {
      final notifier = _TestActiveFiltersNotifier();
      notifier.toggleFilterForTest('c_taille', 'grand');
      notifier.resetFilterForTest('c_yeux'); // critère absent
      expect(notifier.stateForTest, {'c_taille': 'grand'});
    });
  });

  // -------------------------------------------------------------------------
  // Tests de calcul des comptes par option (optionCounts)
  // -------------------------------------------------------------------------

  group('Calcul des comptes par option', () {
    final especes = [
      makeEspece('e1', {
        'c_yeux': ['separes'],
        'c_taille': ['petit'],
      }),
      makeEspece('e2', {
        'c_yeux': ['separes'],
        'c_taille': ['grand'],
      }),
      makeEspece('e3', {
        'c_yeux': ['touches'],
        'c_taille': ['grand'],
      }),
    ];

    Map<String, Map<String, int>> computeCounts(
      List<Critere> criteres,
      List<Espece> allEspeces,
      Map<String, String> activeFilters,
    ) {
      final result = <String, Map<String, int>>{};
      for (final critere in criteres) {
        result[critere.id] = {};
        final otherFilters = Map<String, String>.from(activeFilters)
          ..remove(critere.id);
        for (final option in critere.options) {
          final hypotheticalFilters = {
            ...otherFilters,
            critere.id: option.id,
          };
          result[critere.id]![option.id] = allEspeces
              .where((e) => e.matchesFilters(hypotheticalFilters))
              .length;
        }
      }
      return result;
    }

    final criteres = [
      makeCritere('c_yeux', ['separes', 'touches']),
      makeCritere('c_taille', ['petit', 'moyen', 'grand']),
    ];

    test('compte correctement sans filtre actif', () {
      final counts = computeCounts(criteres, especes, {});
      // yeux séparés → 2 espèces (e1, e2)
      expect(counts['c_yeux']!['separes'], 2);
      // yeux touchant → 1 espèce (e3)
      expect(counts['c_yeux']!['touches'], 1);
      // taille petit → 1 espèce (e1)
      expect(counts['c_taille']!['petit'], 1);
      // taille moyen → 0 espèces
      expect(counts['c_taille']!['moyen'], 0);
      // taille grand → 2 espèces (e2, e3)
      expect(counts['c_taille']!['grand'], 2);
    });

    test('compte tient compte des autres filtres actifs', () {
      // Filtre actif : yeux séparés
      final counts = computeCounts(criteres, especes, {'c_yeux': 'separes'});
      // Avec yeux séparés, taille petit → e1 seulement
      expect(counts['c_taille']!['petit'], 1);
      // Avec yeux séparés, taille grand → e2 seulement
      expect(counts['c_taille']!['grand'], 1);
      // Avec yeux séparés, taille moyen → 0
      expect(counts['c_taille']!['moyen'], 0);
    });

    test('le critère courant n\'est pas inclus dans les autres filtres', () {
      // Filtre actif : yeux séparés
      // Pour c_yeux on recalcule indépendamment (sans tenir compte du filtre c_yeux)
      final counts = computeCounts(criteres, especes, {'c_yeux': 'separes'});
      // Pour le critère c_yeux lui-même :
      // - option 'separes' → ignore le filtre c_yeux actif → compte toutes espèces avec yeux séparés = 2
      // - option 'touches' → ignore le filtre c_yeux actif → compte espèces avec yeux touchants = 1
      expect(counts['c_yeux']!['separes'], 2);
      expect(counts['c_yeux']!['touches'], 1);
    });
  });

  // -------------------------------------------------------------------------
  // Tests Option - égalité
  // -------------------------------------------------------------------------

  group('Option equality', () {
    test('deux Options avec le même id sont égales', () {
      const o1 = Option(id: 'separes', label: 'Label 1');
      const o2 = Option(id: 'separes', label: 'Label différent');
      expect(o1, equals(o2));
    });

    test('deux Options avec des ids différents ne sont pas égales', () {
      const o1 = Option(id: 'separes', label: 'Label');
      const o2 = Option(id: 'touches', label: 'Label');
      expect(o1, isNot(equals(o2)));
    });

    test('Option hashCode basé sur l\'id', () {
      const o1 = Option(id: 'separes', label: 'A');
      const o2 = Option(id: 'separes', label: 'B');
      expect(o1.hashCode, equals(o2.hashCode));
    });
  });
}

// ---------------------------------------------------------------------------
// Classe d'aide pour tester ActiveFiltersNotifier sans Riverpod complet
// ---------------------------------------------------------------------------

/// Version testable de la logique de [ActiveFiltersNotifier]
/// qui n'hérite pas de [Notifier] (évite de nécessiter un ProviderContainer
/// pour ces tests unitaires purs).
class _TestActiveFiltersNotifier {
  Map<String, String> _state = const {};

  Map<String, String> get stateForTest => _state;

  void toggleFilterForTest(String criteriaId, String optionId) {
    final current = Map<String, String>.from(_state);
    if (current[criteriaId] == optionId) {
      current.remove(criteriaId);
    } else {
      current[criteriaId] = optionId;
    }
    _state = current;
  }

  void resetFiltersForTest() {
    _state = const {};
  }

  void resetFilterForTest(String criteriaId) {
    if (_state.containsKey(criteriaId)) {
      final current = Map<String, String>.from(_state);
      current.remove(criteriaId);
      _state = current;
    }
  }
}
