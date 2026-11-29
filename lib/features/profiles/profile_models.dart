import 'package:vinovim/core/utils/json.dart';

/// Max live profiles per account (also enforced by the database).
const int maxProfiles = 6;

/// A viewing profile.
class Profile {
  const Profile({
    required this.id,
    required this.name,
    this.avatar = '0',
    this.isKids = false,
    this.isDefault = false,
  });

  factory Profile.fromJson(JsonMap json) => Profile(
        id: jsonString(json['id']) ?? '',
        name: jsonString(json['name']) ?? 'Perfil',
        avatar: jsonString(json['avatar']) ?? '0',
        isKids: jsonBool(json['is_kids']),
        isDefault: jsonBool(json['is_default']),
      );

  final String id;
  final String name;

  /// Index into the avatar palette.
  final String avatar;
  final bool isKids;
  final bool isDefault;

  int get avatarIndex => int.tryParse(avatar) ?? 0;

  Profile copyWith({String? name, String? avatar, bool? isKids}) => Profile(
        id: id,
        name: name ?? this.name,
        avatar: avatar ?? this.avatar,
        isKids: isKids ?? this.isKids,
        isDefault: isDefault,
      );

  JsonMap toJson() => {
        'id': id,
        'name': name,
        'avatar': avatar,
        'is_kids': isKids,
        'is_default': isDefault,
      };
}

class ProfileException implements Exception {
  const ProfileException(this.message);
  final String message;
  @override
  String toString() => message;
}

