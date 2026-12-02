import '../l10n/procedure_name.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import 'keywords.dart';

typedef AssistantContext = ({
  AppLocalizations strings,
  Future<List<dynamic>> Function() curves,
  Future<Map<String, dynamic>> Function() metrics,
});

class AssistantReply {
  final String text;
  final bool retry;
  final bool curve;
  const AssistantReply(this.text, {this.retry = false, this.curve = false});
}

abstract interface class AssistantEngine {
  Future<AssistantReply> reply(String text, AssistantContext ctx);
}

String normalize(String input) {
  var normalized = input.toLowerCase();
  for (final entry in {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ñ': 'n',
  }.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  return normalized
      .replaceAll(RegExp('[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class RuleBasedAssistantEngine implements AssistantEngine {
  @override
  Future<AssistantReply> reply(String text, AssistantContext ctx) async {
    final q = ' ${normalize(text)} ';
    final l = ctx.strings;
    final scores = {
      for (final entry in intentWords.entries)
        entry.key: entry.value.where(q.contains).length,
    };
    if (scores['bounds']! > 0) return AssistantReply(l.unknown);
    final intent = scores.keys.reduce(
      (a, b) => scores[a]! >= scores[b]! ? a : b,
    );
    if (scores[intent] == 0) return AssistantReply(l.unknown);
    if (intent != 'progress') {
      return AssistantReply(
        {
              'hello': l.welcome,
              'account': l.emailHelp,
              'history': l.historyHelp,
              'metrics': l.metricsHelp,
              'cusum': l.cusumHelp,
              'case': l.registerHelp,
              'preferences': l.preferencesHelp,
              'contact': const String.fromEnvironment('SUPPORT_CONTACT').isEmpty ? l.contactHelp : const String.fromEnvironment('SUPPORT_CONTACT'),
            }[intent] ??
            l.unknown,
      );
    }
    try {
      final curves = await ctx.curves();
      final metrics = await ctx.metrics();
      final indicators = metrics['indicadores'] as List;
      final entity = procedureWords.entries
          .where((e) => e.value.any(q.contains))
          .firstOrNull
          ?.key;
      final fmt = NumberFormat('0.00', l.localeName);
      final rows = <String>[];
      for (final c in curves.where(
        (c) => entity == null || c['codigo'] == entity,
      )) {
        final points = c['puntos'] as List;
        final m = indicators
            .where((m) => m['codigo'] == c['codigo'])
            .firstOrNull;
        final count = m?['total'] as int? ?? points.length;
        final wins =
            m?['exitos'] as int? ??
            points.where((p) => p['exito'] == 1 || p['exito'] == true).length;
        final lines = <String>[procedureName(l, c['codigo'], c['nombre'])];
        if (count == 0 && (m != null || c['h0'] != null)) lines.add(l.noCases);
        if (count > 0) {
          lines.add(
            l.counts(count - wins, fmt.format(100 * wins / count), count, wins),
          );
        }
        if (c['h0'] == null || c['h1'] == null) lines.add(l.noParams);
        if (c['codigo'] == 'mascara_laringea') lines.add(l.noCriteria);
        if (points.isNotEmpty && c['h0'] != null && c['h1'] != null) {
          final v = points.last['cusum'] as num;
          final a = c['h0'] as num, b = c['h1'] as num;
          lines.add(
            'CUSUM ${fmt.format(v)} · H0 ${fmt.format(a)} · H1 ${fmt.format(b)}',
          );
          lines.add(
            l.distance(fmt.format(math.min((v - a).abs(), (v - b).abs()))),
          );
          lines.add(switch (c['estado']) {
            'alerta' => l.alert,
            'competente' => l.competent,
            _ => l.training,
          });
        }
        rows.add(lines.join('\n'));
      }
      return AssistantReply(
        rows.isEmpty ? l.noCases : rows.join('\n\n'),
        curve: true,
      );
    } catch (_) {
      return AssistantReply(l.offline, retry: true);
    }
  }
}
