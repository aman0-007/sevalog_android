/// What may be entered. The server checks everything again; these messages only come sooner.
abstract final class Rules {
  static final _email = RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$");
  static final _phone = RegExp(r'^(\+91)?[0-9]{10}$');

  static String compactPhone(String value) => value.replaceAll(RegExp(r'[\s-]'), '');

  static String? name(String value, String label) => value.trim().isEmpty
      ? 'Please enter your $label.'
      : value.trim().length > 50
      ? 'Please use 50 letters or fewer.'
      : null;

  static String? email(String value) => _email.hasMatch(value.trim()) ? null : 'Please enter an email like name@example.com.';

  static String? phone(String value) => _phone.hasMatch(compactPhone(value)) ? null : 'Please enter a 10-digit mobile number.';

  static String? optionalPhone(String value) => value.trim().isEmpty ? null : phone(value);

  static String? pincode(String value) =>
      value.trim().isEmpty || RegExp(r'^[0-9]{6}$').hasMatch(value.trim()) ? null : 'A pincode has 6 digits.';

  static String? newPassword(String value, int utf8Length) => value.length < 8
      ? 'Please use at least 8 characters.'
      : utf8Length > 72
      ? 'This password is too long. Please use 72 characters or fewer.'
      : null;

  /// Volunteers are 14 to 60 years old.
  static DateTime youngest(DateTime today) => DateTime(today.year - 14, today.month, today.day);
  static DateTime oldest(DateTime today) => DateTime(today.year - 61, today.month, today.day + 1);

  /// 0 empty, 1 too short, 2 fine, 3 good, 4 strong.
  static int passwordStrength(String value) {
    if (value.isEmpty) return 0;
    if (value.length < 8) return 1;
    final extras = [
      value.length >= 12,
      RegExp('[A-Z]').hasMatch(value) && RegExp('[a-z]').hasMatch(value),
      RegExp('[0-9]').hasMatch(value),
      RegExp('[^A-Za-z0-9]').hasMatch(value),
    ].where((x) => x).length;
    return extras >= 3
        ? 4
        : extras == 2
        ? 3
        : 2;
  }
}
