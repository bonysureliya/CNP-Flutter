/// The backend's password rule. Returns null when [password] is acceptable.
String? passwordProblem(String password) {
  if (password.length < 8) return 'Use at least 8 characters.';
  if (!password.contains(RegExp('[A-Za-z]')) || !password.contains(RegExp(r'\d'))) {
    return 'Use both letters and numbers.';
  }
  return null;
}

/// 0–4, for the strength meter.
int passwordStrength(String p) {
  if (p.isEmpty) return 0;
  var score = 0;
  if (p.length >= 8) score++;
  if (p.length >= 12) score++;
  if (p.contains(RegExp('[A-Za-z]')) && p.contains(RegExp(r'\d'))) score++;
  if (p.contains(RegExp(r'[^A-Za-z0-9]')) || (p.contains(RegExp('[a-z]')) && p.contains(RegExp('[A-Z]')))) score++;
  return score;
}
