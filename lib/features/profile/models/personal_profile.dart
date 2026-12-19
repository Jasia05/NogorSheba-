import 'dart:typed_data';

class PersonalProfile {
  final String name, phone, address;
  final String? avatar;
  const PersonalProfile({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.avatar,
  });
  factory PersonalProfile.fromMap(Map data) => PersonalProfile(
        name: data['name'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        address: data['address'] as String? ?? '',
        avatar: data['avatar'] as String?,
      );
  Map<String, dynamic> toMap() => {
        'name': name,
        'phone': phone,
        'address': address,
        'avatar': avatar,
      };
  PersonalProfile withAvatar(String? file) =>
      PersonalProfile(name: name, phone: phone, address: address, avatar: file);
  PersonalProfile edited(String fullName, String number, String location) =>
      PersonalProfile(
        name: fullName.trim(),
        phone: number.trim(),
        address: location.trim(),
        avatar: avatar,
      );
  static bool validPhone(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return true;
    final digits = s.replaceAll(RegExp(r'[ ()-]'), '');
    return RegExp(r'^\+?[0-9০-৯]{7,15}$').hasMatch(digits);
  }
}

typedef ProfileSnapshot = ({
  PersonalProfile profile,
  Uint8List? image,
  bool cleanupPending,
});
typedef SessionCheck = bool Function();
