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
    this.tecnica,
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
  late List<_ProcedureUIItem> procedimientos;

  bool _saving = false;
  final evaluadorController = TextEditingController();
  final comentarioController = TextEditingController();

  final SignatureController firmaController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
  );

  @override
  void initState() {
    super.initState();
    _initProcedimientos();
  }

  void _initProcedimientos() {
    procedimientos = [
      _ProcedureUIItem(key: "iot", label: "Intubación orotraqueal", tecnica: "directa"),
      _ProcedureUIItem(key: "iot_nasotraqueal", label: "Intubación nasotraqueal"),
      _ProcedureUIItem(key: "mascara_laringea", label: "Máscara laríngea"),
      _ProcedureUIItem(key: "raquidea", label: "Anestesia subaracnoidea (raquídea)"),
      _ProcedureUIItem(key: "epidural", label: "Catéter epidural"),
      _ProcedureUIItem(key: "arterial", label: "Línea arterial", tecnica: "anatomica"),
      _ProcedureUIItem(key: "cvc", label: "Catéter venoso central", tecnica: "anatomica"),
      _ProcedureUIItem(key: "bloqueo_regional", label: "Bloqueo regional"),
    ];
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
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text("Registro de Procedimiento", style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
        backgroundColor: primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardSection(
              title: "Grupo Poblacional",
              child: Row(
                children: [
                  _radioTile("Adulto", grupoPoblacional, (v) => setState(() => grupoPoblacional = v)),
                  _radioTile("Pediátrico", grupoPoblacional, (v) => setState(() => grupoPoblacional = v)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _cardSection(
              title: "Características de la Cirugía",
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
              title: "Grupo Quirúrgico",
              child: DropdownButtonFormField<String>(
                value: grupoQuirurgico,
                hint: const Text("Seleccionar grupo quirúrgico"),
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
              title: "Procedimientos Realizados",
              child: Column(
                children: procedimientos.map((item) => _buildProcedureTile(item)).toList(),
              ),
            ),
            const SizedBox(height: 14),
            _cardSection(
              title: "Evaluación Docente",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: evaluadorController,
                    decoration: const InputDecoration(
                      labelText: "Nombre del evaluador (obligatorio) *",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_pin),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: comentarioController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: "Comentarios del evaluador (opcional)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Firma digital del docente *", style: TextStyle(fontWeight: FontWeight.w600)),
                      TextButton.icon(
                        icon: const Icon(Icons.clear, size: 16),
                        label: const Text("Limpiar"),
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
              onPressed: _saving ? null : _guardar,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00205B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Guardar Registro", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
            title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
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
                    const Text("Técnica:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        _tecnicaRadio("Directa", "directa", item),
                        _tecnicaRadio("Indirecta (videolaringoscopio)", "indirecta", item),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ] else if (item.key == "cvc" || item.key == "arterial") ...[
                    const Text("Técnica:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        _tecnicaRadio("Anatómica", "anatomica", item),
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
                          const Text("Intentos: ", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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
                          const Text("Resultado: ", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ChoiceChip(
                            label: const Text("Éxito"),
                            selected: item.exito,
                            selectedColor: Colors.green.shade200,
                            onSelected: (sel) {
                              if (sel) setState(() => item.exito = true);
                            },
                          ),
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: const Text("Fallo"),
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
