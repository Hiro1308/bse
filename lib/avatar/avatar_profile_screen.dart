import 'dart:io';
import 'package:flutter/material.dart';
import 'avatar_assets.dart';
import 'avatar_model.dart';
import 'avatar_storage.dart';
import 'avatar_editor_screen.dart';
import 'avatar_preview.dart';

class AvatarProfileScreen extends StatefulWidget {
  const AvatarProfileScreen({super.key});

  @override
  State<AvatarProfileScreen> createState() => _AvatarProfileScreenState();
}

class _AvatarProfileScreenState extends State<AvatarProfileScreen> {
  AvatarCatalog? catalog;
  AvatarConfig? cfg;
  String? avatarImagePath;

  @override
  void initState() {
    super.initState();
    _loadEnsureOnce();
  }

  /// 🔒 Crea y guarda el default SOLO si no existe config
  Future<void> _loadEnsureOnce() async {
    final c = await AvatarAssets.load();

    var loadedCfg = await AvatarStorage.loadConfig();
    final imgPath = await AvatarStorage.loadAvatarImagePath();

    // 1) si no existe config -> crear default y guardar
    if (loadedCfg == null) {
      loadedCfg = _defaultConfig(c);
      await AvatarStorage.saveConfig(loadedCfg);
    } else {
      // 2) MIGRACIÓN: si existe pero viene sin head (viejo) -> setear default head y guardar
      if (loadedCfg.head == null) {
        final defaultHead =
            _firstFromFlat(c.heads); // agarro el primer png de head real
        if (defaultHead != null) {
          loadedCfg = loadedCfg.copyWith(head: defaultHead);
          await AvatarStorage.saveConfig(loadedCfg);
        }
      }
    }

    setState(() {
      catalog = c;
      cfg = loadedCfg;
      avatarImagePath = imgPath;
    });
  }

  static String? _firstFromFlat(List<String> list) =>
      list.isEmpty ? null : (list.toList()..sort()).first;

  // ============================================================
  // DEFAULT CONFIG (solo se usa la primera vez)
  // ============================================================

  AvatarConfig _defaultConfig(AvatarCatalog c) {
    final bodyIdle = c.bodyIdle ?? "";
    final bodyBase = c.bodyBases.isNotEmpty ? c.bodyBases.first : "";
    final defaultHead = _firstFromFlat(c.heads);

    return AvatarConfig(
      bodyGender: "neutral",
      bodyIdle: bodyIdle,
      bodyBase: bodyBase,
      head: defaultHead,
      hair: null,
      arms: null,
      legs: null,
      feet: null,
      shoulders: null,
      hat: null,
      helmet: null,
      waist: null,
      beards: null,
      facial: null,
      eyes: null,
      clothes: null,
      facingRow: 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (catalog == null || cfg == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final hasFile =
        avatarImagePath != null && File(avatarImagePath!).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil (BSE)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white12),
              ),
              child: hasFile
                  ? Image.file(
                      File(avatarImagePath!),
                      width: 200,
                      height: 200,
                      filterQuality: FilterQuality.none,
                    )
                  : AvatarPreview(cfg: cfg!, size: 200),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Editar personaje'),
              onPressed: () async {
                final stored = await AvatarStorage.loadConfig();
                final initial = stored ?? cfg!; // fallback por si algo raro

                final updated = await Navigator.push<AvatarConfig>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AvatarEditorScreen(
                      catalog: catalog!,
                      initial: initial,
                    ),
                  ),
                );

                if (updated != null) {
                  final imgPath = await AvatarStorage.loadAvatarImagePath();
                  setState(() {
                    cfg = updated;
                    avatarImagePath = imgPath;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
