import 'l10n/app_localizations.dart';
import 'l10n/procedure_name.dart';
import 'assistant/panel.dart';
// lib/cusum.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';

class CusumPage extends StatefulWidget {
  const CusumPage({super.key});

  @override
  State<CusumPage> createState() => _CusumPageState();
}

class _CusumPageState extends State<CusumPage> {
  final Color primaryColor = const Color(0xFF1E3A5F);

  bool _loading = true;
  List<Map<String, dynamic>> _cusumList = [];
  Map<String, Map<String, dynamic>> _catalogByCode = {};
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadCusumData();
  }

  Future<void> _loadCusumData() async {
    setState(() => _loading = true);
    try {
      final futures = await Future.wait([
        ApiService().getCusum(),
        ApiService().getProcedureTypes(),
      ]);

      final cusumData = List<Map<String, dynamic>>.from(futures[0]);
      final catalogData = List<Map<String, dynamic>>.from(futures[1]);

      final Map<String, Map<String, dynamic>> catalogMap = {};
      for (final item in catalogData) {
        catalogMap[item['codigo']] = item;
      }

      if (mounted) {
        setState(() {
          _cusumList = cusumData;
          _catalogByCode = catalogMap;
          if (_selectedIndex >= _cusumList.length) {
            _selectedIndex = 0;
          }
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        showApiError(context, e);
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentProc = _cusumList.isNotEmpty && _selectedIndex < _cusumList.length
        ? _cusumList[_selectedIndex]
        : null;

    final codigo = currentProc?['codigo'] ?? '';
    final catalogInfo = _catalogByCode[codigo] ?? {};

    return Scaffold(
      floatingActionButton: const AssistantButton(),
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          AppLocalizations.of(context)!.curveTitle,
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context)!.refreshData,
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadCusumData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cusumList.isEmpty
              ? Center(child: Text(AppLocalizations.of(context)!.emptyCusum))
              : Column(
                  children: [
                    // ─── Selector dinámico de procedimientos ───────────────
                    Container(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: SizedBox(
                        height: 42,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _cusumList.length,
                          itemBuilder: (context, i) {
                            final p = _cusumList[i];
                            final isSelected = i == _selectedIndex;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  procedureName(AppLocalizations.of(context)!, p['codigo'], p['nombre'] ?? p['codigo']),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected ? Colors.white : Colors.black87,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: primaryColor,
                                backgroundColor: Colors.grey[200],
                                onSelected: (_) {
                                  setState(() => _selectedIndex = i);
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // ─── Contenido del procedimiento seleccionado ─────────
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (currentProc != null) ...[
                              _buildHeaderCard(currentProc, catalogInfo),
                              const SizedBox(height: 14),
                              _buildChartSection(currentProc),
                              const SizedBox(height: 14),
                              _buildDetailsCard(currentProc, catalogInfo),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  // ─── Tarjeta de Cabecera y Estado ───────────────────────────
  Widget _buildHeaderCard(Map<String, dynamic> proc, Map<String, dynamic> catalog) {
    final estado = proc['estado'] ?? 'en_formacion';
    final nH0 = proc['n_cruce_h0'];
    final nH1 = proc['n_cruce_h1'];
    final puntos = (proc['puntos'] as List?) ?? [];
    final hasCurve = proc['s'] != null && proc['h0'] != null && proc['h1'] != null;

    Color badgeBg;
    Color badgeText;
    String badgeLabel;
    IconData badgeIcon;

    if (!hasCurve || estado == 'sin_parametros') {
      badgeBg = Colors.grey.shade200;
      badgeText = Colors.grey.shade800;
      badgeLabel = AppLocalizations.of(context)!.pendingParams;
      badgeIcon = Icons.info_outline;
    } else if (estado == 'competente') {
      badgeBg = Colors.green.shade100;
      badgeText = Colors.green.shade900;
      badgeLabel = AppLocalizations.of(context)!.competent;
      badgeIcon = Icons.check_circle_outline;
    } else if (estado == 'alerta') {
      badgeBg = Colors.red.shade100;
      badgeText = Colors.red.shade900;
      badgeLabel = AppLocalizations.of(context)!.performanceAlert;
      badgeIcon = Icons.warning_amber_rounded;
    } else {
      badgeBg = Colors.blue.shade100;
      badgeText = Colors.blue.shade900;
      badgeLabel = AppLocalizations.of(context)!.training;
      badgeIcon = Icons.school_outlined;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            offset: const Offset(0, 2),
            color: Colors.black.withOpacity(0.04),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      procedureName(AppLocalizations.of(context)!, proc['codigo'], proc['nombre'] ?? proc['codigo']),
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Observaciones analizadas: ${puntos.length}",
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: badgeText.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 14, color: badgeText),
                    const SizedBox(width: 4),
                    Text(
                      badgeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: badgeText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Notificación de primer cruce si existe
          if (nH0 != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.stars, color: Colors.green.shade700, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "¡Competencia alcanzada en el procedimiento #$nH0 (cruce límite H₀)!",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (nH1 != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red.shade700, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Alerta de desempeño detectada en el procedimiento #$nH1 (cruce límite H₁). Se sugiere supervisión docente.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.red.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Sección de Gráfica CUSUM ───────────────────────────────
  Widget _buildChartSection(Map<String, dynamic> proc) {
    final hasCurve = proc['s'] != null && proc['h0'] != null && proc['h1'] != null;
    final puntos = (proc['puntos'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    if (!hasCurve) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(Icons.architecture_outlined, size: 48, color: Colors.grey[500]),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.pendingParams,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Este procedimiento no cuenta con parámetros analíticos validados en el protocolo institucional actual (p₀ ≥ p₁ o sin parámetros de corte definidos en la matriz de la universidad).",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4),
            ),
          ],
        ),
      );
    }

    if (puntos.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(Icons.show_chart, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.observations,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Aún no se han registrado intentos evaluados para este procedimiento. Registra casos desde 'Nuevo registro' para generar la trayectoria CUSUM.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final double h0 = (proc['h0'] as num).toDouble();
    final double h1 = (proc['h1'] as num).toDouble();

    // Calcular límites Y dinámicos para que H0, H1 y todos los puntos queden visibles
    double minY = math.min(h0, -0.5);
    double maxY = math.max(h1, 0.5);

    for (final p in puntos) {
      final val = (p['cusum'] as num).toDouble();
      if (val < minY) minY = val;
      if (val > maxY) maxY = val;
    }

    minY = (minY - 0.5).floorToDouble();
    maxY = (maxY + 0.5).ceilToDouble();

    final spots = puntos.map((p) {
      final n = (p['n'] as num).toDouble();
      final val = (p['cusum'] as num).toDouble();
      return FlSpot(n, val);
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            offset: const Offset(0, 2),
            color: Colors.black.withOpacity(0.04),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.trajectory,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.axes,
            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),

          // Gráfica
          SizedBox(
            height: 260,
            child: LineChart(
              LineChartData(
                minX: 1,
                maxX: math.max(puntos.length.toDouble(), 5.0),
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 1.0,
                  getDrawingHorizontalLine: (val) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                  getDrawingVerticalLine: (val) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: (puntos.length > 15) ? (puntos.length / 5).ceilToDouble() : 1,
                      getTitlesWidget: (val, meta) => Text(
                        val.toInt().toString(),
                        style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: ((maxY - minY) > 10) ? 2.0 : 1.0,
                      getTitlesWidget: (val, meta) => Text(
                        val.toStringAsFixed(1),
                        style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    // Línea H1 (Límite de Alerta)
                    HorizontalLine(
                      y: h1,
                      color: Colors.red.shade400,
                      strokeWidth: 1.5,
                      dashArray: [6, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(right: 6, bottom: 2),
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        labelResolver: (line) => "H₁ (+${line.y.toStringAsFixed(2)})",
                      ),
                    ),
                    // Línea H0 (Límite de Competencia)
                    HorizontalLine(
                      y: h0,
                      color: Colors.green.shade600,
                      strokeWidth: 1.5,
                      dashArray: [6, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.bottomRight,
                        padding: const EdgeInsets.only(right: 6, top: 2),
                        style: TextStyle(
                          color: Colors.green.shade800,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        labelResolver: (line) => "H₀ (${line.y.toStringAsFixed(2)})",
                      ),
                    ),
                  ],
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    color: primaryColor,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final pt = puntos[index];
                        final bool exito = pt['exito'] == 1;
                        return FlDotCirclePainter(
                          radius: 4,
                          color: exito ? Colors.green.shade600 : Colors.red.shade600,
                          strokeWidth: 1.5,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Leyenda
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _legendItem(Colors.green.shade600, AppLocalizations.of(context)!.hZero, isDashed: true),
              _legendItem(Colors.red.shade400, AppLocalizations.of(context)!.hOne, isDashed: true),
              _legendItem(primaryColor, AppLocalizations.of(context)!.cumulative),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String text, {bool isDashed = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }

  // ─── Tarjeta de Criterios y Parámetros Clínicos ─────────────
  Widget _buildDetailsCard(Map<String, dynamic> proc, Map<String, dynamic> catalog) {
    final codigo = proc['codigo'] ?? '';
    final String definicion = (catalog['definicion'] ?? '').toString().trim();
    String criteriosExito = (catalog['criterios_exito'] ?? '').toString().trim();
    String criteriosFallo = (catalog['criterios_fallo'] ?? '').toString().trim();

    // Requisito explícito: para máscara laríngea sin criterios (o cualquiera vacía), AppLocalizations.of(context)!.pendingCriteria
    if (codigo == 'mascara_laringea' || criteriosExito.isEmpty) {
      criteriosExito = AppLocalizations.of(context)!.pendingCriteria;
    }
    if (criteriosFallo.isEmpty) {
      criteriosFallo = AppLocalizations.of(context)!.pendingCriteria;
    }

    final s = proc['s'];
    final h0 = proc['h0'];
    final h1 = proc['h1'];
    final p0 = proc['p0'];
    final p1 = proc['p1'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            offset: const Offset(0, 2),
            color: Colors.black.withOpacity(0.04),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.criteriaHeader,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: primaryColor),
          ),
          const SizedBox(height: 10),

          // Parámetros matemáticos
          if (s != null && h0 != null && h1 != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _paramMetric("p₀", p0 != null ? "${(p0 * 100).toStringAsFixed(0)}%" : "-"),
                  _paramMetric("p₁", p1 != null ? "${(p1 * 100).toStringAsFixed(0)}%" : "-"),
                  _paramMetric("s", (s as num).toStringAsFixed(4)),
                  _paramMetric("H₀", (h0 as num).toStringAsFixed(3)),
                  _paramMetric("H₁", (h1 as num).toStringAsFixed(3)),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (definicion.isNotEmpty) ...[
            Text(AppLocalizations.of(context)!.clinicalDefinition,
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(definicion, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.3)),
            const SizedBox(height: 10),
          ],

          Text(AppLocalizations.of(context)!.successCriteria,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade800)),
          const SizedBox(height: 2),
          Text(
            criteriosExito,
            style: TextStyle(
              fontSize: 11,
              fontStyle: criteriosExito == AppLocalizations.of(context)!.pendingCriteria ? FontStyle.italic : FontStyle.normal,
              color: criteriosExito == AppLocalizations.of(context)!.pendingCriteria ? Colors.grey[600] : Colors.grey[800],
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),

          Text(AppLocalizations.of(context)!.failureCriteria,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red.shade800)),
          const SizedBox(height: 2),
          Text(
            criteriosFallo,
            style: TextStyle(
              fontSize: 11,
              fontStyle: criteriosFallo == AppLocalizations.of(context)!.pendingCriteria ? FontStyle.italic : FontStyle.normal,
              color: criteriosFallo == AppLocalizations.of(context)!.pendingCriteria ? Colors.grey[600] : Colors.grey[800],
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paramMetric(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
