/// Локальна валідація полів форм. Кожен метод повертає текст помилки або null.
/// Вона не замінює перевірок Firebase Authentication (існування акаунта,
/// правильність пароля) — їх виконує сервер.
class Validators {
  Validators._();

  static final RegExp _email =
      RegExp(r'^[\w.+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');
  static final RegExp _nameChars =
      RegExp(r"^[\p{L}][\p{L}\s'’\-.]*$", unicode: true);
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');

  static const int minPasswordLength = 8;

  static String? notEmpty(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть ім’я';
    if (text.length < 2) return 'Ім’я має містити щонайменше 2 символи';
    if (text.length > 50) return 'Ім’я не може бути довшим за 50 символів';
    if (!_nameChars.hasMatch(text)) {
      return 'Ім’я може містити лише літери, пробіли, дефіс і апостроф';
    }
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть електронну пошту';
    if (!_email.hasMatch(text)) {
      return 'Введіть коректну пошту, наприклад name@example.com';
    }
    return null;
  }

  /// Пароль для входу: достатньо, щоб поле не було порожнім.
  static String? loginPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Введіть пароль' : null;

  /// Новий пароль: щонайменше 8 символів, хоча б одна літера і одна цифра.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Введіть пароль';
    if (value.length < minPasswordLength) {
      return 'Пароль має містити щонайменше $minPasswordLength символів';
    }
    if (!_letter.hasMatch(value) || !_digit.hasMatch(value)) {
      return 'Пароль має містити літери та цифри';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Підтвердіть пароль';
    if (value != original) return 'Паролі не збігаються';
    return null;
  }

  /// Необов’язкове поле з посиланням: порожнє значення дозволене.
  static String? optionalHttpsUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Посилання має починатися з https://';
    }
    return null;
  }

  // ----------------------------------------------- поля даних ремонту

  /// Обов’язковий текст довжиною від [min] до [max] символів.
  static String? requiredText(
    String? value, {
    required String field,
    int min = 2,
    int max = 80,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть $field';
    if (text.length < min) return 'Занадто коротко: щонайменше $min символи';
    if (text.length > max) return 'Занадто довго: не більше $max символів';
    return null;
  }

  /// Необов’язковий текст із обмеженням довжини.
  static String? optionalText(String? value, {int max = 300}) {
    final text = value?.trim() ?? '';
    return text.length > max ? 'Не більше $max символів' : null;
  }

  /// Перетворює введений текст на число (допускає кому як роздільник).
  static double? parseNumber(String? value) {
    final text = (value ?? '').trim().replaceAll('\u00A0', '').replaceAll(' ', '');
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  /// Додатне число (бюджет, площа, сума, кількість) не більше [max].
  static String? positiveNumber(
    String? value, {
    required String field,
    double max = 1000000000,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Введіть $field';
    final number = parseNumber(text);
    if (number == null || number.isNaN || number.isInfinite) {
      return 'Введіть число, наприклад 1500 або 12,5';
    }
    if (number <= 0) return 'Значення має бути більшим за нуль';
    if (number > max) return 'Значення занадто велике';
    return null;
  }

}
