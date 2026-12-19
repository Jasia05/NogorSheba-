enum PasswordStrength { weak, moderate, strong }

/// Advisory only. Firebase is the authority on the active password policy.
PasswordStrength strengthOf(String text) {
  final length = text.runes.length;
  final groups = [
    RegExp('[a-z]'),
    RegExp('[A-Z]'),
    RegExp('[0-9০-৯]'),
    RegExp(r'[^a-zA-Z0-9০-৯\s]'),
  ].where((p) => p.hasMatch(text)).length;
  if (length < 8 || text.trim().runes.toSet().length < 4) {
    return PasswordStrength.weak;
  }
  if ((length >= 12 && groups >= 3) || (length >= 16 && groups >= 2)) {
    return PasswordStrength.strong;
  }
  return PasswordStrength.moderate;
}
