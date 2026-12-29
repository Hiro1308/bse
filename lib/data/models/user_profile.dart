import 'package:bse/avatar/avatar_directory.dart';
import 'package:bse/avatar/avatar_model.dart';
import 'package:bse/shared/backgrounds.dart';

import 'bank_account.dart';

/// Género guardado en profiles.gender ('male' | 'female' | 'other').
enum Gender {
  male('male', 'Hombre'),
  female('female', 'Mujer'),
  other('other', 'Otro');

  const Gender(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static Gender? fromDb(Object? v) {
    for (final g in Gender.values) {
      if (g.dbValue == v) return g;
    }
    return null;
  }
}

/// Perfil público de un usuario (tabla profiles).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.bio,
    this.gender,
    this.birthDate,
    this.avatar,
    this.background,
    this.bankAccounts = const [],
  });

  static const columns =
      'id, display_name, email, bio, gender, birth_date, avatar_config, '
      'profile_background, bank_accounts';

  static const int maxBioLength = 160;

  final String id;
  final String displayName;
  final String? email;
  final String? bio;
  final Gender? gender;
  final DateTime? birthDate;
  final AvatarConfig? avatar;

  /// Fondo del personaje en el perfil (null = blanco).
  final PixelBackground? background;

  /// Cuentas de banco para que te paguen (profiles.bank_accounts).
  final List<BankAccount> bankAccounts;

  /// Edad en años cumplidos, calculada a partir de [birthDate].
  int? get age => ageFrom(birthDate);

  static int? ageFrom(DateTime? birth, [DateTime? today]) {
    if (birth == null) return null;
    final now = today ?? DateTime.now();
    var years = now.year - birth.year;
    final hadBirthday = now.month > birth.month ||
        (now.month == birth.month && now.day >= birth.day);
    if (!hadBirthday) years--;
    return years < 0 ? null : years;
  }

  factory UserProfile.fromRow(Map<String, dynamic> r) {
    final rawBirth = r['birth_date'];
    final bio = (r['bio'] as String?)?.trim();
    return UserProfile(
      id: r['id'] as String,
      displayName: ((r['display_name'] as String?) ?? 'User').trim(),
      email: r['email'] as String?,
      bio: (bio == null || bio.isEmpty) ? null : bio,
      gender: Gender.fromDb(r['gender']),
      birthDate: rawBirth is String ? DateTime.tryParse(rawBirth) : null,
      avatar: AvatarDirectory.parse(r['avatar_config']),
      background: PixelBackground.fromId(r['profile_background'] as String?),
      bankAccounts: BankAccount.listFromJson(r['bank_accounts']),
    );
  }

  /// 'YYYY-MM-DD' para la columna date de Postgres.
  static String? dateToDb(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

  static String formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}
