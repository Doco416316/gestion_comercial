class ReportsCurrencyFormatter {
  const ReportsCurrencyFormatter._();

  static String format({
    required int amountMinorUnits,
    required String currencySymbol,
    required int decimalDigits,
  }) {
    if (decimalDigits < 0 || decimalDigits > 4) {
      throw ArgumentError.value(
        decimalDigits,
        'decimalDigits',
        'Debe estar entre 0 y 4.',
      );
    }

    final amount = BigInt.from(amountMinorUnits);
    final isNegative = amount.isNegative;
    final absoluteAmount = amount.abs();
    final factor = BigInt.from(10).pow(decimalDigits);

    final wholeUnits = absoluteAmount ~/ factor;
    final fractionalUnits = absoluteAmount % factor;

    final wholeDigits = wholeUnits.toString();
    final groupedWhole = _groupThousands(wholeDigits);

    final fraction = decimalDigits == 0
        ? ''
        : ',${fractionalUnits.toString().padLeft(decimalDigits, '0')}';

    final sign = isNegative ? '-' : '';

    return '$sign$currencySymbol $groupedWhole$fraction';
  }

  static String _groupThousands(String digits) {
    final result = StringBuffer();

    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        result.write('.');
      }

      result.write(digits[index]);
    }

    return result.toString();
  }
}
