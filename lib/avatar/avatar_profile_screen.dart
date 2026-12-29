import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'avatar_assets.dart';
import 'avatar_model.dart';
import 'avatar_storage.dart';
import 'avatar_editor_screen.dart';
import 'avatar_preview.dart';
import 'avatar_head_icon.dart';
import 'profile_backdrop.dart';
import 'package:bse/shared/backgrounds.dart';
import 'package:bse/data/models/user_profile.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/features/profile/bank_accounts.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class AvatarProfileScreen extends StatefulWidget {
  const AvatarProfileScreen({super.key});

  /// Última subida del avatar a Supabase. La vista previa del perfil la
  /// espera antes de recargarse, para no mostrar el personaje viejo.
  static Future<void> pendingUpload = Future.value();

  @override
  State<AvatarProfileScreen> createState() => _AvatarProfileScreenState();
}

class _AvatarProfileScreenState extends State<AvatarProfileScreen> {
  AvatarCatalog? catalog;
  AvatarConfig? cfg;
  String? avatarImagePath;
  PixelBackground? background;
  final _profileRepo = ProfileRepo();

  @override
  void initState() {
    super.initState();
    _loadEnsureOnce();
  }

  /// 🔒 Crea y guarda el default SOLO si no existe config
  Future<void> _loadEnsureOnce() async {
    // Trae el avatar de Supabase si este dispositivo no tiene uno (y viceversa).
    await _profileRepo.syncAvatar();
    final c = await AvatarAssets.load();

    var loadedCfg = await AvatarStorage.loadConfig();
    final imgPath = await AvatarStorage.loadAvatarImagePath();
    // Primero la copia local (rápido); después la remota, por si cambió en
    // otro dispositivo.
    final localBg = await ProfileBackgroundStorage.load();
    _profileRepo.getMyBackground().then((bg) {
      if (mounted && bg != background) setState(() => background = bg);
    });

    // 1) si no existe config -> crear default y guardar
    if (loadedCfg == null) {
      loadedCfg = _defaultConfig(c);
      await AvatarStorage.saveConfig(loadedCfg);
      _pushAvatar(loadedCfg);
    } else {
      // 2) MIGRACIÓN: si existe pero viene sin head (viejo) -> setear default head y guardar
      if (loadedCfg.head == null) {
        final defaultHead = _defaultHead(c);
        if (defaultHead != null) {
          loadedCfg = loadedCfg.copyWith(head: defaultHead);
          await AvatarStorage.saveConfig(loadedCfg);
          _pushAvatar(loadedCfg);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      catalog = c;
      cfg = loadedCfg;
      avatarImagePath = imgPath;
      background = localBg;
    });
  }

  /// Sube el avatar a Supabase para que los demás vean tu ícono.
  /// Si falla (sin red), se reintenta la próxima vez vía syncAvatar.
  void _pushAvatar(AvatarConfig c) {
    AvatarProfileScreen.pendingUpload =
        _profileRepo.updateMyAvatarConfig(c).catchError((_) {});
  }

  // Personaje por defecto: cuerpo y cabeza humana color amber, nada más.
  static const _defaultBodyPath = 'assets/avatar/body/amber.png';
  static const _defaultHeadPath = 'assets/avatar/head/human/amber.png';

  /// El default si existe en el catálogo; si no, el primero disponible.
  static String? _defaultHead(AvatarCatalog c) =>
      c.heads.contains(_defaultHeadPath)
          ? _defaultHeadPath
          : _firstFromFlat(c.heads);

  static String _defaultBody(AvatarCatalog c) =>
      c.bodyBases.contains(_defaultBodyPath)
          ? _defaultBodyPath
          : (c.bodyBases.isNotEmpty ? c.bodyBases.first : '');

  static String? _firstFromFlat(List<String> list) =>
      list.isEmpty ? null : (list.toList()..sort()).first;

  // ============================================================
  // DEFAULT CONFIG (solo se usa la primera vez)
  // ============================================================

  AvatarConfig _defaultConfig(AvatarCatalog c) {
    final bodyIdle = c.bodyIdle ?? "";
    final bodyBase = _defaultBody(c);
    final defaultHead = _defaultHead(c);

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
      return const PixelScaffold(
        title: 'Editar perfil',
        body: PixelLoadingView(label: 'Preparando personaje…'),
      );
    }

    final hasFile =
        avatarImagePath != null && File(avatarImagePath!).existsSync();

    return PixelScaffold(
      title: 'Editar perfil',
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixelCard(
                style: PixelStyle.wood,
                rivets: true,
                padding: const EdgeInsets.all(14),
                child: PixelSlot(
                  padding: EdgeInsets.zero,
                  child: ProfileBackdrop(
                    background: background,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: hasFile
                          ? Image.file(
                              File(avatarImagePath!),
                              width: 192,
                              height: 192,
                              filterQuality: FilterQuality.none,
                            )
                          : AvatarPreview(cfg: cfg!, size: 192),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PixelButton(
                glyph: PixelGlyphs.edit,
                label: 'Editar personaje',
                onPressed: () async {
                  final stored = await AvatarStorage.loadConfig();
                  final initial = stored ?? cfg!; // fallback por si algo raro
                  if (!context.mounted) return;

                  final updated = await Navigator.push<AvatarConfig>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AvatarEditorScreen(
                        catalog: catalog!,
                        initial: initial,
                        initialBackground: background,
                      ),
                    ),
                  );

                  if (updated != null) {
                    _pushAvatar(updated);
                    final imgPath = await AvatarStorage.loadAvatarImagePath();
                    final bg = await ProfileBackgroundStorage.load();
                    // El PNG se sobrescribe con el mismo path: sacarlo del
                    // image cache para que Image.file muestre la versión nueva.
                    if (imgPath != null) {
                      await FileImage(File(imgPath)).evict();
                    }
                    if (!mounted) return;
                    setState(() {
                      cfg = updated;
                      avatarImagePath = imgPath;
                      background = bg;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _DisplayNameCard(avatar: cfg),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: const BankAccountsEditorCard(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta para editar tus datos: nombre, bio, género y fecha de nacimiento.
class _DisplayNameCard extends StatefulWidget {
  const _DisplayNameCard({required this.avatar});

  final AvatarConfig? avatar;

  @override
  State<_DisplayNameCard> createState() => _DisplayNameCardState();
}

class _DisplayNameCardState extends State<_DisplayNameCard> {
  final _repo = ProfileRepo();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  Gender? _gender;
  DateTime? _birth;

  UserProfile? _saved;
  bool _loading = true;
  bool _saving = false;
  String? _msg;
  bool _msgOk = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onChanged);
    _bio.addListener(_onChanged);
    _load();
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _apply(UserProfile? p) {
    _saved = p;
    _name.text = p?.displayName ?? '';
    _bio.text = p?.bio ?? '';
    _gender = p?.gender;
    _birth = p?.birthDate;
  }

  Future<void> _load() async {
    try {
      final p = await _repo.getMyProfile();
      if (!mounted) return;
      setState(() {
        _apply(p);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _msg = 'No se pudo cargar el perfil: $e';
        _msgOk = false;
      });
    }
  }

  bool get _dirty {
    final s = _saved;
    return _name.text.trim() != (s?.displayName ?? '').trim() ||
        _bio.text.trim() != (s?.bio ?? '').trim() ||
        _gender != s?.gender ||
        UserProfile.dateToDb(_birth) != UserProfile.dateToDb(s?.birthDate);
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendar,
      helpText: 'Fecha de nacimiento',
    );
    if (picked != null) setState(() => _birth = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      final p = await _repo.updateMyDetails(
        displayName: _name.text,
        bio: _bio.text,
        gender: _gender,
        birthDate: _birth,
      );
      if (!mounted) return;
      setState(() {
        _apply(p);
        _msg = 'Perfil guardado';
        _msgOk = true;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _msg = e.message.toString();
        _msgOk = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _msg = 'No se pudo guardar: $e';
        _msgOk = false;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const PixelCard(
        title: 'Tus datos',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: PixelLoader()),
        ),
      );
    }

    final age = UserProfile.ageFrom(_birth);

    return PixelCard(
      title: 'Tus datos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarHeadIcon(config: widget.avatar, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Así te ven los demás',
                  style: PixelFonts.body(size: 20, color: PixelColors.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            maxLength: ProfileRepo.maxNameLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Tu nombre',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bio,
            maxLength: UserProfile.maxBioLength,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Bio',
              hintText: 'Contá algo sobre vos',
            ),
          ),
          const SizedBox(height: 8),
          const PixelSectionTitle('Género'),
          PixelSegmented<Gender?>(
            options: [for (final g in Gender.values) (g, g.label)],
            selected: _gender,
            onChanged: (g) => setState(() => _gender = g == _gender ? null : g),
          ),
          const SizedBox(height: 14),
          const PixelSectionTitle('Nacimiento'),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  glyph: PixelGlyphs.cake,
                  label: _birth == null
                      ? 'Elegir fecha'
                      : UserProfile.formatDate(_birth!),
                  style: PixelStyle.parchment,
                  expand: true,
                  onPressed: _pickBirth,
                ),
              ),
              if (_birth != null) ...[
                const SizedBox(width: 8),
                PixelIconButton(
                  tooltip: 'Quitar fecha',
                  glyph: PixelGlyphs.close,
                  style: PixelStyle.parchment,
                  onPressed: () => setState(() => _birth = null),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          PixelStatTile(
            label: 'Edad',
            value: age == null ? '—' : '$age años',
          ),
          if (_msg != null)
            PixelNotice(
              _msg!,
              kind: _msgOk ? PixelNoticeKind.success : PixelNoticeKind.error,
              margin: const EdgeInsets.only(top: 10),
            ),
          const SizedBox(height: 12),
          PixelButton(
            glyph: PixelGlyphs.check,
            label: 'Guardar perfil',
            expand: true,
            loading: _saving,
            onPressed: _dirty && !_saving ? _save : null,
          ),
        ],
      ),
    );
  }
}
