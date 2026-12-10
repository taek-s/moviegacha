class SelectedPerson {
  const SelectedPerson({required this.id, required this.name});

  final int id;
  final String name;

  Map<String, dynamic> toJson() => <String, dynamic>{'id': id, 'name': name};

  static SelectedPerson? fromJson(Object? value) {
    if (value is! Map) {
      return null;
    }
    final id = value['id'];
    final name = value['name'];
    if (id is! int || name is! String || name.trim().isEmpty) {
      return null;
    }
    return SelectedPerson(id: id, name: name.trim());
  }

  @override
  bool operator ==(Object other) {
    return other is SelectedPerson && other.id == id && other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);
}

class PersonHit {
  const PersonHit({required this.id, required this.name, this.knownFor});

  final int id;
  final String name;
  final String? knownFor;
}
