import 'package:material_ui/material_ui.dart';

import 'package:bse/data/repos/friends_repo.dart';
import 'package:bse/data/repos/group_members_repo.dart';
import 'package:bse/avatar/avatar_head_icon.dart';
import 'package:bse/features/profile/user_profile_screen.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class AddMembersScreen extends StatefulWidget {
  final String groupId;
  const AddMembersScreen({super.key, required this.groupId});

  @override
  State<AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<AddMembersScreen> {
  final friendsRepo = FriendsRepo();
  final membersRepo = GroupMembersRepo();

  late Future<List<Map<String, dynamic>>> friendsF;
  String? msg;
  bool msgOk = true;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    friendsF = friendsRepo.listAcceptedFriends();
  }

  Future<void> _add(String userId) async {
    setState(() {
      loading = true;
      msg = null;
    });
    try {
      final res = await membersRepo.addMember(widget.groupId, userId);
      setState(() {
        msgOk = res['ok'] == true;
        msg = msgOk ? 'Agregado' : 'Error: ${res['error']}';
      });
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Agregar miembros',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
        children: [
          if (msg != null)
            PixelNotice(
              msg!,
              kind: msgOk ? PixelNoticeKind.success : PixelNoticeKind.error,
              margin: const EdgeInsets.only(bottom: 12),
            ),
          const PixelSectionTitle('Tus amigos'),
          FutureBuilder(
            future: friendsF,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: PixelLoader());
              final friends = snap.data!;
              if (friends.isEmpty) {
                return const PixelNotice('No tenés amigos aceptados todavía.');
              }
              return Column(
                children: friends.map((f) {
                  final uid = f['friend_id'] as String;
                  final name = (f['display_name'] ?? 'Amigo').toString();
                  final email = (f['email'] ?? '').toString();
                  return PixelCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                    onTap: () => openUserProfile(context, uid),
                    child: PixelListTile(
                      leading: UserHeadIcon(userId: uid, name: name, size: 36),
                      title: name,
                      subtitle: email.isEmpty ? null : email,
                      trailing: PixelButton(
                        label: 'Agregar',
                        textSize: 8,
                        depth: 3,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        onPressed: loading ? null : () => _add(uid),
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
