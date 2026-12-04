import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/core/theme/app_theme.dart';

void main() {
  test('uses a restrained, low contrast card border', () {
    final cardTheme = AppTheme.darkTheme.cardTheme;
    final shape = cardTheme.shape! as RoundedRectangleBorder;

    expect(shape.borderRadius, BorderRadius.circular(14));
    expect(shape.side.width, lessThanOrEqualTo(0.75));
    expect(shape.side.color.a, lessThanOrEqualTo(0.1));
  });
}
