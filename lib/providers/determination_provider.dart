import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/critere.dart';
import '../models/espece.dart';

// ---------------------------------------------------------------------------
// Raw-data providers
// ---------------------------------------------------------------------------

/// Charge et parse le fichier `assets/data.json`.
/// Exposé comme [FutureProvider] pour gérer proprement le chargement asynchrone.
final dataJsonProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final raw = await rootBundle.loadString('assets/data.json');
  return json.decode(raw) as Map<String, dynamic>;
});

/// Fournit la liste des [Critere] extraits du JSON.
final criteresProvider = FutureProvider<List<Critere>>((ref) async {
  final data = await ref.watch(dataJsonProvider.future);
  final criteresMap = data['criteres'] as Map<String, dynamic>;
  return criteresMap.entries
      .map((e) => Critere.fromJson(e.key, e.value as Map<String, dynamic>))
      .toList();
});

/// Fournit la liste complète des [Espece] extraites du JSON.
final especesProvider = FutureProvider<List<Espece>>((ref) async {
  final data = await ref.watch(dataJsonProvider.future);
  final especesList = data['especes'] as List<dynamic>;
  return especesList
      .map((e) => Espece.fromJson(e as Map<String, dynamic>))
      .toList();
});

// ---------------------------------------------------------------------------
// Filtering state
// ---------------------------------------------------------------------------

/// Notifier qui gère l'ensemble des filtres actifs sélectionnés par l'utilisateur.
///
/// L'état est un [Map<String, String>] où :
/// - la clé est l'identifiant d'un critère (ex: `"c_yeux"`)
/// - la valeur est l'identifiant de l'option sélectionnée (ex: `"separes"`)
///
/// Un seul critère peut avoir une option active à la fois (sélection exclusive
/// par critère), mais plusieurs critères peuvent être actifs simultanément.
class ActiveFiltersNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  /// Sélectionne une option pour un critère.
  ///
  /// Si l'option était déjà sélectionnée pour ce critère, elle est désactivée
  /// (comportement bascule / toggle).
  void toggleFilter(String criteriaId, String optionId) {
    final current = Map<String, String>.from(state);
    if (current[criteriaId] == optionId) {
      // Désactiver le filtre si l'option est déjà sélectionnée.
      current.remove(criteriaId);
    } else {
      current[criteriaId] = optionId;
    }
    state = current;
  }

  /// Réinitialise tous les filtres actifs.
  void resetFilters() {
    state = const {};
  }

  /// Réinitialise le filtre pour un critère spécifique.
  void resetFilter(String criteriaId) {
    if (state.containsKey(criteriaId)) {
      final current = Map<String, String>.from(state);
      current.remove(criteriaId);
      state = current;
    }
  }
}

/// Provider public pour les filtres actifs.
final activeFiltersProvider =
    NotifierProvider<ActiveFiltersNotifier, Map<String, String>>(
  ActiveFiltersNotifier.new,
);

// ---------------------------------------------------------------------------
// Filtered results
// ---------------------------------------------------------------------------

/// Retourne la liste des espèces correspondant aux filtres actifs.
///
/// Ce provider combine [especesProvider] et [activeFiltersProvider].
/// Il gère également les états de chargement / erreur via [AsyncValue].
final filteredEspecesProvider = FutureProvider<List<Espece>>((ref) async {
  final especes = await ref.watch(especesProvider.future);
  final filters = ref.watch(activeFiltersProvider);

  if (filters.isEmpty) {
    return especes;
  }

  return especes.where((e) => e.matchesFilters(filters)).toList();
});

// ---------------------------------------------------------------------------
// Option availability (grisage des options sans résultats)
// ---------------------------------------------------------------------------

/// Pour chaque combinaison (critèreId, optionId), retourne le nombre d'espèces
/// qui seraient affichées si l'utilisateur sélectionnait cette option,
/// en tenant compte des filtres *autres* que celui du critère concerné.
///
/// Cela permet de griser les options qui aboutiraient à 0 résultat.
final optionCountsProvider =
    FutureProvider<Map<String, Map<String, int>>>((ref) async {
  final especes = await ref.watch(especesProvider.future);
  final criteres = await ref.watch(criteresProvider.future);
  final activeFilters = ref.watch(activeFiltersProvider);

  final result = <String, Map<String, int>>{};

  for (final critere in criteres) {
    result[critere.id] = {};

    // Filtres sans le critère courant (pour calculer le count indépendamment).
    final otherFilters = Map<String, String>.from(activeFilters)
      ..remove(critere.id);

    for (final option in critere.options) {
      // Simule la sélection de cette option en plus des autres filtres.
      final hypotheticalFilters = {
        ...otherFilters,
        critere.id: option.id,
      };

      final count = especes
          .where((e) => e.matchesFilters(hypotheticalFilters))
          .length;
      result[critere.id]![option.id] = count;
    }
  }

  return result;
});
