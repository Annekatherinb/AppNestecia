import 'package:intl/intl.dart';
import 'l10n/app_localizations.dart';
import 'assistant/panel.dart';
// lib/history.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'Register.dart';
import 'services/api_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final Color primaryColor = const Color(0xFF1E3A5F);

  bool _loading = true;
  bool sortDescending = true;
  String? selectedGrupo;
  DateTime? selectedFecha;
  String evaluadorQuery = "";
  final TextEditingController _evaluadorController = TextEditingController();
  String? expandedId;

  List<Map<String, dynamic>> _procedures = [];

  final List<String> gruposIntervencion = [
    "Cirugía general", "Cirugía pediátrica", "Obstetricia",
    "Ortopedia", "Ginecología", "Oftalmología", "Urología",
    "Neurocirugía", "ORL", "Cirugía plástica",
    "Cirugía cardiovascular", "Cirugía de tórax", "Cirugía maxilofacial",
    "Anestesia cardiovascular", "Cirugía vascular",
  ];

  @override
  void initState() {
    super.initState();
    _loadProcedures();
  }

  @override
  void dispose() {
    _evaluadorController.dispose();
    super.dispose();
  }

  Future<void> _loadProcedures() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService().getProcedures();
      if (mounted) {
        setState(() {
          _procedures = List<Map<String, dynamic>>.from(data);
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

  void _clearAllFilters() {
    setState(() {
      selectedGrupo = null;
      selectedFecha = null;
      evaluadorQuery = "";
      _evaluadorController.clear();
    });
  }

  bool get _hasActiveFilters =>
      selectedGrupo != null || selectedFecha != null || evaluadorQuery.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    // Aplicar los 3 filtros combinados
    List<Map<String, dynamic>> filtered = _procedures.where((p) {
      // 1. Filtro por grupo de intervención
      if (selectedGrupo != null && p['grupo_quirurgico'] != selectedGrupo) {
        return false;
      }

      // 2. Filtro por evaluador (docente)
      if (evaluadorQuery.trim().isNotEmpty) {
        final doc = (p['firma_nombre'] ?? '').toString().toLowerCase();
        if (!doc.contains(evaluadorQuery.trim().toLowerCase())) {
          return false;
        }
      }

      // 3. Filtro por fecha específica
      if (selectedFecha != null) {
        final pDateStr = (p['fecha'] ?? '').toString();
        final target =
            "${selectedFecha!.year.toString().padLeft(4, '0')}-${selectedFecha!.month.toString().padLeft(2, '0')}-${selectedFecha!.day.toString().padLeft(2, '0')}";
        if (!pDateStr.startsWith(target)) {
          return false;
        }
      }

      return true;
    }).toList();

    // Ordenamiento por fecha
    filtered.sort((a, b) {
      final da = DateTime.tryParse(a['fecha'] ?? '') ?? DateTime(1970);
      final db = DateTime.tryParse(b['fecha'] ?? '') ?? DateTime(1970);
      return sortDescending ? db.compareTo(da) : da.compareTo(db);
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          "Histórico de Procedimientos",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18),
        ),
        actions: [const AssistantButton(),
          IconButton(
            tooltip: sortDescending ? "Más recientes primero" : "Más antiguos primero",
            icon: Icon(sortDescending ? Icons.arrow_downward : Icons.arrow_upward, color: Colors.white),
            onPressed: () => setState(() => sortDescending = !sortDescending),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.refresh,
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadProcedures,
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Panel de Filtros Combinables ─────────────────────
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila de búsqueda por evaluador
                TextField(
                  controller: _evaluadorController,
                  onChanged: (val) => setState(() => evaluadorQuery = val),
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.searchEvaluator,
                    hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    prefixIcon: const Icon(Icons.person_search, size: 20),
                    suffixIcon: evaluadorQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _evaluadorController.clear();
                              setState(() => evaluadorQuery = "");
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 10),

                // Fila con botones de Grupo y Fecha
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.filter_alt, size: 16),
                        label: Text(
                          selectedGrupo ?? "Grupo intervención",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selectedGrupo != null ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: selectedGrupo != null ? primaryColor : Colors.black87,
                          backgroundColor: selectedGrupo != null ? primaryColor.withOpacity(0.08) : Colors.white,
                          side: BorderSide(
                            color: selectedGrupo != null ? primaryColor : Colors.grey.shade300,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        ),
                        onPressed: _openGrupoSelector,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          selectedFecha != null
                              ? "${selectedFecha!.year}/${selectedFecha!.month.toString().padLeft(2, '0')}/${selectedFecha!.day.toString().padLeft(2, '0')}"
                              : "Fecha específica",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selectedFecha != null ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: selectedFecha != null ? primaryColor : Colors.black87,
                          backgroundColor: selectedFecha != null ? primaryColor.withOpacity(0.08) : Colors.white,
                          side: BorderSide(
                            color: selectedFecha != null ? primaryColor : Colors.grey.shade300,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        ),
                        onPressed: _pickFecha,
                      ),
                    ),
                  ],
                ),

                // Chips de filtros activos y botón limpiar
                if (_hasActiveFilters) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (selectedGrupo != null)
                        Chip(
                          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: primaryColor.withOpacity(0.12),
                          label: Text("Grupo: $selectedGrupo", style: const TextStyle(fontSize: 11)),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () => setState(() => selectedGrupo = null),
                        ),
                      if (selectedFecha != null)
                        Chip(
                          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: primaryColor.withOpacity(0.12),
                          label: Text(
                            "Fecha: ${selectedFecha!.year}/${selectedFecha!.month.toString().padLeft(2, '0')}/${selectedFecha!.day.toString().padLeft(2, '0')}",
                            style: const TextStyle(fontSize: 11),
                          ),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () => setState(() => selectedFecha = null),
                        ),
                      if (evaluadorQuery.trim().isNotEmpty)
                        Chip(
                          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: primaryColor.withOpacity(0.12),
                          label: Text("Evaluador: $evaluadorQuery", style: const TextStyle(fontSize: 11)),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () {
                            _evaluadorController.clear();
                            setState(() => evaluadorQuery = "");
                          },
                        ),
                      TextButton(
                        onPressed: _clearAllFilters,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: Text(AppLocalizations.of(context)!.clearAll, style: TextStyle(fontSize: 11, color: Colors.redAccent)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ─── Lista de Procedimientos ──────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.assignment_outlined, size: 54, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                _hasActiveFilters
                                    ? "No hay procedimientos que coincidan con los filtros"
                                    : "No hay registros de procedimientos",
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
                              ),
                              if (_hasActiveFilters) ...[
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  icon: const Icon(Icons.clear_all),
                                  label: Text(AppLocalizations.of(context)!.resetFilters),
                                  onPressed: _clearAllFilters,
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadProcedures,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) => _procedureCard(filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(AppLocalizations.of(context)!.newRecord,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistroPage()));
          _loadProcedures(); // recarga al volver
        },
      ),
    );
  }

  Widget _procedureCard(Map<String, dynamic> p) {
    final id = p['id'].toString();
    final codigoCaso = p['codigo_caso'] ?? 'PROC$id';
    final isExpanded = expandedId == id;
    final fecha = DateTime.tryParse(p['fecha'] ?? '') ?? DateTime.now();
    final tipo = p['tipo_cirugia'] ?? '';
    final isLegacy = p['legacy'] == true;
    final evaluador = p['firma_nombre'] ?? 'Sin evaluador';
    final items = (p['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return GestureDetector(
      onTap: () => setState(() => expandedId = isExpanded ? null : id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: isExpanded ? Border.all(color: primaryColor.withOpacity(0.4), width: 1.5) : null,
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              offset: const Offset(0, 2),
              color: Colors.black.withOpacity(0.05),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fila superior: Código Caso + Badges (Tipo + Legacy)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      codigoCaso,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: primaryColor,
                      ),
                    ),
                    if (isLegacy) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.amber.shade400, width: 0.8),
                        ),
                        child: Text(
                          "Legacy",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                _badge(tipo),
              ],
            ),
            const SizedBox(height: 6),

            // Grupo quirúrgico
            Text(
              p['grupo_quirurgico'] ?? 'Sin grupo quirúrgico',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 4),

            // Evaluador y Fecha
            Row(
              children: [
                Icon(Icons.person_outline, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    evaluador,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  DateFormat.yMd(Localizations.localeOf(context).languageCode).add_jm().format(fecha),
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11),
                ),
              ],
            ),

            // Despliegue de detalle expandido
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  _detailRow("ID del procedimiento", codigoCaso),
                  _detailRow("Grupo poblacional", p['grupo_poblacional'] ?? ''),
                  _detailRow("Tipo de cirugía", tipo),
                  _detailRow("Evaluador (Docente)", evaluador),
                  if (p['comentario_evaluador'] != null &&
                      p['comentario_evaluador'].toString().trim().isNotEmpty)
                    _detailRow("Comentario", p['comentario_evaluador']),

                  const SizedBox(height: 8),
                  Text(
                    "Procedimientos realizados:",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13, color: primaryColor),
                  ),
                  const SizedBox(height: 6),

                  if (items.isNotEmpty)
                    ...items.map((item) => _itemAttemptTile(item))
                  else if (isLegacy)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Registro migrado (resumen anterior)",
                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text("Intentos: ${p['intentos'] ?? 1}  •  Éxitos: ${p['exitos'] ?? 0}",
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        ],
                      ),
                    )
                  else
                    Text(AppLocalizations.of(context)!.noAttempts, style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 4),
                ],
              ),
              crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemAttemptTile(Map<String, dynamic> item) {
    final bool exito = item['exito'] == 1 || item['exito'] == true;
    final String nombre = item['nombre'] ?? item['procedure_type'] ?? 'Procedimiento';
    final int intentos = item['num_intentos'] ?? 1;
    final String? tecnica = item['tecnica'];

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: exito ? Colors.green.withOpacity(0.05) : Colors.red.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: exito ? Colors.green.shade300 : Colors.red.shade300,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Icon(
            exito ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: exito ? Colors.green.shade700 : Colors.red.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Row(
                  children: [
                    Text(
                      "Intentos: $intentos",
                      style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    if (tecnica != null && tecnica.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text("•", style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                      const SizedBox(width: 8),
                      Text(
                        "Técnica: $tecnica",
                        style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: exito ? Colors.green.shade100 : Colors.red.shade100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              exito ? AppLocalizations.of(context)!.success : AppLocalizations.of(context)!.failure,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: exito ? Colors.green.shade900 : Colors.red.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              child: Text(
                label,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.black87),
              ),
            ),
            Expanded(
              child: Text(value, style: const TextStyle(fontSize: 12, color: Colors.black87)),
            ),
          ],
        ),
      );

  Widget _badge(String tipo) {
    Color color;
    if (tipo == "Emergencia") {
      color = Colors.red;
    } else if (tipo == "Urgencia") {
      color = Colors.orange;
    } else {
      color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 0.8),
      ),
      child: Text(
        tipo.isNotEmpty ? tipo : "Programada",
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Future<void> _pickFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedFecha ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: "Filtrar por fecha del procedimiento",
      cancelText: "Cancelar",
      confirmText: "Aplicar",
    );
    if (picked != null) {
      setState(() => selectedFecha = picked);
    }
  }

  void _openGrupoSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final searchCtrl = TextEditingController();
        List<String> filtered = List.from(gruposIntervencion);

        return StatefulBuilder(builder: (context, setModal) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  height: 4,
                  width: 40,
                  decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(10)),
                ),
                const SizedBox(height: 16),
                Text(AppLocalizations.of(context)!.selectGroup,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: searchCtrl,
                    onChanged: (v) => setModal(() {
                      filtered =
                          gruposIntervencion.where((g) => g.toLowerCase().contains(v.toLowerCase())).toList();
                    }),
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!.searchGroup,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 280,
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => ListTile(
                      dense: true,
                      title: Text(filtered[i], style: const TextStyle(fontSize: 14)),
                      selected: selectedGrupo == filtered[i],
                      trailing: selectedGrupo == filtered[i]
                          ? Icon(Icons.check, color: primaryColor, size: 18)
                          : null,
                      onTap: () {
                        setState(() => selectedGrupo = filtered[i]);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }
}
