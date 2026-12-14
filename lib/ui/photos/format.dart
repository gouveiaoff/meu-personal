const _months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

String monthAbbr(DateTime d) => _months[d.month - 1];

/// 14 dez 2026
String fmtDay(DateTime d) => '${d.day} ${monthAbbr(d)} ${d.year}';

/// dez 26
String fmtMonth(DateTime d) => '${monthAbbr(d)} ${(d.year % 100).toString().padLeft(2, '0')}';
