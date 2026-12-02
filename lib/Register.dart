import 'l10n/procedure_name.dart';
import 'l10n/app_localizations.dart';
import 'assistant/panel.dart';
// lib/Register.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:signature/signature.dart';
import 'dart:convert';

import 'services/api_service.dart';

class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _ProcedureUIItem {
  final String key;
  final String label;
  bool realizado;
  int intentos;
  bool exito;
  String? tecnica; // 'directa'/'indirecta', 'anatomica'/'ecoguiada'

  _ProcedureUIItem({
    required this.key,
    required this.label,
  })  : realizado = false,
        intentos = 1,
        exito = true;
}

class _RegistroPageState extends State<RegistroPage> with TickerProviderStateMixin {
  final Color primaryColor = const Color(0xFF5ED3C6);

  String? grupoPoblacional;
  String? grupoQuirurgico;
  String? tipoCirugia;

  final List<String> gruposQuirurgicos = [
    "Cirugía general", "Cirugía pediátrica", "Obstetricia",
    "Ortopedia", "Ginecología", "Oftalmología", "Urología",
    "Neurocirugía", "ORL", "Cirugía plástica",
    "Cirugía cardiovascular", "Cirugía de tórax", "Cirugía maxilofacial"
  ];

  // Procedimientos con configuración individual (F4)
  List<_ProcedureUIItem> procedimientos = [];
  Map<String, Set<String>> _availableTechniques = {};
  bool _loadingCatalog = true;
  Object? _catalogError;

  bool _saving = false;
  final evaluadorController = TextEditingController();
  final comentarioController = TextEditingController();

  final SignatureController firmaController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loadingCatalog = true;
      _catalogError = null;
    });
    try {
      final catalog = await ApiService().getProcedureTypes();
      final items = <String, _ProcedureUIItem>{};
      final techniques = <String, Set<String>>{};
      for (final entry in catalog) {
        final code = entry['codigo'] as String;
        final name = entry['nombre'] as String;
        if (code == 'iot_directa' || code == 'iot_indirecta') {
          items.putIfAbsent('iot', () => _ProcedureUIItem(
            key: 'iot', label: 'Intubación orotraqueal',
          ));
          (techniques['iot'] ??= {}).add(code.substring(4));
        } else if (code == 'arterial_anatomica' || code == 'arterial_ecoguiada') {
          items.putIfAbsent('arterial', () => _ProcedureUIItem(
            key: 'arterial', label: 'Línea arterial',
          ));
          (techniques['arterial'] ??= {}).add(code.substring(9));
        } else {
          items[code] = _ProcedureUIItem(key: code, label: name);
          if (code == 'cvc') techniques[code] = {'anatomica', 'ecoguiada'};
        }
      }
      if (!mounted) return;
      setState(() {
        procedimientos = items.values.toList();
        _availableTechniques = techniques;
      });
    } catch (error) {
      if (mounted) setState(() => _catalogError = error);
    } finally {
      if (mounted) setState(() => _loadingCatalog = false);
    }
  }

  @override
  void dispose() {
    evaluadorController.dispose();
    comentarioController.dispose();
    firmaController.dispose();
    super.dispose();
  }

  // ─── GUARDAR EN BACKEND (F4) ──────────────────────────────────
  Future<void> _guardar() async {
    if (grupoPoblacional == null) {
      _showMsg("Selecciona el grupo poblacional");
      return;
    }
    if (tipoCirugia == null) {
      _showMsg("Selecciona las características de la cirugía");
      return;
    }
    if (grupoQuirurgico == null) {
      _showMsg("Selecciona el grupo quirúrgico");
      return;
    }

    // Al menos un procedimiento realizado
    final realizados = procedimientos.where((p) => p.realizado).toList();
    if (realizados.isEmpty) {
      _showMsg("Debe marcar 'Sí' en al menos un procedimiento realizado.");
      return;
    }

    if (realizados.any((p) =>
        _availableTechniques.containsKey(p.key) && p.tecnica == null)) {
      _showMsg('Selecciona la técnica de cada procedimiento que la requiere.');
      return;
    }

    final nombreEvaluador = evaluadorController.text.trim();
    if (nombreEvaluador.isEmpty) {
      _showMsg("El nombre del evaluador es obligatorio.");
      return;
    }

    if (firmaController.isEmpty) {
      _showMsg("La firma digital del evaluador es obligatoria.");
      return;
    }

    setState(() => _saving = true);

    try {
      final bytes = await firmaController.toPngBytes();
      String? firmaB64;
      if (bytes != null) firmaB64 = base64Encode(bytes);

      // Mapear cada procedimiento seleccionado al payload del backend
      final List<Map<String, dynamic>> itemsPayload = [];
      for (var p in realizados) {
        String ptypeCode = p.key;
        String? tec = p.tecnica;

        if (p.key == "iot") {
          ptypeCode = (p.tecnica == "indirecta") ? "iot_indirecta" : "iot_directa";
        } else if (p.key == "arterial") {
          ptypeCode = (p.tecnica == "ecoguiada") ? "arterial_ecoguiada" : "arterial_anatomica";
        } else if (p.key == "cvc") {
          ptypeCode = "cvc";
        }

        itemsPayload.add({
          "procedure_type": ptypeCode,
          "exito": p.exito ? 1 : 0,
          "num_intentos": p.intentos,
          "tecnica": tec,
        });
      }

      await ApiService().createProcedure(
        grupoPoblacional:    grupoPoblacional!,
        tipoCirugia:         tipoCirugia!,
        grupoQuirurgico:     grupoQuirurgico!,
        firmaNombre:         nombreEvaluador,
        comentarioEvaluador: comentarioController.text.trim().isEmpty ? null : comentarioController.text.trim(),
        firmaBase64:         firmaB64,
        items:               itemsPayload,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Registro de procedimiento guardado exitosamente"),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // Devuelve true para recargar métricas en inicio
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        actions: const [AssistantButton()],
        title: Text(AppLocalizations.of(context)!.procedureForm, style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
        backgroundColor: primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardSection(
              title: AppLocalizations.of(context)!.population,
              child: Row(
                children: [
                  _radioTile("Adulto", grupoPoblacional, (v) => setState(() => grupoPoblacional = v)),
                  _radioTile("Pediátrico", grupoPoblacional, (v) => setState(() => grupoPoblacional = v)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _cardSection(
              title: AppLocalizations.of(context)!.surgery,
              child: Row(
                children: [
                  _radioTile("Emergencia", tipoCirugia, (v) => setState(() => tipoCirugia = v)),
                  _radioTile("Urgencia", tipoCirugia, (v) => setState(() => tipoCirugia = v)),
                  _radioTile("Programada", tipoCirugia, (v) => setState(() => tipoCirugia = v)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _cardSection(
              title: AppLocalizations.of(context)!.surgicalGroup,
              child: DropdownButtonFormField<String>(
                value: grupoQuirurgico,
                hint: Text(AppLocalizations.of(context)!.chooseGroup),
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: gruposQuirurgicos
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) => setState(() => grupoQuirurgico = v),
              ),
            ),
            const SizedBox(height: 14),
            // Sección de procedimientos con resultados individuales (F4)
            _cardSection(
              title: AppLocalizations.of(context)!.performed,
              child: Column(
                children: [
                  if (_loadingCatalog) const CircularProgressIndicator(),
                  if (_catalogError != null)
                    TextButton(
                      onPressed: _loadCatalog,
                      child: const Text('No se pudo cargar el catálogo. Reintentar'),
                    ),
                  ...procedimientos.map(_buildProcedureTile),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _cardSection(
              title: AppLocalizations.of(context)!.evaluation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: evaluadorController,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.evaluatorName,
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_pin),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: comentarioController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.evaluatorComment,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppLocalizations.of(context)!.signature, style: TextStyle(fontWeight: FontWeight.w600)),
                      TextButton.icon(
                        icon: const Icon(Icons.clear, size: 16),
                        label: Text(AppLocalizations.of(context)!.clear),
                        onPressed: () => firmaController.clear(),
                      ),
                    ],
                  ),
                  Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Signature(
                      controller: firmaController,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving || _loadingCatalog || _catalogError != null ? null : _guardar,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00205B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(AppLocalizations.of(context)!.saveCase, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProcedureTile(_ProcedureUIItem item) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: item.realizado ? Colors.teal.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: item.realizado ? Colors.teal.shade300 : Colors.grey.shade300),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(switch(item.key) { "iot" => AppLocalizations.of(context)!.oralIntubation, "arterial" => AppLocalizations.of(context)!.arterialLine, _ => procedureName(AppLocalizations.of(context)!,item.key,item.label) }, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text(
              item.realizado ? "Realizado: Sí" : "Realizado: No",
              style: TextStyle(
                color: item.realizado ? Colors.teal.shade800 : Colors.grey.shade600,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            value: item.realizado,
            activeColor: Colors.teal,
            onChanged: (val) {
              setState(() => item.realizado = val);
            },
          ),
          if (item.realizado) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selector de Técnica cuando aplica (IOT, CVC, Línea arterial)
                  if (item.key == "iot") ...[
                    Text(AppLocalizations.of(context)!.technique, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        if (_availableTechniques[item.key]?.contains('directa') ?? false)
                          _tecnicaRadio("Directa", "directa", item),
                        if (_availableTechniques[item.key]?.contains('indirecta') ?? false)
                          _tecnicaRadio("Indirecta (videolaringoscopio)", "indirecta", item),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ] else if (item.key == "cvc" || item.key == "arterial") ...[
                    Text(AppLocalizations.of(context)!.technique, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        if (_availableTechniques[item.key]?.contains('anatomica') ?? false)
                          _tecnicaRadio("Anatómica", "anatomica", item),
                        if (_availableTechniques[item.key]?.contains('ecoguiada') ?? false)
                          _tecnicaRadio("Ecoguiada", "ecoguiada", item),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Stepper de Intentos (1 a 20)
                      Row(
                        children: [
                          Text(AppLocalizations.of(context)!.attempts, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.blueGrey),
                            onPressed: item.intentos > 1
                                ? () => setState(() => item.intentos--)
                                : null,
                          ),
                          Text("${item.intentos}", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, color: Colors.blueGrey),
                            onPressed: item.intentos < 20
                                ? () => setState(() => item.intentos++)
                                : null,
                          ),
                        ],
                      ),
                      // Selector Éxito Sí/No
                      Row(
                        children: [
                          Text(AppLocalizations.of(context)!.outcome, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ChoiceChip(
                            label: Text(AppLocalizations.of(context)!.success),
                            selected: item.exito,
                            selectedColor: Colors.green.shade200,
                            onSelected: (sel) {
                              if (sel) setState(() => item.exito = true);
                            },
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(AppLocalizations.of(context)!.failure),
                            selected: !item.exito,
                            selectedColor: Colors.red.shade200,
                            onSelected: (sel) {
                              if (sel) setState(() => item.exito = false);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tecnicaRadio(String label, String value, _ProcedureUIItem item) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: item.tecnica,
          activeColor: Colors.teal,
          onChanged: (v) => setState(() => item.tecnica = v),
        ),
        Text(label, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _cardSection({required String title, required Widget child}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade800)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _radioTile(String label, String? groupVal, Function(String?) onChanged) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<String>(
            value: label,
            groupValue: groupVal,
            activeColor: primaryColor,
            onChanged: onChanged,
          ),
          Flexible(child: Text(label, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}
