/// Représente une option possible pour un critère de détermination.
class Option {
  /// Identifiant unique de l'option (ex: "separes").
  final String id;

  /// Label lisible par l'utilisateur (ex: "Yeux bien séparés").
  final String label;

  const Option({
    required this.id,
    required this.label,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Option && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Représente un critère de détermination (ex: position des yeux).
class Critere {
  /// Identifiant unique du critère (ex: "c_yeux").
  final String id;

  /// Nom court affiché dans l'interface.
  final String nom;

  /// Description plus détaillée du critère.
  final String description;

  /// Liste des options disponibles pour ce critère.
  final List<Option> options;

  const Critere({
    required this.id,
    required this.nom,
    required this.description,
    required this.options,
  });

  factory Critere.fromJson(String id, Map<String, dynamic> json) {
    final optionsMap = json['options'] as Map<String, dynamic>;
    final options = optionsMap.entries
        .map((e) => Option(id: e.key, label: e.value as String))
        .toList();

    return Critere(
      id: id,
      nom: json['nom'] as String,
      description: json['description'] as String,
      options: options,
    );
  }
}
