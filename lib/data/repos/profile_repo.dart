import 'package:bse/avatar/avatar_directory.dart';
import 'package:bse/avatar/avatar_model.dart';
import 'package:bse/avatar/avatar_storage.dart';

import '../../core/supabase.dart';
import 'package:bse/avatar/profile_backdrop.dart';
import 'package:bse/shared/backgrounds.dart';
import '../models/bank_account.dart';
import '../models/user_profile.dart';

class ProfileRepo {
  static const int minNameLength = 2;
  static const int maxNameLength = 24;

  /// Devuelve el display_name del usuario logueado (o null si no hay perfil).
  Future<String?> getMyDisplayName() async {
    AppSupabase.requireAuth();
    final row = await AppSupabase.client
        .from('profiles')
        .select('display_name')
        .eq('id', AppSupabase.uid!)
        .maybeSingle();
    return row?['display_name'] as String?;
  }

  /// Actualiza el display_name propio. La política RLS profiles_update_own
  /// solo deja modificar la fila del usuario logueado.
  Future<String> updateMyDisplayName(String name) async {
    AppSupabase.requireAuth();
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length < minNameLength || clean.length > maxNameLength) {
      throw ArgumentError(
        'El nombre debe tener entre $minNameLength y $maxNameLength caracteres',
      );
    }
    await AppSupabase.client
        .from('profiles')
        .update({'display_name': clean}).eq('id', AppSupabase.uid!);
    return clean;
  }

  /// Perfil de cualquier usuario (profiles es legible para usuarios logueados).
  Future<UserProfile?> getProfile(String userId) async {
    final row = await AppSupabase.client
        .from('profiles')
        .select(UserProfile.columns)
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    final p = UserProfile.fromRow(row);
    if (p.avatar != null) AvatarDirectory.put(p.id, p.avatar);
    return p;
  }

  Future<UserProfile?> getMyProfile() async {
    AppSupabase.requireAuth();
    return getProfile(AppSupabase.uid!);
  }

  /// Guarda nombre, bio, género y fecha de nacimiento propios.
  Future<UserProfile?> updateMyDetails({
    required String displayName,
    required String? bio,
    required Gender? gender,
    required DateTime? birthDate,
  }) async {
    AppSupabase.requireAuth();
    final name = displayName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.length < minNameLength || name.length > maxNameLength) {
      throw ArgumentError(
        'El nombre debe tener entre $minNameLength y $maxNameLength caracteres',
      );
    }
    final cleanBio = bio?.trim();
    if (cleanBio != null && cleanBio.length > UserProfile.maxBioLength) {
      throw ArgumentError(
        'La bio puede tener hasta ${UserProfile.maxBioLength} caracteres',
      );
    }
    if (birthDate != null) {
      final today = DateTime.now();
      if (birthDate.isAfter(today) || birthDate.year < 1900) {
        throw ArgumentError('La fecha de nacimiento no es válida');
      }
    }
    await AppSupabase.client.from('profiles').update({
      'display_name': name,
      'bio': (cleanBio == null || cleanBio.isEmpty) ? null : cleanBio,
      'gender': gender?.dbValue,
      'birth_date': UserProfile.dateToDb(birthDate),
    }).eq('id', AppSupabase.uid!);
    return getMyProfile();
  }

  /// Reemplaza tus cuentas de banco. Saca las vacías y las repetidas.
  Future<List<BankAccount>> updateMyBankAccounts(
      List<BankAccount> accounts) async {
    AppSupabase.requireAuth();
    final clean = <BankAccount>[];
    for (final a in accounts) {
      final number = a.number.trim();
      if (number.isEmpty) continue;
      if (number.length > BankAccount.maxNumberLength) {
        throw ArgumentError('El número puede tener hasta '
            '${BankAccount.maxNumberLength} caracteres');
      }
      final c = BankAccount(bank: a.bank, currency: a.currency, number: number);
      if (!clean.contains(c)) clean.add(c);
    }
    if (clean.length > BankAccount.maxAccounts) {
      throw ArgumentError(
          'Podés tener hasta ${BankAccount.maxAccounts} cuentas');
    }
    await AppSupabase.client.from('profiles').update({
      'bank_accounts': [for (final a in clean) a.toJson()],
    }).eq('id', AppSupabase.uid!);
    return clean;
  }

  /// Avatar guardado en Supabase para el usuario logueado.
  Future<AvatarConfig?> getMyAvatarConfig() async {
    AppSupabase.requireAuth();
    final row = await AppSupabase.client
        .from('profiles')
        .select('avatar_config')
        .eq('id', AppSupabase.uid!)
        .maybeSingle();
    return AvatarDirectory.parse(row?['avatar_config']);
  }

  /// Sube el avatar propio para que los demás vean tu ícono.
  Future<void> updateMyAvatarConfig(AvatarConfig cfg) async {
    AppSupabase.requireAuth();
    await AppSupabase.client
        .from('profiles')
        .update({'avatar_config': cfg.toJson()}).eq('id', AppSupabase.uid!);
    AvatarDirectory.put(AppSupabase.uid!, cfg);
  }

  /// Fondo del personaje propio (null = blanco). Se guarda local y remoto.
  Future<void> updateMyBackground(PixelBackground? bg) async {
    await ProfileBackgroundStorage.save(bg);
    AppSupabase.requireAuth();
    await AppSupabase.client
        .from('profiles')
        .update({'profile_background': bg?.id}).eq('id', AppSupabase.uid!);
  }

  /// Fondo propio: el remoto si se puede leer (y actualiza la copia local);
  /// si no hay red, la copia local.
  Future<PixelBackground?> getMyBackground() async {
    try {
      AppSupabase.requireAuth();
      final row = await AppSupabase.client
          .from('profiles')
          .select('profile_background')
          .eq('id', AppSupabase.uid!)
          .maybeSingle();
      final bg = PixelBackground.fromId(row?['profile_background'] as String?);
      await ProfileBackgroundStorage.save(bg);
      return bg;
    } catch (_) {
      return ProfileBackgroundStorage.load();
    }
  }

  /// Sincroniza el avatar local con Supabase sin pisar nada:
  /// - si hay local y no hay remoto → sube el local;
  /// - si no hay local y hay remoto → lo guarda en este dispositivo.
  /// Errores (sin red, columna faltante) se ignoran.
  Future<void> syncAvatar() async {
    if (AppSupabase.uid == null) return;
    try {
      final local = await AvatarStorage.loadConfig();
      final remote = await getMyAvatarConfig();
      if (local != null && remote == null) {
        await updateMyAvatarConfig(local);
      } else if (local == null && remote != null) {
        await AvatarStorage.saveConfig(remote);
      }
    } catch (_) {}
  }
}
