import 'package:flutter/material.dart';

final DateTime minSupportedDate = DateTime(1900, 1, 1);
final DateTime maxSupportedDate = DateTime(2100, 12, 31);

String two(int n) => n.toString().padLeft(2, '0');

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Lunes de la semana de [d].
DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String fmtDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

String fmtShortDate(DateTime d) => '${two(d.day)}/${two(d.month)}';

String fmtTime(TimeOfDay t) => '${two(t.hour)}:${two(t.minute)}';

String fmtMoney(double v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  final intPart = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
    buf.write(intPart[i]);
  }
  final sign = neg ? '-' : '';
  return '$sign\$${buf.toString()}.${parts[1]}';
}

double? parseAmount(String s) {
  final t = s.replaceAll(',', '').replaceAll('\$', '').trim();
  return double.tryParse(t);
}

const List<String> monthNames = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

const List<String> weekdayShort = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

String fmtMonth(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';