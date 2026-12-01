# Compilar AppNestecia en un Mac

El mínimo configurado es iOS 27.2.1. Los iPhone con versiones anteriores quedan excluidos. El proyecto hereda el mínimo en todas sus configuraciones del archivo Runner.xcodeproj/project.pbxproj. El Podfile aplica el mismo valor a las dependencias y Flutter/AppFrameworkInfo.plist lo declara en MinimumOSVersion. Para la universidad conviene evaluar iOS 18 con el inventario de dispositivos y probar el equipo más antiguo antes de bajar los tres valores.

Windows tiene Flutter 3.41.4. Para esta compilación usa Flutter estable 3.50 con Xcode 27.2 y un SDK compatible. Comprueba las [versiones de Apple](https://developer.apple.com/news/releases/) y las [plataformas de Flutter](https://docs.flutter.dev/reference/supported-platforms).

En el Mac instala Xcode, ábrelo una vez para aceptar la licencia e instalar los componentes iOS. Instala Flutter y CocoaPods. Desde la carpeta del proyecto ejecuta:

```sh
flutter doctor -v
flutter pub get
(cd ios && pod install --repo-update)
open ios/Runner.xcworkspace
```

En Xcode selecciona Runner, Signing & Capabilities, tu equipo y un Bundle Identifier autorizado. Conecta el iPhone, confía en el Mac y selecciona el dispositivo. Sustituye la dirección por la de la API institucional y ejecuta:

```sh
flutter build ios --dart-define=API_BASE_URL=https://api.example.org
```

Para distribución institucional coordina la firma con el equipo Apple Developer de la universidad. Para comprobar la compilación sin Mac personal, se incluye un workflow manual de GitHub Actions sin firma. Comprueba que la imagen macos-latest incluya el SDK requerido. La compilación queda pendiente de ejecución.
