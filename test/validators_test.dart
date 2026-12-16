import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/utils/validators.dart';

void main() {
  group('Validators.name', () {
    test('обов’язкове поле', () {
      expect(Validators.name(''), isNotNull);
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name(null), isNotNull);
    });
    test('мінімальна довжина та дозволені символи', () {
      expect(Validators.name('А'), isNotNull);
      expect(Validators.name('Ан1а'), isNotNull);
      expect(Validators.name('Мар’яна'), isNull);
      expect(Validators.name('Анна-Марія'), isNull);
    });
  });

  group('Validators.email', () {
    test('порожнє та неправильний формат', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('abc@'), isNotNull);
      expect(Validators.email('abc@example'), isNotNull);
      expect(Validators.email('a b@example.com'), isNotNull);
    });
    test('правильна пошта', () {
      expect(Validators.email('mariana@example.com'), isNull);
      expect(Validators.email('  m.n+lab@mail.example.ua '), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('занадто короткий або без літер чи цифр', () {
      expect(Validators.newPassword(''), isNotNull);
      expect(Validators.newPassword('Abc123'), isNotNull);
      expect(Validators.newPassword('abcdefghij'), isNotNull);
      expect(Validators.newPassword('1234567890'), isNotNull);
    });
    test('допустимий пароль', () {
      expect(Validators.newPassword('Password1'), isNull);
      expect(Validators.newPassword('пароль2026'), isNull);
    });
  });

  test('Validators.confirmPassword', () {
    expect(Validators.confirmPassword('', 'Password1'), isNotNull);
    expect(Validators.confirmPassword('Password2', 'Password1'), isNotNull);
    expect(Validators.confirmPassword('Password1', 'Password1'), isNull);
  });

  test('Validators.optionalHttpsUrl', () {
    expect(Validators.optionalHttpsUrl(''), isNull);
    expect(Validators.optionalHttpsUrl('http://example.com/a.jpg'), isNotNull);
    expect(Validators.optionalHttpsUrl('example.com/a.jpg'), isNotNull);
    expect(Validators.optionalHttpsUrl('https://example.com/a.jpg'), isNull);
  });
}
