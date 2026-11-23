import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';

import 'profile.dart';
import 'history.dart';
import 'cusum.dart';
import 'Register.dart';
import 'settings_page.dart';
import 'services/api_service.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _tabIndex = 0;
  // F2: Chat oculto por defecto
  final bool _chatHabilitado = false;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF00A89D);

    return Scaffold(
      backgroundColor: const Color(0xFFEDEDED),

      // FAB oculto si chat está deshabilitado
      floatingActionButton: (_chatHabilitado && _tabIndex == 0)
          ? FloatingActionButton(
              backgroundColor: primary,
              onPressed: () => setState(() => _tabIndex = 1),
              child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
            )
          : null,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        selectedItemColor: primary,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: "Inicio",
          ),
          if (_chatHabilitado)
            const BottomNavigationBarItem(
              icon: Icon(Icons.smart_toy_outlined),
              label: "Chat",
            ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: "Config",
          ),
        ],
      ),

      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: [
            const _HomeDashboard(),
            if (_chatHabilitado) const SizedBox.shrink(),
            const SettingsPage(),
          ],
        ),
      ),
    );
  }
}

/// =======================
///     HOME (DASHBOARD)
/// =======================
class _HomeDashboard extends StatefulWidget {
  const _HomeDashboard();

  @override
  State<_HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<_HomeDashboard> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _indicadores = [];

  // 9 procedimientos oficiales para los indicadores
  final List<Map<String, dynamic>> _procedimientosDef = [
    {"codigo": "iot_directa", "nombre": "IOT directa", "color": Colors.teal},
    {"codigo": "iot_indirecta", "nombre": "IOT indirecta", "color": Colors.lightBlue},
    {"codigo": "iot_nasotraqueal", "nombre": "IOT nasotraqueal", "color": Colors.indigoAccent},
    {"codigo": "mascara_laringea", "nombre": "Máscara laríngea", "color": Colors.deepPurpleAccent},
    {"codigo": "raquidea", "nombre": "Anestesia raquídea", "color": Colors.blueAccent},
    {"codigo": "epidural", "nombre": "Catéter epidural", "color": Colors.orangeAccent},
    {"codigo": "arterial_anatomica", "nombre": "Línea art. anatómica", "color": Colors.redAccent},
    {"codigo": "arterial_ecoguiada", "nombre": "Línea art. ecoguiada", "color": Colors.purpleAccent},
    {"codigo": "cvc", "nombre": "Catéter venoso central", "color": Colors.green},
  ];

  @override
  void initState() {
    super.initState();
    _loadMetrics();
    _ensureUserLoaded();
  }

  Future<void> _ensureUserLoaded() async {
    if (ApiService().currentUser == null) {
      try {
        await ApiService().getProfile();
        if (mounted) setState(() {});
      } catch (_) {}
    }
  }

  Future<void> _loadMetrics() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiService().getMetrics();
      final List<dynamic> listRaw = res['indicadores'] ?? [];
      final Map<String, dynamic> byCode = {};
      for (var item in listRaw) {
        if (item is Map) byCode[item['codigo']] = item;
      }

      final List<Map<String, dynamic>> merged = [];
      for (var def in _procedimientosDef) {
        final code = def['codigo'];
        final data = byCode[code];
        final total = data?['total'] ?? 0;
        final tasa = data?['tasa_exito'];

        merged.add({
          "codigo": code,
          "nombre": def['nombre'],
          "color": def['color'],
          "total": total,
          "percent": (tasa != null && total > 0) ? (tasa as num).toDouble() / 100.0 : 0.0,
          "label": (tasa != null && total > 0) ? "${(tasa as num).round()}%" : "0%",
        });
      }

      if (mounted) {
        setState(() {
          _indicadores = merged;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final isWide = c.maxWidth > 700;

        return RefreshIndicator(
          onRefresh: _loadMetrics,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, isWide: isWide),
                const SizedBox(height: 16),
                _buildMenuGrid(context, isWide: isWide),
                const SizedBox(height: 22),
                _buildResultsSection(),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, {required bool isWide}) {
    final user = ApiService().currentUser;
    final nombre = user?['nombre'] ?? 'Doc';
    final apellido = user?['apellido'] ?? '';
    final nombreCompleto = "$nombre $apellido".trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF3DD),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Bienvenido, Doc",
                  style: GoogleFonts.rubik(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey[900],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  nombreCompleto.isNotEmpty ? nombreCompleto : "Residente de Anestesiología",
                  style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.grey[800]),
                ),
                const SizedBox(height: 2),
                Text(
                  "24 de Julio de 2025",
                  style: GoogleFonts.rubik(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(_fadeRoute(const ProfilePage()));
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00A89D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.person_outline),
                  label: const Text("Ver perfil"),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: isWide ? 140 : 110,
            child: Image.asset(
              'assets/images/doctor.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuGrid(BuildContext context, {required bool isWide}) {
    final crossAxisCount = isWide ? 3 : 2;

    final actions = [
      _ActionCard(
        icon: Icons.bar_chart,
        title: "Cusum",
        color: const Color(0xFF00BFA6),
        onTap: () => Navigator.of(context).push(_fadeRoute(const CusumPage())),
      ),
      _ActionCard(
        icon: Icons.history,
        title: "Histórico",
        color: const Color(0xFF2979FF),
        onTap: () => Navigator.of(context).push(_fadeRoute(const HistoryPage())),
      ),
      _ActionCard(
        icon: Icons.folder,
        title: "Registro",
        color: const Color(0xFFFF7043),
        onTap: () async {
          final res = await Navigator.of(context).push(_fadeRoute(const RegistroPage()));
          if (res == true || mounted) {
            _loadMetrics();
          }
        },
      ),
    ];

    return GridView.builder(
      itemCount: actions.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: isWide ? 2.2 : 1.85,
      ),
      itemBuilder: (_, i) => actions[i],
    );
  }

  Widget _buildResultsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Resultados (Tasa de Éxito)",
              style: GoogleFonts.rubik(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.grey[850],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              onPressed: _loadMetrics,
              tooltip: "Recargar indicadores",
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_error != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red),
                const SizedBox(width: 10),
                Expanded(child: Text("No se pudieron cargar los indicadores: $_error")),
                TextButton(onPressed: _loadMetrics, child: const Text("Reintentar")),
              ],
            ),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _indicadores.map((ind) {
              return Container(
                width: 160,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ind['nombre'],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    CircularPercentIndicator(
                      radius: 36,
                      lineWidth: 7,
                      percent: (ind['percent'] as double).clamp(0.0, 1.0),
                      center: Text(
                        ind['label'],
                        style: GoogleFonts.rubik(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      progressColor: ind['color'],
                      backgroundColor: const Color(0xFFE0E0E0),
                      circularStrokeCap: CircularStrokeCap.round,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${ind['total']} proced.",
                      style: GoogleFonts.rubik(fontSize: 10, color: Colors.grey[600]),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Route _fadeRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, _, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.14),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.rubik(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
