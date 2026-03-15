// ============================================================
// validators.dart
// Centralised input validation logic (Arabic messages).
//
// Reference:
//   - Flutter form validation: https://docs.flutter.dev/cookbook/forms/validation
// ============================================================

class Validators {
  Validators._();

  // ── Full Name ─────────────────────────────────────────────────
  static String? fullName(String? value) {
    if (value == null || value.trim().isEmpty) return 'الاسم الكامل مطلوب';
    if (value.trim().length < 3) return 'الاسم يجب أن يكون 3 أحرف على الأقل';
    return null;
  }

  // ── Email ─────────────────────────────────────────────────────
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'البريد الإلكتروني مطلوب';
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!regex.hasMatch(value.trim())) return 'صيغة البريد الإلكتروني غير صحيحة';
    return null;
  }

  // ── Password ──────────────────────────────────────────────────
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'كلمة المرور مطلوبة';
    if (value.length < 8) return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
    if (!RegExp(r'[A-Z]').hasMatch(value)) return 'يجب أن تحتوي على حرف كبير';
    if (!RegExp(r'[0-9]').hasMatch(value)) return 'يجب أن تحتوي على رقم';
    return null;
  }

  // ── Confirm Password ──────────────────────────────────────────
  static String? Function(String?) confirmPassword(String original) =>
      (String? value) {
        if (value == null || value.isEmpty) return 'تأكيد كلمة المرور مطلوب';
        if (value != original) return 'كلمتا المرور غير متطابقتين';
        return null;
      };

  // ── Phone (optional) ─────────────────────────────────────────
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    if (!RegExp(r'^\+?[0-9]{9,15}$').hasMatch(value.trim())) {
      return 'رقم الهاتف غير صحيح';
    }
    return null;
  }

  // ── Required field ────────────────────────────────────────────
  static String? required(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'هذا الحقل'} مطلوب';
    }
    return null;
  }
}
