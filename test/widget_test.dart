import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/app/app_theme.dart';

void main() {
  test('FocusNFlow primary theme color', () {
    expect(AppTheme.lightTheme.colorScheme.primary, AppTheme.primary);
  });
}
