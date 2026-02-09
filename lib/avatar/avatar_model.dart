import 'dart:convert';

class AvatarConfig {
  // body
  final String bodyGender;
  final String bodyBase;
  final String bodyIdle;

  // layers
  final String? head;
  final String? hair;

  // parts
  final String? arms;
  final String? legs;
  final String? feet;
  final String? shoulders;
  final String? hat;
  final String? helmet;
  final String? waist;

  // extras
  final String? beards;
  final String? facial;

  // ⬇️ ahora nullable
  final String? eyes;
  final String? clothes;

  // view
  final int facingRow;

  AvatarConfig({
    required this.bodyGender,
    required this.bodyBase,
    required this.bodyIdle,
    required this.head,
    required this.hair,
    required this.arms,
    required this.legs,
    required this.feet,
    required this.shoulders,
    required this.hat,
    required this.helmet,
    required this.waist,
    required this.beards,
    required this.facial,
    required this.eyes,
    required this.clothes,
    required this.facingRow,
  });

  // ======================
  // JSON
  // ======================

  Map<String, dynamic> toJson() => {
        "bodyGender": bodyGender,
        "bodyBase": bodyBase,
        "bodyIdle": bodyIdle,
        "head": head,
        "hair": hair,
        "arms": arms,
        "legs": legs,
        "feet": feet,
        "shoulders": shoulders,
        "hat": hat,
        "helmet": helmet,
        "waist": waist,
        "beards": beards,
        "facial": facial,
        "eyes": eyes,
        "clothes": clothes,
        "facingRow": facingRow,
      };

  static String? _nullIfBlank(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static AvatarConfig fromJson(Map<String, dynamic> j) => AvatarConfig(
        bodyGender: (j["bodyGender"] ?? "neutral").toString(),
        bodyBase: (j["bodyBase"] ?? "").toString(),
        bodyIdle: (j["bodyIdle"] ?? "").toString(),
        head: _nullIfBlank(j["head"]),
        hair: _nullIfBlank(j["hair"]),
        arms: _nullIfBlank(j["arms"]),
        legs: _nullIfBlank(j["legs"]),
        feet: _nullIfBlank(j["feet"]),
        shoulders: _nullIfBlank(j["shoulders"]),
        hat: _nullIfBlank(j["hat"]),
        helmet: _nullIfBlank(j["helmet"]),
        waist: _nullIfBlank(j["waist"]),
        beards: _nullIfBlank(j["beards"]),
        facial: _nullIfBlank(j["facial"]),
        eyes: _nullIfBlank(j["eyes"]),
        clothes: _nullIfBlank(j["clothes"]),
        facingRow: (j["facingRow"] ?? 2) as int,
      );

  String toJsonString() => jsonEncode(toJson());
  static AvatarConfig fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);

  static const _unset = Object();

  AvatarConfig copyWith({
    String? bodyGender,
    String? bodyBase,
    String? bodyIdle,
    Object? head = _unset,
    Object? hair = _unset,
    Object? arms = _unset,
    Object? legs = _unset,
    Object? feet = _unset,
    Object? shoulders = _unset,
    Object? hat = _unset,
    Object? helmet = _unset,
    Object? waist = _unset,
    Object? beards = _unset,
    Object? facial = _unset,
    Object? eyes = _unset,
    Object? clothes = _unset,
    int? facingRow,
  }) {
    return AvatarConfig(
      bodyGender: bodyGender ?? this.bodyGender,
      bodyBase: bodyBase ?? this.bodyBase,
      bodyIdle: bodyIdle ?? this.bodyIdle,
      head: identical(head, _unset) ? this.head : head as String?,
      hair: identical(hair, _unset) ? this.hair : hair as String?,
      arms: identical(arms, _unset) ? this.arms : arms as String?,
      legs: identical(legs, _unset) ? this.legs : legs as String?,
      feet: identical(feet, _unset) ? this.feet : feet as String?,
      shoulders:
          identical(shoulders, _unset) ? this.shoulders : shoulders as String?,
      hat: identical(hat, _unset) ? this.hat : hat as String?,
      helmet: identical(helmet, _unset) ? this.helmet : helmet as String?,
      waist: identical(waist, _unset) ? this.waist : waist as String?,
      beards: identical(beards, _unset) ? this.beards : beards as String?,
      facial: identical(facial, _unset) ? this.facial : facial as String?,
      eyes: identical(eyes, _unset) ? this.eyes : eyes as String?,
      clothes: identical(clothes, _unset) ? this.clothes : clothes as String?,
      facingRow: facingRow ?? this.facingRow,
    );
  }
}
