import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AvatarCatalog {
  /// assets/avatar/body/*.png (menos idle.png)
  final List<String> bodyBases;

  /// assets/avatar/body/idle.png si existe
  final String? bodyIdle;

  /// Hair: type -> color -> pngs (en muchos packs "color" cae en default)
  final Map<String, Map<String, List<String>>> hair;

  /// lista plana de todos los hair pngs
  final List<String> hairsFlat;

  /// assets/avatar/head/<type>/*.png
  final List<String> heads;

  /// assets/avatar/eyes/<type>/*.png
  final List<String> eyes;

  /// NUEVO: para cada uno de estos directorios queremos UI "type -> items"
  /// (en el FS es: assets/avatar/<dir>/<type>/*.png)
  final List<String> arms;
  final List<String> legs;
  final List<String> feet;
  final List<String> shoulders;
  final List<String> hat;
  final List<String> helmet;
  final List<String> waist;

  /// extras
  final List<String> beards;
  final List<String> facial;

  /// Mantengo esto por compat (si todavía usás clothes como lista plana)
  final List<String> clothes;

  /// Torso: puede tener 2 o 3 niveles (lo usamos después)
  /// group -> bucket -> [paths]
  final Map<String, Map<String, List<String>>> torsoTree;

  AvatarCatalog({
    required this.bodyBases,
    required this.bodyIdle,
    required this.hair,
    required this.hairsFlat,
    required this.heads,
    required this.eyes,
    required this.arms,
    required this.legs,
    required this.feet,
    required this.shoulders,
    required this.hat,
    required this.helmet,
    required this.waist,
    required this.beards,
    required this.facial,
    required this.clothes,
    required this.torsoTree,
  });
}

class AvatarAssets {
  static const _avatarRoot = 'assets/avatar/';

  static Future<AvatarCatalog> load() async {
    // Lee TU manifest custom
    final raw = await rootBundle.loadString('assets/avatar_manifest.json');
    final decoded = jsonDecode(raw);

    // Soporta:
    // 1) { "items": [ {path, parts, file}, ... ] }
    // 2) [ {path, parts, file}, ... ]
    final List<dynamic> items = (decoded is Map && decoded['items'] is List)
        ? List<dynamic>.from(decoded['items'] as List)
        : (decoded is List)
            ? List<dynamic>.from(decoded)
            : <dynamic>[];

    final allPng = <String>[];
    for (final it in items) {
      if (it is Map) {
        final p = (it['path'] ?? '').toString();
        if (p.toLowerCase().endsWith('.png') && p.startsWith(_avatarRoot)) {
          allPng.add(p);
        }
      }
    }
    allPng.sort();

    debugPrint('AVATAR MANIFEST PNG COUNT: ${allPng.length}');
    debugPrint('FIRST 20:\n${allPng.take(20).join('\n')}');

    List<String> _byPrefix(String prefix) =>
        allPng.where((p) => p.startsWith(prefix)).toList()..sort();

    String _fileName(String p) => p.split('/').last.toLowerCase();

    /// idle puede existir en root o dentro de subcarpetas
    String? _findIdle(List<String> list) {
      for (final p in list) {
        if (_fileName(p) == 'idle.png') return p;
      }
      return null;
    }

    /// Tree 2 niveles (type -> color(default) -> items)
    /// prefix/<type>/<file>.png              => type, color="default"
    /// prefix/<type>/<color>/<file>.png      => type, color=color
    Map<String, Map<String, List<String>>> _twoLevelTree(String prefix) {
      final out = <String, Map<String, List<String>>>{};
      final list = _byPrefix(prefix);

      for (final path in list) {
        final rest = path.substring(prefix.length);
        final parts = rest.split('/')..removeWhere((e) => e.isEmpty);
        if (parts.isEmpty) continue;

        final type = parts.isNotEmpty ? parts[0] : 'default';
        final color = parts.length >= 3 ? parts[1] : 'default';

        final m2 = out.putIfAbsent(type, () => <String, List<String>>{});
        (m2[color] ??= <String>[]).add(path);
      }

      // sort estable
      final types = out.keys.toList()..sort();
      final fixed = <String, Map<String, List<String>>>{};
      for (final t in types) {
        final m2 = out[t]!;
        final colors = m2.keys.toList()..sort();
        final fixed2 = <String, List<String>>{};
        for (final c in colors) {
          final arr = m2[c]!..sort();
          fixed2[c] = arr;
        }
        fixed[t] = fixed2;
      }
      return fixed;
    }

    /// Up to 3 levels (para torso)
    /// prefix/<group>/<bucket>/<file>.png
    /// prefix/<group>/<bucket>/<subbucket>/<file>.png
    /// Devuelve: group -> bucket -> [paths]
    /// Si hay 3 niveles, bucket = "bucket/subbucket"
    Map<String, Map<String, List<String>>> _upToThreeLevelTree(String prefix) {
      final out = <String, Map<String, List<String>>>{};
      final list = _byPrefix(prefix);

      for (final path in list) {
        final rest = path.substring(prefix.length);
        final parts = rest.split('/')..removeWhere((e) => e.isEmpty);
        if (parts.isEmpty) continue;

        final group = parts.isNotEmpty ? parts[0] : 'default';

        String bucket;
        if (parts.length >= 4) {
          // group/bucket/subbucket/file
          bucket = '${parts[1]}/${parts[2]}';
        } else if (parts.length >= 3) {
          // group/bucket/file
          bucket = parts[1];
        } else {
          // group/file (raro)
          bucket = 'default';
        }

        final m2 = out.putIfAbsent(group, () => <String, List<String>>{});
        (m2[bucket] ??= <String>[]).add(path);
      }

      // sort estable
      final groups = out.keys.toList()..sort();
      final fixed = <String, Map<String, List<String>>>{};
      for (final g in groups) {
        final m2 = out[g]!;
        final buckets = m2.keys.toList()..sort();
        final fixed2 = <String, List<String>>{};
        for (final b in buckets) {
          final arr = m2[b]!..sort();
          fixed2[b] = arr;
        }
        fixed[g] = fixed2;
      }
      return fixed;
    }

    // =========================
    // BODY (sin male/female)
    // =========================
    final bodyAll = _byPrefix('assets/avatar/body/');
    final bodyIdle = _findIdle(bodyAll);
    final bodyBases = bodyAll.where((p) => _fileName(p) != 'idle.png').toList()
      ..sort();

    // =========================
    // ADDONS (si existen)
    // =========================
    final addonsByType = <String, List<String>>{};
    final addonPrefixes = <String>[
      'assets/avatar/body/addons/',
      'assets/avatar/body_addons/',
      'assets/avatar/addons/',
    ];

    for (final prefix in addonPrefixes) {
      final addonKeys = _byPrefix(prefix);
      for (final k in addonKeys) {
        final rest = k.substring(prefix.length);
        final parts = rest.split('/')..removeWhere((e) => e.isEmpty);
        if (parts.isEmpty) continue;
        final type = (parts.length >= 2) ? parts.first : 'default';
        (addonsByType[type] ??= <String>[]).add(k);
      }
    }
    for (final e in addonsByType.entries) {
      e.value.sort();
    }

    // =========================
    // HAIR (deep + flat)
    // =========================
    final hairTree = _twoLevelTree('assets/avatar/hair/');
    final hairsFlat = _byPrefix('assets/avatar/hair/');

    // =========================
    // HEAD / EYES
    // =========================
    final heads = _byPrefix('assets/avatar/head/');
    final eyes = _byPrefix('assets/avatar/eyes/');

    // =========================
    // DIRECTORIOS "type -> items" (1 subcarpeta + pngs)
    // (acá solo devolvemos la lista plana; el editor arma el typeMap)
    // =========================
    final arms = _byPrefix('assets/avatar/arms/');
    final legs = _byPrefix('assets/avatar/legs/');
    final feet = _byPrefix('assets/avatar/feet/');
    final shoulders = _byPrefix('assets/avatar/shoulders/');
    final hat = _byPrefix('assets/avatar/hat/');
    final helmet = _byPrefix('assets/avatar/helmet/');
    final waist = _byPrefix('assets/avatar/waist/');

    final beards = _byPrefix('assets/avatar/beards/');
    final facial = _byPrefix('assets/avatar/facial/');

    // =========================
    // TORSO tree (hasta 3 niveles)
    // =========================
    final torsoTree = _upToThreeLevelTree('assets/avatar/torso/');

    // =========================
    // CLOTHES / ACCESSORIES (legacy plano)
    // (si querés, después lo migramos a type->item igual que los otros)
    // =========================
    final clothes = <String>[
      ..._byPrefix("assets/avatar/tshirt/"),
      ..._byPrefix("assets/avatar/tshirt_buttoned/"),
      ..._byPrefix("assets/avatar/dress/"),
      ..._byPrefix("assets/avatar/pants/"),
      ..._byPrefix("assets/avatar/shoes/"),
      ..._byPrefix("assets/avatar/socks/"),

      // OJO: torso/legs/feet/arms/shoulders/hat/helmet ahora los tenés
      // también como listas dedicadas. Si seguís usando "clothes" en UI,
      // esto los duplica. Podés comentar estas líneas cuando migres.
      ..._byPrefix("assets/avatar/torso/"),
      ..._byPrefix("assets/avatar/legs/"),
      ..._byPrefix("assets/avatar/feet/"),
      ..._byPrefix("assets/avatar/arms/"),
      ..._byPrefix("assets/avatar/shoulders/"),
      ..._byPrefix("assets/avatar/hat/"),
      ..._byPrefix("assets/avatar/helmet/"),

      ..._byPrefix("assets/avatar/shield/"),
      ..._byPrefix("assets/avatar/cape/"),
    ]..sort();

    final accessories = <String>[
      ..._byPrefix("assets/avatar/glasses/"),
      ..._byPrefix("assets/avatar/monocle/"),
      ..._byPrefix("assets/avatar/masks/"),
      ..._byPrefix("assets/avatar/patches/"),
      ..._byPrefix("assets/avatar/headband/"),
      ..._byPrefix("assets/avatar/pirate/"),
    ]..sort();

    return AvatarCatalog(
      bodyBases: bodyBases,
      bodyIdle: bodyIdle,
      hair: hairTree,
      hairsFlat: hairsFlat,
      heads: heads,
      eyes: eyes,
      arms: arms,
      legs: legs,
      feet: feet,
      shoulders: shoulders,
      hat: hat,
      helmet: helmet,
      waist: waist,
      beards: beards,
      facial: facial,
      clothes: clothes,
      torsoTree: torsoTree,
    );
  }
}
