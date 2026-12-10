int? readInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}

double? readDouble(Object? value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}

String readString(Object? value) {
  if (value is! String) {
    return '';
  }
  return value.trim();
}

List<Map<String, dynamic>> readMaps(Object? value) {
  if (value is! List) {
    return const <Map<String, dynamic>>[];
  }
  return value.whereType<Map<String, dynamic>>().toList();
}

Map<String, dynamic>? readMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  return null;
}
