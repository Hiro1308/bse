import 'package:material_ui/material_ui.dart';

import 'package:bse/data/repos/friend_balances_repo.dart';
import 'package:bse/data/repos/friends_repo.dart';
import 'package:bse/features/friends/direct_expenses.dart';
import 'package:bse/features/friends/friend_balances.dart';
import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final repo = FriendsRepo();
  final emailCtrl = TextEditingController();
  bool loading = false;
  String? msg;
  bool msgOk = true;

  late Future<List<Map<String, dynamic>>> incomingF;
  late Future<List<Map<String, dynamic>>> acceptedF;
  late Future<List<PersonBalance>> balancesF;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    incomingF = repo.listIncomingPending();
    acceptedF = repo.listAcceptedFriends();
    balancesF = FriendBalancesRepo().listBalances();
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = emailCtrl.text.trim();
    if (email.isEmpty) return;

    setState(() {
      loading = true;
      msg = null;
    });
    try {
      final res = await repo.sendRequestByEmail(email);
      setState(() {
        msgOk = res['ok'] == true;
        msg = msgOk ? 'Solicitud enviada' : 'Error: ${res['error']}';
      });
      setState(_refresh);
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _accept(String id) async {
    setState(() {
      loading = true;
      msg = null;
    });
    try {
      final res = await repo.acceptRequest(id);
      setState(() {
        msgOk = res['ok'] == true;
        msg = msgOk ? 'Amigo agregado' : 'Error: ${res['error']}';
      });
      setState(_refresh);
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Amigos',
      actions: [
        PixelIconButton(
          tooltip: 'Actualizar',
          glyph: PixelGlyphs.refresh,
          onPressed: () => setState(_refresh),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
        children: [
          const PixelSectionTitle('Saldos'),
          FriendBalancesSection(future: balancesF),
          const SizedBox(height: 20),
          PixelCard(
            title: 'Invitar aventurero',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailCtrl,
                  style: PixelFonts.body(),
                  decoration: const InputDecoration(
                    labelText: 'Agregar por email',
                    prefixIcon: PixelFieldIcon(PixelGlyphs.mail),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  onSubmitted: (_) => _send(),
                ),
                const SizedBox(height: 12),
                PixelButton(
                  label: 'Enviar solicitud',
                  expand: true,
                  loading: loading,
                  onPressed: loading ? null : _send,
                ),
              ],
            ),
          ),
          if (msg != null)
            PixelNotice(
              msg!,
              kind: msgOk ? PixelNoticeKind.success : PixelNoticeKind.error,
              margin: const EdgeInsets.only(top: 12),
            ),
          const SizedBox(height: 20),
          const PixelSectionTitle('Solicitudes pendientes'),
          FutureBuilder(
            future: incomingF,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: PixelLoader());
              final items = snap.data!;
              if (items.isEmpty)
                return const PixelNotice('No tenés solicitudes');
              return Column(
                children: items.map((r) {
                  final id = r['id'] as String;
                  final prof = (r['profiles'] as Map?) ?? {};
                  final name =
                      (prof['display_name'] ?? r['requester']).toString();
                  final email = (prof['email'] ?? '').toString();
                  return PixelCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                    onTap: () => openUserProfile(
                        context, (r['requester'] ?? '').toString()),
                    child: PixelListTile(
                      leading: UserHeadIcon(
                        userId: (r['requester'] ?? '').toString(),
                        name: name,
                        size: 36,
                      ),
                      title: name,
                      subtitle: email.isEmpty ? null : email,
                      trailing: PixelButton(
                        label: 'Aceptar',
                        style: PixelStyle.herb,
                        textSize: 8,
                        depth: 3,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        onPressed: loading ? null : () => _accept(id),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          const PixelSectionTitle('Mis amigos'),
          FutureBuilder(
            future: acceptedF,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: PixelLoader());
              final items = snap.data!;
              if (items.isEmpty) {
                return const PixelNotice('Todavía no tenés amigos aceptados');
              }
              return Column(
                children: items.map((f) {
                  return PixelCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                    onTap: () => openUserProfile(
                        context, (f['friend_id'] ?? '').toString()),
                    child: PixelListTile(
                      leading: UserHeadIcon(
                        userId: (f['friend_id'] ?? '').toString(),
                        name: (f['display_name'] ?? '').toString(),
                        size: 36,
                      ),
                      title: (f['display_name'] ?? 'Amigo').toString(),
                      subtitle: (f['email'] ?? '').toString(),
                      // Gastos solo entre los dos, fuera de los grupos.
                      trailing: PixelButton(
                        glyph: PixelGlyphs.coin,
                        label: 'Gastos',
                        style: PixelStyle.gold,
                        textSize: 8,
                        depth: 3,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        onPressed: () async {
                          await openDirectExpenses(
                              context, (f['friend_id'] ?? '').toString());
                          if (mounted) setState(_refresh);
                        },
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
