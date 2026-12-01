import 'app_localizations.dart';

String procedureName(AppLocalizations l, String code, String fallback) => switch (code) {
  'iot_directa' => l.procedureIotDirecta,
  'iot_indirecta' => l.procedureIotIndirecta,
  'iot_nasotraqueal' => l.procedureIotNasotraqueal,
  'mascara_laringea' => l.procedureMascaraLaringea,
  'raquidea' => l.procedureRaquidea,
  'epidural' => l.procedureEpidural,
  'arterial_anatomica' => l.procedureArterialAnatomica,
  'arterial_ecoguiada' => l.procedureArterialEcoguiada,
  'cvc' => l.procedureCvc,
  'bloqueo_regional' => l.procedureBloqueoRegional,
  _ => fallback,
};
