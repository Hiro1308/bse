import 'dart:async';

import 'package:bse/core/supabase.dart';
import 'avatar_model.dart';

/// Caché en memoria de los avatares de otros usuarios (profiles.avatar_config).
///
/// Los pedidos hechos en el mismo frame se agrupan en una sola consulta.
class AvatarDirectory {
  AvatarDirectory._();

  static final Map<String, Future<AvatarConfig?>> _futures = {};
  static final Map<String, AvatarConfig?> _resolved = {};
  static final Map<String, Completer<AvatarConfig?>> _pending = {};
  static bool _flushScheduled = false;

  /// Valor ya resuelto (para pintar sin parpadeo), o null.
  static AvatarConfig? peek(String userId) => _resolved[userId];

  static Future<AvatarConfig?> get(String userId) {
    return _futures.putIfAbsent(userId, () {
      final c = Completer<AvatarConfig?>();
      _pending[userId] = c;
      if (!_flushScheduled) {
        _flushScheduled = true;
        Future<void>.delayed(Duration.zero, _flush);
      }
      return c.future;
    });
  }

  /// Actualiza la caché local (por ej. después de editar el propio avatar).
  static void put(String userId, AvatarConfig? cfg) {
    _resolved[userId] = cfg;
    _futures[userId] = Future.value(cfg);
  }

  static Future<void> _flush() async {
    _flushScheduled = false;
    final batch = Map.of(_pending);
    _pending.clear();
    if (batch.isEmpty) return;

    try {
      final rows = await AppSupabase.client
          .from('profiles')
          .select('id, avatar_config')
          .inFilter('id', batch.keys.toList());

      final byId = <String, AvatarConfig?>{};
      for (final r in rows) {
        byId[r['id'] as String] = parse(r['avatar_config']);
      }
      batch.forEach((id, c) {
        final cfg = byId[id];
        _resolved[id] = cfg;
        c.complete(cfg);
      });
    } catch (_) {
      // Sin red o sin columna: mostramos la inicial y reintentamos más tarde.
      batch.forEach((id, c) {
        _futures.remove(id);
        c.complete(null);
      });
    }
  }

  static AvatarConfig? parse(dynamic raw) {
    if (raw is! Map) return null;
    try {
      return AvatarConfig.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }
}
