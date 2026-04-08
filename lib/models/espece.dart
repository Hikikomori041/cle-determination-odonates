/// Représente une espèce d'odonate avec tous ses traits de détermination.
class Espece {
  /// Identifiant unique de l'espèce (ex: "anax_imperator").
  final String id;

  /// Nom commun en français.
  final String nomCommun;

  /// Nom scientifique latin.
  final String nomScientifique;

  /// Ordre taxonomique (Zygoptera ou Anisoptera).
  final String ordre;

  /// Famille taxonomique.
  final String famille;

  /// Description générale de l'espèce.
  final String description;

  /// URLs des photos illustratives.
  final List<String> photos;

  /// Traits de l'espèce : pour chaque critère, la liste des options valides.
  /// La clé est l'identifiant du critère (ex: "c_yeux"),
  /// la valeur est la liste des identifiants d'options acceptés (ex: ["separes"]).
  final Map<String, List<String>> traits;

  const Espece({
    required this.id,
    required this.nomCommun,
    required this.nomScientifique,
    required this.ordre,
    required this.famille,
    required this.description,
    required this.photos,
    required this.traits,
  });

  factory Espece.fromJson(Map<String, dynamic> json) {
    final traitsRaw = json['traits'] as Map<String, dynamic>;
    final traits = traitsRaw.map(
      (key, value) => MapEntry(
        key,
        (value as List<dynamic>).cast<String>(),
      ),
    );

    return Espece(
      id: json['id'] as String,
      nomCommun: json['nom_commun'] as String,
      nomScientifique: json['nom_scientifique'] as String,
      ordre: json['ordre'] as String,
      famille: json['famille'] as String,
      description: json['description'] as String,
      photos: (json['photos'] as List<dynamic>).cast<String>(),
      traits: traits,
    );
  }

  /// Vérifie si cette espèce est compatible avec un filtre donné.
  ///
  /// Un filtre est un [Map] dont les clés sont des identifiants de critères
  /// et les valeurs sont les identifiants d'options sélectionnées par l'utilisateur.
  ///
  /// Une espèce est compatible si, pour chaque critère filtré, au moins une
  /// des options sélectionnées figure dans ses [traits].
  bool matchesFilters(Map<String, String> activeFilters) {
    for (final entry in activeFilters.entries) {
      final criteriaId = entry.key;
      final selectedOption = entry.value;
      final speciesOptions = traits[criteriaId];

      // Si l'espèce ne définit pas ce critère, elle ne peut pas correspondre.
      if (speciesOptions == null || speciesOptions.isEmpty) {
        return false;
      }

      // L'espèce doit supporter l'option sélectionnée pour ce critère.
      if (!speciesOptions.contains(selectedOption)) {
        return false;
      }
    }
    return true;
  }
}
