class V {
  static String? Function(String?) required([String label = 'Field']) =>
      (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Format email tidak valid';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 8) return 'Password minimal 8 karakter';
    return null;
  }

  static String? Function(String?) intMin(int min, String label, {bool req = true}) => (v) {
        if (v == null || v.trim().isEmpty) return req ? '$label wajib diisi' : null;
        final n = int.tryParse(v.trim());
        if (n == null) return '$label harus berupa angka bulat';
        if (n < min) return '$label minimal $min';
        return null;
      };

  static String? Function(String?) number(double min, double max, String label) => (v) {
        if (v == null || v.trim().isEmpty) return '$label wajib diisi';
        final n = double.tryParse(v.trim().replaceAll(',', '.'));
        if (n == null) return '$label harus berupa angka';
        if (n < min || n > max) return '$label harus di antara $min dan $max';
        return null;
      };
}
