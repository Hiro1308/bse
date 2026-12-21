import 'package:material_ui/material_ui.dart';
import 'avatar_assets.dart';
import 'avatar_capture.dart';
import 'avatar_model.dart';
import 'avatar_preview.dart';
import 'avatar_storage.dart';
import 'profile_backdrop.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/shared/backgrounds.dart';
import 'sprite_cell.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

enum AvatarCategory { body, hair, eyes, clothes }

extension _AvatarCategoryX on AvatarCategory {
  String get label {
    switch (this) {
      case AvatarCategory.body:
        return 'Body';
      case AvatarCategory.hair:
        return 'Hair';
      case AvatarCategory.eyes:
        return 'Eyes';
      case AvatarCategory.clothes:
        return 'Clothes';
    }
  }
}

class AvatarEditorScreen extends StatefulWidget {
  final AvatarCatalog catalog;
  final AvatarConfig initial;

  /// Fondo del perfil (null = blanco). Se guarda junto con el personaje.
  final PixelBackground? initialBackground;

  const AvatarEditorScreen({
    super.key,
    required this.catalog,
    required this.initial,
    this.initialBackground,
  });

  @override
  State<AvatarEditorScreen> createState() => _AvatarEditorScreenState();
}

class _AvatarEditorScreenState extends State<AvatarEditorScreen> {
  late AvatarConfig cfg;
  PixelBackground? _background;
  final GlobalKey _repaintKey = GlobalKey();

  // Fondos en orden de ciclo: blanco (null) y después todos.
  static const List<PixelBackground?> _backgrounds = [
    null,
    ...PixelBackground.values,
  ];

  void _cycleBackground(int delta) {
    final n = _backgrounds.length;
    final i = _backgrounds.indexOf(_background);
    setState(() => _background = _backgrounds[(i + delta + n) % n]);
  }

  Future<void> _openBackgroundPicker() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => _BackgroundPicker(
        selected: _background,
        onSelect: (bg) {
          Navigator.pop(sheetContext);
          setState(() => _background = bg);
        },
      ),
    );
  }

  // ===== Deep selectors (Type + Item) =====
  String _hairType = '';
  String _headType = '';
  String _eyesType = '';

  String _armsType = '';
  String _legsType = '';
  String _feetType = '';
  String _shouldersType = '';
  String _hatType = '';
  String _helmetType = '';
  String _waistType = '';

  String _beardsType = '';
  String _facialType = '';

  @override
  void initState() {
    super.initState();
    cfg = widget.initial;
    _background = widget.initialBackground;

    _initHairFromConfig();
    _initHeadFromConfig();

    _initEyesFromConfig();

    _initArmsFromConfig();
    _initLegsFromConfig();
    _initFeetFromConfig();
    _initShouldersFromConfig();
    _initHatFromConfig();
    _initHelmetFromConfig();
    _initWaistFromConfig();

    _initBeardsFromConfig();
    _initFacialFromConfig();
  }

  // ============================================================
  // Generic helpers: build "type -> items" from flat list by prefix
  // Expected layout: assets/avatar/<dir>/<type>/<file>.png
  // (we ignore torso for now as requested)
  // ============================================================

  Map<String, List<String>> _typeMapFromPrefix(
      List<String> flat, String prefix) {
    final out = <String, List<String>>{};
    final pref = prefix.endsWith('/') ? prefix : '$prefix/';

    for (final p in flat) {
      if (!p.startsWith(pref)) continue;
      final rest = p.substring(pref.length); // "<type>/file.png" OR deeper
      final type = _typeOfRest(rest);
      if (type == null) continue;
      (out[type] ??= <String>[]).add(p);
    }

    final keys = out.keys.toList()..sort();
    final sorted = <String, List<String>>{};
    for (final k in keys) {
      final items = (out[k] ?? const <String>[])
          .where((e) => e.isNotEmpty)
          .toList()
        ..sort();
      sorted[k] = items;
    }
    return sorted;
  }

  // Hair: catalog.hair puede venir deep, lo aplanamos a type->items
  Map<String, List<String>> _hairTypeMap() {
    final dynamic hairDyn = (widget.catalog as dynamic).hair;
    final Map<String, List<String>> out = {};

    if (hairDyn is Map) {
      for (final entry in hairDyn.entries) {
        final type = entry.key.toString();
        final v = entry.value;

        if (v is List) {
          out[type] = v.map((e) => e.toString()).toList();
        } else if (v is Map) {
          final merged = <String>[];
          for (final sub in v.entries) {
            final vv = sub.value;
            if (vv is List) merged.addAll(vv.map((e) => e.toString()));
          }
          out[type] = merged;
        } else {
          out[type] = const <String>[];
        }
      }
    }

    final keys = out.keys.toList()..sort();
    final sorted = <String, List<String>>{};
    for (final k in keys) {
      final items = (out[k] ?? const <String>[])
          .where((p) => p.isNotEmpty)
          .toList()
        ..sort();
      sorted[k] = items;
    }
    return sorted;
  }

  List<String> _typesOf(Map<String, List<String>> m) =>
      (m.keys.toList()..sort());
  List<String> _bucketOf(Map<String, List<String>> m, String type) =>
      m[type] ?? const <String>[];

  String? _tryParseTypeFromPath(String path, {required String marker}) {
    final idx = path.indexOf(marker);
    if (idx < 0) return null;

    final rest = path.substring(idx + marker.length); // "<type>/..."
    return _typeOfRest(rest);
  }

  /// Tipo = todas las carpetas entre la parte y el archivo, así cada
  /// subcarpeta es su propia categoría (ej. "glasses/nerd", "glasses/round").
  /// Archivos sueltos directamente en la parte (ej. waist/black.png) van al
  /// tipo "base".
  static String? _typeOfRest(String rest) {
    final parts = rest.split('/')..removeWhere((e) => e.isEmpty);
    if (parts.isEmpty) return null;
    if (parts.length == 1) return 'base';
    return parts.sublist(0, parts.length - 1).join('/');
  }

  // ============================================================
  // HAIR (Type + Item)
  // ============================================================

  void _initHairFromConfig() {
    final map = _hairTypeMap();
    if (map.isEmpty) return;

    final types = _typesOf(map);
    _hairType = types.first;

    final p = cfg.hair;

    // ✅ si es null/empty, dejarlo en None (no autoselect)
    if (p == null || p.isEmpty) return;

    final parsedType = _tryParseTypeFromPath(p, marker: 'assets/avatar/hair/');
    if (parsedType != null && map.containsKey(parsedType)) {
      _hairType = parsedType;
    }

    final bucket = _bucketOf(map, _hairType);
    if (bucket.isEmpty) {
      cfg = cfg.copyWith(hair: null);
    } else if (!bucket.contains(cfg.hair)) {
      cfg = cfg.copyWith(hair: bucket.first);
    }
  }

  void _setHairType(String nextType) {
    final map = _hairTypeMap();
    final bucket = _bucketOf(map, nextType);

    setState(() {
      _hairType = nextType;
      if (bucket.isEmpty) {
        cfg = cfg.copyWith(hair: null);
      } else if (cfg.hair == null || !bucket.contains(cfg.hair)) {
        cfg = cfg.copyWith(hair: bucket.first);
      }
    });
  }

  void _setHairItem(String? next) =>
      setState(() => cfg = cfg.copyWith(hair: next));

  // ============================================================
  // HEAD (Type + Item): assets/avatar/head/<type>/*.png
  // ============================================================

  Map<String, List<String>> _headTypeMap() =>
      _typeMapFromPrefix(widget.catalog.heads, 'assets/avatar/head');

  void _initHeadFromConfig() {
    final map = _headTypeMap();
    if (map.isEmpty) return;

    final types = _typesOf(map);
    _headType = types.first;

    final p = cfg.head;

    // ✅ si no hay head guardado, seteamos uno por defecto
    if (p == null || p.isEmpty) {
      final bucket = _bucketOf(map, _headType);
      if (bucket.isNotEmpty) cfg = cfg.copyWith(head: bucket.first);
      return;
    }

    final parsedType = _tryParseTypeFromPath(p, marker: 'assets/avatar/head/');
    if (parsedType != null && map.containsKey(parsedType)) {
      _headType = parsedType;
    }

    final bucket = _bucketOf(map, _headType);
    if (bucket.isEmpty) {
      // si el type no tiene items, fallback a primer type con items
      final firstTypeWithItems = types.firstWhere(
        (t) => (map[t] ?? const <String>[]).isNotEmpty,
        orElse: () => types.first,
      );
      _headType = firstTypeWithItems;
      final b2 = _bucketOf(map, _headType);
      cfg = cfg.copyWith(head: b2.isEmpty ? null : b2.first);
      return;
    }

    if (!bucket.contains(cfg.head)) {
      cfg = cfg.copyWith(head: bucket.first);
    }
  }

  void _setHeadType(String nextType) {
    final map = _headTypeMap();
    final bucket = _bucketOf(map, nextType);

    setState(() {
      _headType = nextType;
      if (bucket.isEmpty) {
        cfg = cfg.copyWith(head: null);
      } else if (cfg.head == null || !bucket.contains(cfg.head)) {
        cfg = cfg.copyWith(head: bucket.first);
      }
    });
  }

  void _setHeadItem(String? next) =>
      setState(() => cfg = cfg.copyWith(head: next));

  // ============================================================
  // EYES (Type + Item): assets/avatar/eyes/<type>/*.png
  // ============================================================

  Map<String, List<String>> _eyesTypeMap() =>
      _typeMapFromPrefix(widget.catalog.eyes, 'assets/avatar/eyes');

  void _initEyesFromConfig() {
    final map = _eyesTypeMap();
    if (map.isEmpty) return;

    final types = _typesOf(map);
    _eyesType = types.first;

    final p = cfg.eyes;

    // ✅ si es null/empty, dejarlo en None (no autoselect)
    if (p == null || p.isEmpty) return;

    final parsedType = _tryParseTypeFromPath(p, marker: 'assets/avatar/eyes/');
    if (parsedType != null && map.containsKey(parsedType)) {
      _eyesType = parsedType;
    }

    final bucket = _bucketOf(map, _eyesType);
    if (bucket.isEmpty) {
      cfg = cfg.copyWith(eyes: null);
    } else if (!bucket.contains(cfg.eyes)) {
      cfg = cfg.copyWith(eyes: bucket.first);
    }
  }

  void _setEyesType(String nextType) {
    final map = _eyesTypeMap();
    final bucket = _bucketOf(map, nextType);

    setState(() {
      _eyesType = nextType;
      if (bucket.isNotEmpty && !bucket.contains(cfg.eyes)) {
        cfg = cfg.copyWith(eyes: bucket.first);
      }
    });
  }

  void _setEyesItem(String? next) =>
      setState(() => cfg = cfg.copyWith(eyes: next));

  // ============================================================
  // The rest: each dir has assets/avatar/<dir>/<type>/*.png
  // We’ll source them from catalog.clothes or catalog.accessories (because your loader grouped them).
  // If you later split the catalog, this code still works if the lists include those paths.
  // ============================================================

  // --- CLOTHES-LIST SOURCE (arms/legs/feet/shoulders/hat/helmet/waist) ---
  List<String> get _clothesFlat => widget.catalog.clothes;

  Map<String, List<String>> _armsTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/arms');
  Map<String, List<String>> _legsTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/legs');
  Map<String, List<String>> _feetTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/feet');
  Map<String, List<String>> _shouldersTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/shoulders');
  Map<String, List<String>> _hatTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/hat');
  Map<String, List<String>> _helmetTypeMap() =>
      _typeMapFromPrefix(_clothesFlat, 'assets/avatar/helmet');
  Map<String, List<String>> _waistTypeMap() =>
      _typeMapFromPrefix(widget.catalog.waist, 'assets/avatar/waist');

  List<String> get _beardsFlat => widget.catalog.beards;
  List<String> get _facialFlat => widget.catalog.facial;

  Map<String, List<String>> _beardsTypeMap() =>
      _typeMapFromPrefix(_beardsFlat, 'assets/avatar/beards');
  Map<String, List<String>> _facialTypeMap() =>
      _typeMapFromPrefix(_facialFlat, 'assets/avatar/facial');

  // NOTE: these setters assume you already have these fields in AvatarConfig.
  // If your fields are named slightly different, just rename them:
  // cfg.copyWith(arms: ...), cfg.copyWith(legs: ...), etc.

  void _initArmsFromConfig() => _initDeepNullable(
        map: _armsTypeMap(),
        marker: 'assets/avatar/arms/',
        current: cfg.arms,
        setType: (t) => _armsType = t,
        setValue: (v) => cfg = cfg.copyWith(arms: v),
      );

  void _initLegsFromConfig() => _initDeepNullable(
        map: _legsTypeMap(),
        marker: 'assets/avatar/legs/',
        current: cfg.legs,
        setType: (t) => _legsType = t,
        setValue: (v) => cfg = cfg.copyWith(legs: v),
      );

  void _initFeetFromConfig() => _initDeepNullable(
        map: _feetTypeMap(),
        marker: 'assets/avatar/feet/',
        current: cfg.feet,
        setType: (t) => _feetType = t,
        setValue: (v) => cfg = cfg.copyWith(feet: v),
      );

  void _initShouldersFromConfig() => _initDeepNullable(
        map: _shouldersTypeMap(),
        marker: 'assets/avatar/shoulders/',
        current: cfg.shoulders,
        setType: (t) => _shouldersType = t,
        setValue: (v) => cfg = cfg.copyWith(shoulders: v),
      );

  void _initHatFromConfig() => _initDeepNullable(
        map: _hatTypeMap(),
        marker: 'assets/avatar/hat/',
        current: cfg.hat,
        setType: (t) => _hatType = t,
        setValue: (v) => cfg = cfg.copyWith(hat: v),
      );

  void _initHelmetFromConfig() => _initDeepNullable(
        map: _helmetTypeMap(),
        marker: 'assets/avatar/helmet/',
        current: cfg.helmet,
        setType: (t) => _helmetType = t,
        setValue: (v) => cfg = cfg.copyWith(helmet: v),
      );

  void _initWaistFromConfig() => _initDeepNullable(
        map: _waistTypeMap(),
        marker: 'assets/avatar/waist/',
        current: cfg.waist,
        setType: (t) => _waistType = t,
        setValue: (v) => cfg = cfg.copyWith(waist: v),
      );

  void _initBeardsFromConfig() => _initDeepNullable(
        map: _beardsTypeMap(),
        marker: 'assets/avatar/beards/',
        current: cfg.beards,
        setType: (t) => _beardsType = t,
        setValue: (v) => cfg = cfg.copyWith(beards: v),
      );

  void _initFacialFromConfig() => _initDeepNullable(
        map: _facialTypeMap(),
        marker: 'assets/avatar/facial/',
        current: cfg.facial,
        setType: (t) => _facialType = t,
        setValue: (v) => cfg = cfg.copyWith(facial: v),
      );

  void _initDeepNullable({
    required Map<String, List<String>> map,
    required String marker,
    required String? current,
    required void Function(String type) setType,
    required void Function(String? value) setValue,
  }) {
    if (map.isEmpty) return;

    final types = _typesOf(map);
    var type = types.first;

    if (current != null && current.isNotEmpty) {
      final parsed = _tryParseTypeFromPath(current, marker: marker);
      if (parsed != null && map.containsKey(parsed)) type = parsed;
    }

    setType(type);

    final bucket = _bucketOf(map, type);
    if (bucket.isEmpty) {
      setValue(null);
      return;
    }

    // ✅ si viene null/empty => respetar None
    if (current == null || current.isEmpty) {
      setValue(null);
      return;
    }

// si viene algo pero es inválido => corregimos
    if (!bucket.contains(current)) {
      setValue(bucket.first);
    }
  }

  void _setDeepType({
    required Map<String, List<String>> map,
    required String nextType,
    required void Function(String t) setTypeState,
    required String? currentValue,
    required void Function(String? v) setValue,
  }) {
    final bucket = _bucketOf(map, nextType);

    setState(() {
      setTypeState(nextType);
      if (bucket.isEmpty) {
        setValue(null);
      } else if (currentValue == null || !bucket.contains(currentValue)) {
        setValue(bucket.first);
      }
    });
  }

  // ============================================================
  // UI helpers
  // ============================================================

  /// Sin nombres: solo se muestra el contador "n/total". Únicamente cuando
  /// no hay nada elegido se aclara "Ninguno".
  static String _numLabel(List<String?> list, String? value) =>
      (value == null || value.isEmpty) ? 'Ninguno' : '';

  static String _typeNum(List<String> types, String type) =>
      type.isEmpty ? 'Ninguno' : '';

  static int _indexOf(List<String> list, String v) =>
      list.indexOf(v).clamp(0, list.isEmpty ? 0 : list.length - 1);
  static int _indexOfNullable(List<String?> list, String? v) =>
      list.indexOf(v).clamp(0, list.isEmpty ? 0 : list.length - 1);

  static String _cyclePrev(List<String> list, String current) {
    final i = list.indexOf(current);
    final idx = i < 0 ? 0 : i;
    return list[(idx - 1 + list.length) % list.length];
  }

  static String _cycleNext(List<String> list, String current) {
    final i = list.indexOf(current);
    final idx = i < 0 ? 0 : i;
    return list[(idx + 1) % list.length];
  }

  static String? _cyclePrevNullable(List<String?> list, String? current) {
    final i = list.indexOf(current);
    final idx = i < 0 ? 0 : i;
    return list[(idx - 1 + list.length) % list.length];
  }

  static String? _cycleNextNullable(List<String?> list, String? current) {
    final i = list.indexOf(current);
    final idx = i < 0 ? 0 : i;
    return list[(idx + 1) % list.length];
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final cat = widget.catalog;

    // Body list
    final bodyList = cat.bodyBases;
    final bodyIdle = cat.bodyIdle ?? '';

    // Hair
    final hairMap = _hairTypeMap();
    final hairTypes = _typesOf(hairMap);
    final hairBucket =
        _hairType.isEmpty ? const <String>[] : _bucketOf(hairMap, _hairType);
    final hairListNullable = <String?>[null, ...hairBucket];
    final hairItemValue = _numLabel(hairListNullable, cfg.hair);
    final hairItemCountText = hairListNullable.length <= 1
        ? "0/0"
        : "${_indexOfNullable(hairListNullable, cfg.hair) + 1}/${hairListNullable.length}";

    // Head
    final headMap = _headTypeMap();
    final headTypes = _typesOf(headMap);
    final headBucket =
        _headType.isEmpty ? const <String>[] : _bucketOf(headMap, _headType);
    // Head es obligatorio: sin opción null en el ciclo.
    final headListNullable = <String?>[...headBucket];
    final headItemValue = _numLabel(headListNullable, cfg.head);
    final headItemCountText = headListNullable.isEmpty
        ? "0/0"
        : "${_indexOfNullable(headListNullable, cfg.head) + 1}/${headListNullable.length}";

    // Eyes
    final eyesMap = _eyesTypeMap();
    final eyesTypes = _typesOf(eyesMap);
    final eyesBucket =
        _eyesType.isEmpty ? const <String>[] : _bucketOf(eyesMap, _eyesType);

// ahora nullable como hair/head/otros
    final eyesListNullable = <String?>[null, ...eyesBucket];
    final eyesItemValue = _numLabel(eyesListNullable, cfg.eyes);
    final eyesCountText = eyesListNullable.length <= 1
        ? "0/0"
        : "${_indexOfNullable(eyesListNullable, cfg.eyes) + 1}/${eyesListNullable.length}";

    // Generic for nullable deep parts
    _DeepData deepNullable(
      String type,
      Map<String, List<String>> map,
      String? value,
    ) {
      final types = _typesOf(map);
      final bucket = type.isEmpty ? const <String>[] : _bucketOf(map, type);
      final list = <String?>[null, ...bucket];
      final v = _numLabel(list, value);
      final count = list.length <= 1
          ? "0/0"
          : "${_indexOfNullable(list, value) + 1}/${list.length}";
      return _DeepData(
          types: types,
          bucket: bucket,
          listNullable: list,
          valueLabel: v,
          countText: count);
    }

    final armsD = deepNullable(_armsType, _armsTypeMap(), cfg.arms);
    final legsD = deepNullable(_legsType, _legsTypeMap(), cfg.legs);
    final feetD = deepNullable(_feetType, _feetTypeMap(), cfg.feet);
    final shouldersD =
        deepNullable(_shouldersType, _shouldersTypeMap(), cfg.shoulders);
    final hatD = deepNullable(_hatType, _hatTypeMap(), cfg.hat);
    final helmetD = deepNullable(_helmetType, _helmetTypeMap(), cfg.helmet);
    final waistD = deepNullable(_waistType, _waistTypeMap(), cfg.waist);

    final beardsD = deepNullable(_beardsType, _beardsTypeMap(), cfg.beards);
    final facialD = deepNullable(_facialType, _facialTypeMap(), cfg.facial);

    return PixelScaffold(
      title: 'Creador de personaje',
      bottomBar: PixelButton(
        glyph: PixelGlyphs.save,
        label: 'Guardar como foto de perfil',
        expand: true,
        onPressed: () async {
          final png = await capturePng(_repaintKey, pixelRatio: 4);
          await AvatarStorage.saveAvatarImageLocally(png);
          await AvatarStorage.saveConfig(cfg);
          try {
            await ProfileRepo().updateMyBackground(_background);
          } catch (_) {
            // Sin red: queda guardado local (updateMyBackground lo guarda
            // antes de subirlo).
          }

          if (!context.mounted) return;
          Navigator.pop(context, cfg);
        },
      ),
      body: Column(
        children: [
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelIconButton(
                glyph: PixelGlyphs.arrowLeft,
                tooltip: 'Girar',
                size: 44,
                onPressed: () => setState(() =>
                    cfg = cfg.copyWith(facingRow: (cfg.facingRow - 1 + 4) % 4)),
              ),
              const SizedBox(width: 12),
              PixelCard(
                style: PixelStyle.wood,
                rivets: true,
                padding: const EdgeInsets.all(12),
                child: PixelSlot(
                  padding: EdgeInsets.zero,
                  child: ProfileBackdrop(
                    background: _background,
                    // Solo el personaje se captura (fondo transparente).
                    child: RepaintBoundary(
                      key: _repaintKey,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: AvatarPreview(cfg: cfg, size: 192),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              PixelIconButton(
                glyph: PixelGlyphs.arrowRight,
                tooltip: 'Girar',
                size: 44,
                onPressed: () => setState(() =>
                    cfg = cfg.copyWith(facingRow: (cfg.facingRow + 1) % 4)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                // Fondo del perfil (antes que body y cabeza)
                _RowSingle(
                  child: PixelCycleControl(
                    label: 'Fondo',
                    value: _background == null ? 'Blanco' : '',
                    countText:
                        '${_backgrounds.indexOf(_background) + 1}/${_backgrounds.length}',
                    onPrev: () => _cycleBackground(-1),
                    onNext: () => _cycleBackground(1),
                    onTap: _openBackgroundPicker,
                    showClear: _background != null,
                    onClear: () => setState(() => _background = null),
                  ),
                ),

                // Body (NO clear)
                _RowSingle(
                  child: PixelCycleControl(
                    label: 'Body',
                    value: _numLabel(bodyList, cfg.bodyBase),
                    countText: bodyList.isEmpty
                        ? "0/0"
                        : "${_indexOf(bodyList, cfg.bodyBase) + 1}/${bodyList.length}",
                    onPrev: bodyList.isEmpty
                        ? null
                        : () {
                            final next = _cyclePrev(bodyList, cfg.bodyBase);
                            setState(() => cfg = cfg.copyWith(
                                bodyIdle: bodyIdle, bodyBase: next));
                          },
                    onNext: bodyList.isEmpty
                        ? null
                        : () {
                            final next = _cycleNext(bodyList, cfg.bodyBase);
                            setState(() => cfg = cfg.copyWith(
                                bodyIdle: bodyIdle, bodyBase: next));
                          },
                    onTap: () => _openStripPicker(
                      title: 'Body',
                      items: bodyList,
                      selected: cfg.bodyBase,
                      onSelect: (p) => setState(() =>
                          cfg = cfg.copyWith(bodyIdle: bodyIdle, bodyBase: p)),
                    ),
                    // 🚫 sin clear
                    showClear: false,
                    onClear: null,
                  ),
                ),

                // Head (NO clear)
                _RowSingle(
                  child: PixelDeepPickerControl(
                    title: 'Head',
                    typeLabel: 'Head type',
                    typeValue: _typeNum(headTypes, _headType),
                    typeCountText: headTypes.isEmpty
                        ? "0/0"
                        : "${(headTypes.indexOf(_headType).clamp(0, headTypes.length - 1)) + 1}/${headTypes.length}",
                    onTypePrev: headTypes.length <= 1
                        ? null
                        : () {
                            final i = headTypes.indexOf(_headType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = headTypes[
                                (idx - 1 + headTypes.length) %
                                    headTypes.length];
                            _setHeadType(nextType);
                          },
                    onTypeNext: headTypes.length <= 1
                        ? null
                        : () {
                            final i = headTypes.indexOf(_headType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                headTypes[(idx + 1) % headTypes.length];
                            _setHeadType(nextType);
                          },
                    itemLabel: 'Head',
                    itemValue: headItemValue,
                    itemCountText: headItemCountText,
                    onItemPrev: headListNullable.length <= 1
                        ? null
                        : () => _setHeadItem(
                            _cyclePrevNullable(headListNullable, cfg.head)),
                    onItemNext: headListNullable.length <= 1
                        ? null
                        : () => _setHeadItem(
                            _cycleNextNullable(headListNullable, cfg.head)),
                  ),
                ),

                // Hair (clear -> None)
                _RowSingle(
                  child: PixelDeepPickerControl(
                    title: 'Hair',
                    typeLabel: 'Hair type',
                    typeValue: _typeNum(hairTypes, _hairType),
                    typeCountText: hairTypes.isEmpty
                        ? "0/0"
                        : "${(hairTypes.indexOf(_hairType).clamp(0, hairTypes.length - 1)) + 1}/${hairTypes.length}",
                    onTypePrev: hairTypes.length <= 1
                        ? null
                        : () {
                            final i = hairTypes.indexOf(_hairType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = hairTypes[
                                (idx - 1 + hairTypes.length) %
                                    hairTypes.length];
                            _setHairType(nextType);
                          },
                    onTypeNext: hairTypes.length <= 1
                        ? null
                        : () {
                            final i = hairTypes.indexOf(_hairType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                hairTypes[(idx + 1) % hairTypes.length];
                            _setHairType(nextType);
                          },
                    itemLabel: 'Hair',
                    itemValue: hairItemValue,
                    itemCountText: hairItemCountText,
                    onItemPrev: hairListNullable.length <= 1
                        ? null
                        : () => _setHairItem(
                            _cyclePrevNullable(hairListNullable, cfg.hair)),
                    onItemNext: hairListNullable.length <= 1
                        ? null
                        : () => _setHairItem(
                            _cycleNextNullable(hairListNullable, cfg.hair)),
                    // ✅ agrega botón None (PixelDeepPickerControl)
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(hair: null)),
                  ),
                ),

                // Eyes (type + item) + clear (eyes usa "" como none)
                _RowSingle(
                  child: PixelDeepPickerControl(
                    title: 'Eyes',
                    typeLabel: 'Eyes type',
                    typeValue: _typeNum(eyesTypes, _eyesType),
                    typeCountText: eyesTypes.isEmpty
                        ? "0/0"
                        : "${(eyesTypes.indexOf(_eyesType).clamp(0, eyesTypes.length - 1)) + 1}/${eyesTypes.length}",
                    onTypePrev: eyesTypes.length <= 1
                        ? null
                        : () {
                            final i = eyesTypes.indexOf(_eyesType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = eyesTypes[
                                (idx - 1 + eyesTypes.length) %
                                    eyesTypes.length];
                            _setEyesType(nextType);
                          },
                    onTypeNext: eyesTypes.length <= 1
                        ? null
                        : () {
                            final i = eyesTypes.indexOf(_eyesType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                eyesTypes[(idx + 1) % eyesTypes.length];
                            _setEyesType(nextType);
                          },
                    itemLabel: 'Eyes',
                    itemValue: eyesItemValue,
                    itemCountText: eyesCountText,
                    onItemPrev: eyesListNullable.length <= 1
                        ? null
                        : () => _setEyesItem(
                            _cyclePrevNullable(eyesListNullable, cfg.eyes)),
                    onItemNext: eyesListNullable.length <= 1
                        ? null
                        : () => _setEyesItem(
                            _cycleNextNullable(eyesListNullable, cfg.eyes)),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(eyes: null)),
                  ),
                ),

                // ===== Deep selectors (todos clear -> null) =====
                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Beards',
                    typeLabel: 'Beards type',
                    typeValue: _beardsType.isEmpty ? 'None' : _beardsType,
                    data: beardsD,
                    onTypePrev: beardsD.types.length <= 1
                        ? null
                        : () {
                            final i = beardsD.types.indexOf(_beardsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = beardsD.types[
                                (idx - 1 + beardsD.types.length) %
                                    beardsD.types.length];
                            _setDeepType(
                              map: _beardsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _beardsType = t,
                              currentValue: cfg.beards,
                              setValue: (v) => cfg = cfg.copyWith(beards: v),
                            );
                          },
                    onTypeNext: beardsD.types.length <= 1
                        ? null
                        : () {
                            final i = beardsD.types.indexOf(_beardsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                beardsD.types[(idx + 1) % beardsD.types.length];
                            _setDeepType(
                              map: _beardsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _beardsType = t,
                              currentValue: cfg.beards,
                              setValue: (v) => cfg = cfg.copyWith(beards: v),
                            );
                          },
                    onItemPrev: beardsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              beards: _cyclePrevNullable(
                                  beardsD.listNullable, cfg.beards),
                            )),
                    onItemNext: beardsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              beards: _cycleNextNullable(
                                  beardsD.listNullable, cfg.beards),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(beards: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Facial',
                    typeLabel: 'Facial type',
                    typeValue: _facialType.isEmpty ? 'None' : _facialType,
                    data: facialD,
                    onTypePrev: facialD.types.length <= 1
                        ? null
                        : () {
                            final i = facialD.types.indexOf(_facialType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = facialD.types[
                                (idx - 1 + facialD.types.length) %
                                    facialD.types.length];
                            _setDeepType(
                              map: _facialTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _facialType = t,
                              currentValue: cfg.facial,
                              setValue: (v) => cfg = cfg.copyWith(facial: v),
                            );
                          },
                    onTypeNext: facialD.types.length <= 1
                        ? null
                        : () {
                            final i = facialD.types.indexOf(_facialType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                facialD.types[(idx + 1) % facialD.types.length];
                            _setDeepType(
                              map: _facialTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _facialType = t,
                              currentValue: cfg.facial,
                              setValue: (v) => cfg = cfg.copyWith(facial: v),
                            );
                          },
                    onItemPrev: facialD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              facial: _cyclePrevNullable(
                                  facialD.listNullable, cfg.facial),
                            )),
                    onItemNext: facialD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              facial: _cycleNextNullable(
                                  facialD.listNullable, cfg.facial),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(facial: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Shoulders',
                    typeLabel: 'Shoulders type',
                    typeValue: _shouldersType.isEmpty ? 'None' : _shouldersType,
                    data: shouldersD,
                    onTypePrev: shouldersD.types.length <= 1
                        ? null
                        : () {
                            final i = shouldersD.types.indexOf(_shouldersType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = shouldersD.types[
                                (idx - 1 + shouldersD.types.length) %
                                    shouldersD.types.length];
                            _setDeepType(
                              map: _shouldersTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _shouldersType = t,
                              currentValue: cfg.shoulders,
                              setValue: (v) => cfg = cfg.copyWith(shoulders: v),
                            );
                          },
                    onTypeNext: shouldersD.types.length <= 1
                        ? null
                        : () {
                            final i = shouldersD.types.indexOf(_shouldersType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = shouldersD
                                .types[(idx + 1) % shouldersD.types.length];
                            _setDeepType(
                              map: _shouldersTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _shouldersType = t,
                              currentValue: cfg.shoulders,
                              setValue: (v) => cfg = cfg.copyWith(shoulders: v),
                            );
                          },
                    onItemPrev: shouldersD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              shoulders: _cyclePrevNullable(
                                  shouldersD.listNullable, cfg.shoulders),
                            )),
                    onItemNext: shouldersD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              shoulders: _cycleNextNullable(
                                  shouldersD.listNullable, cfg.shoulders),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(shoulders: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Arms',
                    typeLabel: 'Arms type',
                    typeValue: _armsType.isEmpty ? 'None' : _armsType,
                    data: armsD,
                    onTypePrev: armsD.types.length <= 1
                        ? null
                        : () {
                            final i = armsD.types.indexOf(_armsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = armsD.types[
                                (idx - 1 + armsD.types.length) %
                                    armsD.types.length];
                            _setDeepType(
                              map: _armsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _armsType = t,
                              currentValue: cfg.arms,
                              setValue: (v) => cfg = cfg.copyWith(arms: v),
                            );
                          },
                    onTypeNext: armsD.types.length <= 1
                        ? null
                        : () {
                            final i = armsD.types.indexOf(_armsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                armsD.types[(idx + 1) % armsD.types.length];
                            _setDeepType(
                              map: _armsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _armsType = t,
                              currentValue: cfg.arms,
                              setValue: (v) => cfg = cfg.copyWith(arms: v),
                            );
                          },
                    onItemPrev: armsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              arms: _cyclePrevNullable(
                                  armsD.listNullable, cfg.arms),
                            )),
                    onItemNext: armsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              arms: _cycleNextNullable(
                                  armsD.listNullable, cfg.arms),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(arms: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Legs',
                    typeLabel: 'Legs type',
                    typeValue: _legsType.isEmpty ? 'None' : _legsType,
                    data: legsD,
                    onTypePrev: legsD.types.length <= 1
                        ? null
                        : () {
                            final i = legsD.types.indexOf(_legsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = legsD.types[
                                (idx - 1 + legsD.types.length) %
                                    legsD.types.length];
                            _setDeepType(
                              map: _legsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _legsType = t,
                              currentValue: cfg.legs,
                              setValue: (v) => cfg = cfg.copyWith(legs: v),
                            );
                          },
                    onTypeNext: legsD.types.length <= 1
                        ? null
                        : () {
                            final i = legsD.types.indexOf(_legsType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                legsD.types[(idx + 1) % legsD.types.length];
                            _setDeepType(
                              map: _legsTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _legsType = t,
                              currentValue: cfg.legs,
                              setValue: (v) => cfg = cfg.copyWith(legs: v),
                            );
                          },
                    onItemPrev: legsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              legs: _cyclePrevNullable(
                                  legsD.listNullable, cfg.legs),
                            )),
                    onItemNext: legsD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              legs: _cycleNextNullable(
                                  legsD.listNullable, cfg.legs),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(legs: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Feet',
                    typeLabel: 'Feet type',
                    typeValue: _feetType.isEmpty ? 'None' : _feetType,
                    data: feetD,
                    onTypePrev: feetD.types.length <= 1
                        ? null
                        : () {
                            final i = feetD.types.indexOf(_feetType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = feetD.types[
                                (idx - 1 + feetD.types.length) %
                                    feetD.types.length];
                            _setDeepType(
                              map: _feetTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _feetType = t,
                              currentValue: cfg.feet,
                              setValue: (v) => cfg = cfg.copyWith(feet: v),
                            );
                          },
                    onTypeNext: feetD.types.length <= 1
                        ? null
                        : () {
                            final i = feetD.types.indexOf(_feetType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                feetD.types[(idx + 1) % feetD.types.length];
                            _setDeepType(
                              map: _feetTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _feetType = t,
                              currentValue: cfg.feet,
                              setValue: (v) => cfg = cfg.copyWith(feet: v),
                            );
                          },
                    onItemPrev: feetD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              feet: _cyclePrevNullable(
                                  feetD.listNullable, cfg.feet),
                            )),
                    onItemNext: feetD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              feet: _cycleNextNullable(
                                  feetD.listNullable, cfg.feet),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(feet: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Hat',
                    typeLabel: 'Hat type',
                    typeValue: _hatType.isEmpty ? 'None' : _hatType,
                    data: hatD,
                    onTypePrev: hatD.types.length <= 1
                        ? null
                        : () {
                            final i = hatD.types.indexOf(_hatType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = hatD.types[
                                (idx - 1 + hatD.types.length) %
                                    hatD.types.length];
                            _setDeepType(
                              map: _hatTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _hatType = t,
                              currentValue: cfg.hat,
                              setValue: (v) => cfg = cfg.copyWith(hat: v),
                            );
                          },
                    onTypeNext: hatD.types.length <= 1
                        ? null
                        : () {
                            final i = hatD.types.indexOf(_hatType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                hatD.types[(idx + 1) % hatD.types.length];
                            _setDeepType(
                              map: _hatTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _hatType = t,
                              currentValue: cfg.hat,
                              setValue: (v) => cfg = cfg.copyWith(hat: v),
                            );
                          },
                    onItemPrev: hatD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              hat: _cyclePrevNullable(
                                  hatD.listNullable, cfg.hat),
                            )),
                    onItemNext: hatD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              hat: _cycleNextNullable(
                                  hatD.listNullable, cfg.hat),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(hat: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Helmet',
                    typeLabel: 'Helmet type',
                    typeValue: _helmetType.isEmpty ? 'None' : _helmetType,
                    data: helmetD,
                    onTypePrev: helmetD.types.length <= 1
                        ? null
                        : () {
                            final i = helmetD.types.indexOf(_helmetType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = helmetD.types[
                                (idx - 1 + helmetD.types.length) %
                                    helmetD.types.length];
                            _setDeepType(
                              map: _helmetTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _helmetType = t,
                              currentValue: cfg.helmet,
                              setValue: (v) => cfg = cfg.copyWith(helmet: v),
                            );
                          },
                    onTypeNext: helmetD.types.length <= 1
                        ? null
                        : () {
                            final i = helmetD.types.indexOf(_helmetType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                helmetD.types[(idx + 1) % helmetD.types.length];
                            _setDeepType(
                              map: _helmetTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _helmetType = t,
                              currentValue: cfg.helmet,
                              setValue: (v) => cfg = cfg.copyWith(helmet: v),
                            );
                          },
                    onItemPrev: helmetD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              helmet: _cyclePrevNullable(
                                  helmetD.listNullable, cfg.helmet),
                            )),
                    onItemNext: helmetD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              helmet: _cycleNextNullable(
                                  helmetD.listNullable, cfg.helmet),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(helmet: null)),
                  ),
                ),

                _RowSingle(
                  child: _buildDeepNullableUI(
                    title: 'Waist',
                    typeLabel: 'Waist type',
                    typeValue: _waistType.isEmpty ? 'None' : _waistType,
                    data: waistD,
                    onTypePrev: waistD.types.length <= 1
                        ? null
                        : () {
                            final i = waistD.types.indexOf(_waistType);
                            final idx = i < 0 ? 0 : i;
                            final nextType = waistD.types[
                                (idx - 1 + waistD.types.length) %
                                    waistD.types.length];
                            _setDeepType(
                              map: _waistTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _waistType = t,
                              currentValue: cfg.waist,
                              setValue: (v) => cfg = cfg.copyWith(waist: v),
                            );
                          },
                    onTypeNext: waistD.types.length <= 1
                        ? null
                        : () {
                            final i = waistD.types.indexOf(_waistType);
                            final idx = i < 0 ? 0 : i;
                            final nextType =
                                waistD.types[(idx + 1) % waistD.types.length];
                            _setDeepType(
                              map: _waistTypeMap(),
                              nextType: nextType,
                              setTypeState: (t) => _waistType = t,
                              currentValue: cfg.waist,
                              setValue: (v) => cfg = cfg.copyWith(waist: v),
                            );
                          },
                    onItemPrev: waistD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              waist: _cyclePrevNullable(
                                  waistD.listNullable, cfg.waist),
                            )),
                    onItemNext: waistD.listNullable.length <= 1
                        ? null
                        : () => setState(() => cfg = cfg.copyWith(
                              waist: _cycleNextNullable(
                                  waistD.listNullable, cfg.waist),
                            )),
                    showClear: true,
                    onClear: () =>
                        setState(() => cfg = cfg.copyWith(waist: null)),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // helper UI builder for deep nullable parts (Type+Item)
  Widget _buildDeepNullableUI({
    required String title,
    required String typeLabel,
    required String typeValue,
    required _DeepData data,
    required VoidCallback? onTypePrev,
    required VoidCallback? onTypeNext,
    required VoidCallback? onItemPrev,
    required VoidCallback? onItemNext,
    required bool? showClear,
    required VoidCallback? onClear,
  }) {
    return PixelDeepPickerControl(
      title: title,
      typeLabel: typeLabel,
      typeValue: _typeNum(data.types, typeValue == 'None' ? '' : typeValue),
      typeCountText: data.types.isEmpty
          ? "0/0"
          : "${(data.types.indexOf(typeValue).clamp(0, data.types.length - 1)) + 1}/${data.types.length}",
      onTypePrev: onTypePrev,
      onTypeNext: onTypeNext,
      itemLabel: title,
      itemValue: data.valueLabel,
      itemCountText: data.countText,
      onItemPrev: onItemPrev,
      onItemNext: onItemNext,
      showClear: true,
      onClear: () => setState(() {
        switch (title) {
          case 'Arms':
            cfg = cfg.copyWith(arms: null);
            break;
          case 'Legs':
            cfg = cfg.copyWith(legs: null);
            break;
          case 'Feet':
            cfg = cfg.copyWith(feet: null);
            break;
          case 'Shoulders':
            cfg = cfg.copyWith(shoulders: null);
            break;
          case 'Hat':
            cfg = cfg.copyWith(hat: null);
            break;
          case 'Helmet':
            cfg = cfg.copyWith(helmet: null);
            break;
          case 'Waist':
            cfg = cfg.copyWith(waist: null);
            break;
          case 'Beards':
            cfg = cfg.copyWith(beards: null);
            break;
          case 'Facial':
            cfg = cfg.copyWith(facial: null);
            break;
        }
      }),
    );
  }

  Future<void> _openStripPicker({
    required String title,
    required List<String> items,
    required String selected,
    required ValueChanged<String> onSelect,
  }) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => _StripPicker(
        title: title,
        items: items,
        selected: selected,
        onSelect: (p) {
          Navigator.pop(context);
          onSelect(p);
        },
      ),
    );
  }
}

/// Grilla de miniaturas para elegir el fondo del perfil.
class _BackgroundPicker extends StatelessWidget {
  const _BackgroundPicker({required this.selected, required this.onSelect});

  final PixelBackground? selected;
  final ValueChanged<PixelBackground?> onSelect;

  @override
  Widget build(BuildContext context) {
    const options = _AvatarEditorScreenState._backgrounds;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Fondo', style: PixelFonts.title(size: 12)),
            const SizedBox(height: 12),
            Flexible(
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  for (final bg in options)
                    GestureDetector(
                      onTap: () => onSelect(bg),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: bg == selected
                                ? PixelColors.gold
                                : PixelColors.woodDark,
                            width: bg == selected ? 4 : 2,
                          ),
                        ),
                        child: ProfileBackdrop(
                          background: bg,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// tiny struct for deep nullable UI counts
class _DeepData {
  final List<String> types;
  final List<String> bucket;
  final List<String?> listNullable;
  final String valueLabel;
  final String countText;

  const _DeepData({
    required this.types,
    required this.bucket,
    required this.listNullable,
    required this.valueLabel,
    required this.countText,
  });
}

/// Fila del editor: panel de pergamino centrado con ancho acotado.
class _RowSingle extends StatelessWidget {
  final Widget child;
  const _RowSingle({required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: PixelCard(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// Picker horizontal tipo "inventario" (se abre tocando el valor de Body).
class _StripPicker extends StatelessWidget {
  final String title;
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelect;

  const _StripPicker({
    required this.title,
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Column(
        children: [
          Text(title.toUpperCase(), style: PixelFonts.title(size: 11)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final p = items[i];
                final isSel = p == selected;
                return Align(
                  alignment: Alignment.topCenter,
                  child: PixelCard(
                    style: isSel ? PixelStyle.gold : PixelStyle.parchment,
                    shadow: 3,
                    padding: const EdgeInsets.all(4),
                    onTap: () => onSelect(p),
                    child: PixelSlot(
                      padding: EdgeInsets.zero,
                      child: SpriteCell(
                        assetPath: p,
                        col: 0,
                        row: 2,
                        size: 96,
                        cellWidthPx: 64,
                        cellHeightPx: 64,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
