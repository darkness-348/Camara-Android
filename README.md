# AgroCampo Inspector – Cámara, Micrófono, Permisos y Empaquetado Release (MVI)

Aplicación móvil **Offline-First** en Flutter para inspección de campo agroindustrial en Tarija (viñedos y huertos frutícolas), integrando captura fotográfica real, grabación/reproducción de notas de voz en almacenamiento privado, gestión segura de permisos nativos de Android bajo arquitectura **MVI** y empaquetado **Release firmado con R8**.

## Arquitectura MVI
- **Model (`lib/mvi/inspector_state.dart`):** estado inmutable `InspectorState` y enum `EstadoPermiso` (`desconocido`, `concedido`, `denegado`, `denegadoPermanente`).
- **Intents (`lib/mvi/inspector_intent.dart`):** acciones selladas (`sealed class InspectorIntent`) para permisos, Ajustes del sistema, cámara, grabación, reproducción y limpieza.
- **Controller / Store (`lib/mvi/inspector_controller.dart` + `lib/mvi/hardware_gateway.dart`):** punto único `dispatch(InspectorIntent)` sobre `ValueNotifier<InspectorState>` integrando `permission_handler`, `image_picker`, `record`, `just_audio` y `path_provider`.
- **View Pasiva (`lib/ui/inspector_screen.dart`):** renderiza reactivamente con `ValueListenableBuilder<InspectorState>` y re-verifica permisos al volver de Ajustes (`WidgetsBindingObserver`).

## Empaquetado, Firma Digital Segura y Optimización R8
- **Identidad y versión:** `applicationId = "bo.edu.upds.agrotech.agrotech_inspector"`, nombre comercial `AgroCampo Inspector`, versión `1.0.0+1`, `minSdk = 24`, `compileSdk = 37`.
- **Firma Digital (RSA 2048, validez 10.000 días ≈ 27,4 años):** configurada en `android/app/build.gradle.kts` mediante `android/key.properties` y `agrotech-release.jks`. **Ninguna clave privada ni archivo `key.properties` está expuesto en este repositorio** (bloqueados explícitamente en `.gitignore`).
- **R8 + ProGuard:** `isMinifyEnabled = true`, `isShrinkResources = true` y reglas de conservación en `android/app/proguard-rules.pro`.

| Artefacto compilado | Modo / Optimización | Tamaño | Reducción vs. Debug |
| :-- | :-- | :--: | :--: |
| `app-debug.apk` | Debug sin R8 | **157.41 MB** | — |
| `app-release.apk` | Universal Release firmado (v2) + R8 | **49.46 MB** | **-68.6%** |
| `app-arm64-v8a-release.apk` | Split-per-ABI (64-bit) + R8 | **18.03 MB** | **-88.5%** |
| `app-armeabi-v7a-release.apk` | Split-per-ABI (32-bit) + R8 | **15.74 MB** | **-90.0%** |

## Pruebas y Ejecución
```bash
flutter pub get
flutter analyze
flutter test -r expanded
flutter build apk --release
```
