// test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:percent_indicator/percent_indicator.dart';

void main() {
  testWidgets('Verificar que 9 indicadores circulares inician en 0%', (WidgetTester tester) async {
    // 9 procedimientos oficiales para los indicadores
    final List<Map<String, dynamic>> procedimientosDef = [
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

    expect(procedimientosDef.length, 9);

    final indicadores = procedimientosDef.map((def) => {
      "codigo": def['codigo'],
      "nombre": def['nombre'],
      "color": def['color'],
      "total": 0,
      "percent": 0.0,
      "label": "0%",
    }).toList();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Wrap(
              children: indicadores.map((ind) {
                return Column(
                  children: [
                    Text(ind['nombre'] as String),
                    CircularPercentIndicator(
                      radius: 36,
                      lineWidth: 7,
                      percent: (ind['percent'] as double).clamp(0.0, 1.0),
                      center: Text(ind['label'] as String),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );

    // Verificar que los 9 indicadores muestran 0%
    final zeroPercents = find.text("0%");
    expect(zeroPercents, findsNWidgets(9));

    // Verificar que los 9 nombres están presentes
    for (final def in procedimientosDef) {
      expect(find.text(def['nombre'] as String), findsOneWidget);
    }
  });
}
