import 'package:material_ui/material_ui.dart';
import 'package:bse/avatar/profile_backdrop.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/avatar/avatar_preview.dart';
import 'package:bse/avatar/avatar_profile_screen.dart';
import 'package:bse/core/supabase.dart';
import 'package:bse/data/models/user_profile.dart';
import 'package:bse/data/repos/profile_repo.dart';
import 'package:bse/features/profile/bank_accounts.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

/// Abre el perfil público de [userId].
void openUserProfile(BuildContext context, String userId) {
  if (userId.isEmpty) return;
  context.push('/users/$userId');
}

/// Perfil de solo lectura de cualquier usuario: avatar, nombre, bio,
/// género, edad y fecha de nacimiento.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<UserProfile?> _future = ProfileRepo().getProfile(widget.userId);

  bool get _isMe => widget.userId == AppSupabase.uid;

  Future<void> _editMine() async {
    await context.push('/avatar');
    await AvatarProfileScreen.pendingUpload;
    if (!mounted) return;
    setState(() {
      _future = ProfileRepo().getProfile(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const PixelScaffold(
            title: 'Perfil',
            body: PixelLoadingView(label: 'Buscando aventurero…'),
          );
        }
        if (snap.hasError) {
          return PixelScaffold(
            title: 'Perfil',
            body: Center(
              child: PixelNotice(
                'No se pudo cargar el perfil: ${snap.error}',
                kind: PixelNoticeKind.error,
                margin: const EdgeInsets.all(16),
              ),
            ),
          );
        }
        final p = snap.data;
        if (p == null) {
          return const PixelScaffold(
            title: 'Perfil',
            body: Center(
              child: PixelNotice(
                'Este perfil no existe',
                margin: EdgeInsets.all(16),
              ),
            ),
          );
        }
        return PixelScaffold(
          title: _isMe ? 'Tu perfil' : 'Perfil',
          body: _ProfileBody(
            profile: p,
            isMe: _isMe,
            onEdit: _isMe ? _editMine : null,
          ),
        );
      },
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile, required this.isMe, this.onEdit});

  final UserProfile profile;
  final bool isMe;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final age = p.age;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PixelCard(
                  style: PixelStyle.wood,
                  rivets: true,
                  padding: const EdgeInsets.all(14),
                  child: PixelSlot(
                    padding: EdgeInsets.zero,
                    child: ProfileBackdrop(
                      background: p.background,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: p.avatar == null
                            ? const SizedBox(
                                width: 160,
                                height: 160,
                                child: Center(
                                  child: PixelGlyph(PixelGlyphs.bang, size: 40),
                                ),
                              )
                            : AvatarPreview(cfg: p.avatar!, size: 160),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                p.displayName,
                textAlign: TextAlign.center,
                style: PixelFonts.title(
                    size: 16, color: PixelColors.cream, shadow: true),
              ),
              if (onEdit != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Así te ven los demás',
                  textAlign: TextAlign.center,
                  style: PixelFonts.body(size: 20, color: PixelColors.cream),
                ),
                const SizedBox(height: 12),
                PixelButton(
                  glyph: PixelGlyphs.edit,
                  label: 'Editar perfil',
                  expand: true,
                  onPressed: onEdit,
                ),
              ],
              const SizedBox(height: 16),
              PixelCard(
                title: 'Bio',
                child: Text(
                  p.bio ?? (isMe ? 'Todavía no escribiste tu bio' : 'Sin bio'),
                  style: PixelFonts.body(
                    size: 22,
                    color:
                        p.bio == null ? PixelColors.inkMuted : PixelColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PixelCard(
                title: 'Datos',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: PixelStatTile(
                            label: 'Género',
                            value: p.gender?.label ?? '—',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PixelStatTile(
                            label: 'Edad',
                            value: age == null ? '—' : '$age años',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PixelStatTile(
                      label: 'Nacimiento',
                      value: p.birthDate == null
                          ? '—'
                          : UserProfile.formatDate(p.birthDate!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              BankAccountsCard(
                accounts: p.bankAccounts,
                emptyText: isMe
                    ? 'Todavía no agregaste cuentas de banco'
                    : 'Sin cuentas de banco',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
