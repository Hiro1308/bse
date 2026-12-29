import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/core/format.dart';
import 'package:bse/data/repos/friend_balances_repo.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

const _owesColor = PixelColors.hp; // le debés
const _owedColor = PixelColors.herbDark; // te debe

String _phrase(double amount, String name) => amount < 0
    ? 'Le debés ${Fmt.money(-amount)}'
    : '$name te debe ${Fmt.money(amount)}';

/// Sección "Saldos": cuánto le debés (o te debe) cada persona, sumando todos
/// los grupos. Tocá una persona para ver el desglose por grupo.
class FriendBalancesSection extends StatelessWidget {
  const FriendBalancesSection({super.key, required this.future});

  final Future<List<PersonBalance>> future;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PersonBalance>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: PixelLoader()),
          );
        }
        if (snap.hasError) {
          return PixelNotice(
            'No se pudieron calcular los saldos: ${snap.error}',
            kind: PixelNoticeKind.error,
          );
        }
        final people = snap.data ?? const [];
        if (people.isEmpty) {
          return const PixelNotice('Estás al día con todos');
        }

        final iOwe =
            people.where((p) => p.total < 0).fold(0.0, (s, p) => s - p.total);
        final owedToMe =
            people.where((p) => p.total > 0).fold(0.0, (s, p) => s + p.total);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: PixelStatTile(
                    label: 'Debés',
                    value: Fmt.money(iOwe),
                    valueColor: iOwe > 0 ? _owesColor : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PixelStatTile(
                    label: 'Te deben',
                    value: Fmt.money(owedToMe),
                    valueColor: owedToMe > 0 ? _owedColor : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final p in people)
              PixelCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                onTap: () => _openBreakdown(context, p),
                child: PixelListTile(
                  leading:
                      UserHeadIcon(userId: p.userId, name: p.name, size: 36),
                  title: p.name,
                  subtitle: p.groups.length == 1
                      ? p.groups.first.groupName
                      : '${p.groups.length} grupos',
                  trailing: Text(
                    p.total < 0
                        ? '-${Fmt.money(-p.total)}'
                        : '+${Fmt.money(p.total)}',
                    style: PixelFonts.title(
                      size: 10,
                      color: p.total < 0 ? _owesColor : _owedColor,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _openBreakdown(BuildContext context, PersonBalance p) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _BreakdownSheet(person: p),
    );
  }
}

class _BreakdownSheet extends StatelessWidget {
  const _BreakdownSheet({required this.person});

  final PersonBalance person;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final total = p.total;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                UserHeadIcon(userId: p.userId, name: p.name, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: PixelFonts.title(size: 12)),
                      const SizedBox(height: 4),
                      Text(
                        total.abs() < 0.01
                            ? 'Quedan a mano entre grupos'
                            : _phrase(total, p.name),
                        style: PixelFonts.body(
                          size: 22,
                          color: total < 0 ? _owesColor : _owedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const PixelSectionTitle('Por grupo'),
            Flexible(
              child: SingleChildScrollView(
                child: _GroupDebtRows(
                  person: p,
                  onTap: (g) {
                    Navigator.pop(context);
                    context.push('/groups/${g.groupId}');
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tocá un grupo para ir a pagar o ver los gastos',
              textAlign: TextAlign.center,
              style: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
            ),
            const SizedBox(height: 10),
            PixelButton(
              glyph: PixelGlyphs.person,
              label: 'Ver perfil y cuentas',
              style: PixelStyle.parchment,
              expand: true,
              onPressed: () {
                Navigator.pop(context);
                openUserProfile(context, p.userId);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Una fila por grupo con lo que hay entre vos y [person].
class _GroupDebtRows extends StatelessWidget {
  const _GroupDebtRows({
    required this.person,
    required this.onTap,
    this.currentGroupId,
  });

  final PersonBalance person;
  final void Function(GroupDebt) onTap;

  /// Grupo que ya está abierto: su fila no se puede tocar.
  final String? currentGroupId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in person.groups)
          PixelCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            onTap: g.groupId == currentGroupId ? null : () => onTap(g),
            child: PixelListTile(
              dense: true,
              title: g.groupName,
              subtitle: g.archived
                  ? '${_phrase(g.amount, person.name)} · archivado'
                  : _phrase(g.amount, person.name),
              trailing: Text(
                g.amount < 0
                    ? '-${Fmt.money(-g.amount)}'
                    : '+${Fmt.money(g.amount)}',
                style: PixelFonts.title(
                  size: 9,
                  color: g.amount < 0 ? _owesColor : _owedColor,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Total general con un amigo: lo de cada grupo más los gastos entre los
/// dos. Solo va en la pantalla de gastos de a dos; en un grupo se ve
/// únicamente lo de ese grupo.
class FriendOverallCard extends StatelessWidget {
  const FriendOverallCard({
    super.key,
    required this.future,
    required this.friendId,
    required this.currentGroupId,
    required this.onReturn,
  });

  final Future<List<PersonBalance>> future;
  final String friendId;
  final String currentGroupId;

  /// Al volver de un grupo (puede haber pagos nuevos).
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return PixelCard(
      title: 'Total entre ustedes',
      child: FutureBuilder<List<PersonBalance>>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
                child: PixelLoader(color: PixelColors.goldDark));
          }
          if (snap.hasError) {
            return PixelNotice(
              'No se pudo calcular el total: ${snap.error}',
              kind: PixelNoticeKind.error,
            );
          }
          final p = snap.data!.where((p) => p.userId == friendId).firstOrNull;
          if (p == null) {
            return Text('Están a mano', style: PixelFonts.body(size: 22));
          }
          final total = p.total;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                total.abs() < 0.01
                    ? 'Quedan a mano entre grupos'
                    : _phrase(total, p.name),
                style: PixelFonts.body(
                  size: 24,
                  color: total < 0 ? _owesColor : _owedColor,
                ),
              ),
              const SizedBox(height: 10),
              _GroupDebtRows(
                person: p,
                currentGroupId: currentGroupId,
                onTap: (g) async {
                  await context.push('/groups/${g.groupId}');
                  if (context.mounted) onReturn();
                },
              ),
              Text(
                'Cada deuda se paga en su grupo',
                textAlign: TextAlign.center,
                style: PixelFonts.body(size: 18, color: PixelColors.inkMuted),
              ),
            ],
          );
        },
      ),
    );
  }
}
