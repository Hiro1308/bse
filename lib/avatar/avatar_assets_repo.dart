import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class AvatarAsset {
  final String path;
  final List<String> parts; // ej: ["hair","afro","amber","01.png"]
  final String file; // ej: "01.png"

  AvatarAsset({
    required this.path,
    required this.parts,
    required this.file,
  });

  factory AvatarAsset.fromJson(Map<String, dynamic> j) => AvatarAsset(
        path: j['path'] as String,
        parts: (j['parts'] as List).cast<String>(),
        file: j['file'] as String,
      );
}

class AvatarManifest {
  final List<AvatarAsset> items;
  AvatarManifest(this.items);

  static Future<AvatarManifest> load() async {
    final raw = await rootBundle.loadString('assets/avatar_manifest.json');
    final jsonMap = json.decode(raw) as Map<String, dynamic>;
    final list = (jsonMap['items'] as List)
        .map((e) => AvatarAsset.fromJson(e as Map<String, dynamic>))
        .toList();
    return AvatarManifest(list);
  }

  // ============================================================
  // 🟢 LO QUE YA TENÍAS (NO SE TOCA)
  // ============================================================

  /// partsPrefix: ej ["hair","curtains","adult"] o ["tshirt","male"]
  List<String> pathsWherePrefix(List<String> partsPrefix) {
    return items
        .where((a) =>
            a.parts.length >= partsPrefix.length &&
            _startsWith(a.parts, partsPrefix))
        .map((a) => a.path)
        .toList();
  }

  static bool _startsWith(List<String> a, List<String> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (a[i] != prefix[i]) return false;
    }
    return true;
  }

  // ============================================================
  // 🆕 NUEVO: helpers para selector DEEP (Hair / Accessories / etc)
  // ============================================================

  /// Devuelve los valores únicos del nivel N después de un prefijo
  ///
  /// Ej:
  /// prefix = ["hair"]
  /// level = 1  -> ["afro","balding","bangs"]
  ///
  /// prefix = ["hair","afro"]
  /// level = 2  -> ["amber","light","dark"]
  Set<String> valuesAtLevel(List<String> prefix, int level) {
    final idx = prefix.length + level - 1;

    return items
        .where((a) => a.parts.length > idx && _startsWith(a.parts, prefix))
        .map((a) => a.parts[idx])
        .toSet();
  }

  /// Devuelve los paths finales para un selector deep
  ///
  /// Ej:
  /// pathsDeep(["hair","afro","amber"])
  List<String> pathsDeep(List<String> partsPrefix) {
    return items
        .where((a) =>
            a.parts.length >= partsPrefix.length &&
            _startsWith(a.parts, partsPrefix))
        .map((a) => a.path)
        .toList()
      ..sort();
  }

  /// Construye un mapa 2 niveles automáticamente:
  ///
  /// {
  ///   "afro": {
  ///     "amber": [paths],
  ///     "dark":  [paths]
  ///   }
  /// }
  ///
  /// Ideal para Hair / Accessories / Clothes
  Map<String, Map<String, List<String>>> twoLevelTree(String root) {
    final Map<String, Map<String, List<String>>> out = {};

    for (final a in items) {
      if (a.parts.isEmpty || a.parts.first != root) continue;
      if (a.parts.length < 3) continue;

      final level1 = a.parts[1];
      final level2 = a.parts[2];

      out.putIfAbsent(level1, () => {});
      out[level1]!.putIfAbsent(level2, () => []);
      out[level1]![level2]!.add(a.path);
    }

    // orden estable
    for (final l1 in out.values) {
      for (final l2 in l1.values) {
        l2.sort();
      }
    }

    return out;
  }
}
