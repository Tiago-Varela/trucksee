class AppFormatters {
  const AppFormatters._();

  static const _months = <String>[
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  /// Formatea montos con separador de miles, ej: `ARS 850.000` o `USD 1.250,50`.
  static String currency(String currencyCode, double amount) {
    final isWhole = (amount - amount.roundToDouble()).abs() < 0.005;
    final fixed = amount.toStringAsFixed(isWhole ? 0 : 2);
    final parts = fixed.split('.');
    final intPart = parts.first;
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final posFromEnd = intPart.length - i;
      buffer.write(intPart[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    final formatted = isWhole ? buffer.toString() : '$buffer,${parts[1]}';
    return '$currencyCode \$$formatted';
  }

  /// Formatea peso de manera legible (`14.500 kg` o `20 t`).
  static String weight(double kg) {
    if (kg >= 1000 && kg % 1000 == 0) {
      return '${(kg / 1000).toStringAsFixed(0)} t';
    }
    return '${kg.toStringAsFixed(0)} kg';
  }

  static String shortDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = _months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$day $month · $hour:$min';
  }

  static String pickupWindow(DateTime start, DateTime end) {
    final s = start.toLocal();
    final e = end.toLocal();
    final sameDay = s.year == e.year && s.month == e.month && s.day == e.day;
    final sHour = '${s.hour.toString().padLeft(2, '0')}:${s.minute.toString().padLeft(2, '0')}';
    final eHour = '${e.hour.toString().padLeft(2, '0')}:${e.minute.toString().padLeft(2, '0')}';
    if (sameDay) {
      return '${s.day.toString().padLeft(2, '0')} ${_months[s.month - 1]} · $sHour - $eHour';
    }
    return '${shortDateTime(s)} → ${shortDateTime(e)}';
  }
}
