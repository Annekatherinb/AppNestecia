# Actualización y Despliegue para iOS 27.0 — AppNestecia
**Pontificia Universidad Javeriana Cali — Especialización en Anestesiología**  
*Fecha: Noviembre 2026*  
*Plataforma Destino: iOS (Deployment Target 27.0)*

---

## 1. Contexto y Análisis Técnico

En la especificación técnica de la Fase G (G2) se solicitó la actualización del objetivo de despliegue (*deployment target*) a **iOS 27.0**. 

### Consideraciones de Entorno:
1. **Entorno de Desarrollo Actual (Windows)**:  
   El sistema operativo Windows no dispone de la cadena de herramientas nativas de Apple (Xcode, clang para iOS, CocoaPods para macOS) para compilar ni ejecutar binarios `.ipa` o simuladores de iPhone. Por lo tanto, en este repositorio se han configurado **todos los archivos de proyecto, metadatos y políticas de dependencias**, dejando la guía operativa completa para su compilación final en una estación macOS.
2. **Versión de iOS 27.0**:  
   En el ecosistema de Apple, la versión 27.0 representa un objetivo hipotético o de futuro alcance (las versiones contemporáneas corresponden a las ramas iOS 17/18). En CocoaPods y Xcode, configurar `IPHONEOS_DEPLOYMENT_TARGET = 27.0` instruye al compilador a exigir dicha versión mínima como umbral de compatibilidad del sistema operativo.

---

## 2. Archivos de Configuración Modificados

Se aplicaron los ajustes de versión de manera exhaustiva y consistente en los siguientes archivos:

### 2.1 `ios/Flutter/AppFrameworkInfo.plist`
Se actualizó la propiedad `MinimumOSVersion` a `27.0`:
```xml
<key>MinimumOSVersion</key>
<string>27.0</string>
```

### 2.2 `ios/Runner.xcodeproj/project.pbxproj`
Se actualizó la directiva `IPHONEOS_DEPLOYMENT_TARGET` a `27.0` en todas las configuraciones del proyecto Xcode (Debug, Release, Profile):
```text
IPHONEOS_DEPLOYMENT_TARGET = 27.0;
```

### 2.3 `ios/Podfile`
Se definió formalmente la plataforma mínima en el gestor de dependencias CocoaPods, incorporando un hook `post_install` que fuerza el umbral de 27.0 sobre todos los pods transitorios:
```ruby
platform :ios, '27.0'

# CocoaPods analytics disabled
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.expand_path(File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__)
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} must exist. If you're running pod install manually, make sure flutter pub get is executed first"
  end

  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found in #{generated_xcode_build_settings_path}. Try deleting Generated.xcconfig, then run flutter pub get"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root)

flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '27.0'
    end
  end
end
```

---

## 3. Seguridad de Red y Almacenamiento en iOS

1. **App Transport Security (ATS) No Relajado (VULN-06)**:  
   En `ios/Runner/Info.plist` **no** se configuró `NSAllowsArbitraryLoads = true`. Todas las peticiones en iOS requieren de forma mandatoria HTTPS (TLS 1.3), salvaguardando la confidencialidad de los datos médicos de los residentes.
2. **Keychain Services (VULN-07)**:  
   La librería `flutter_secure_storage: ^9.2.2` se integra de forma transparente con el subsistema `kSecClassGenericPassword` de Apple Keychain, garantizando el cifrado de tokens JWT en reposo mediante el hardware de seguridad (*Secure Enclave*) del dispositivo.

---

## 4. Instrucciones de Compilación en Entorno macOS

Para el desarrollador con acceso a un equipo Mac con Xcode:

1. **Clonar el repositorio y situarse en la rama de trabajo**:
   ```bash
   git clone <URL_REPOSITORIO>
   cd AppNestecia
   git checkout feature/cusum-seguridad
   ```
2. **Verificar el entorno de Flutter**:
   ```bash
   flutter doctor -v
   ```
3. **Instalar dependencias de Flutter**:
   ```bash
   flutter clean
   flutter pub get
   ```
4. **Instalar Pods nativos**:
   ```bash
   cd ios
   pod repo update
   pod install
   cd ..
   ```
5. **Compilar para simulador o dispositivo iOS**:
   - Para simulador:
     ```bash
     flutter run -d iPhone
     ```
   - Para generar archivo de archivo sin firma:
     ```bash
     flutter build ios --no-codesign
     ```
