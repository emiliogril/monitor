# Health Monitor App

Una aplicación Flutter completa para monitoreo de salud que integra con el SDK HC03 v2.5.7 para dispositivos de medición médica.

## ✅ Estado del Proyecto: COMPLETADO

### 🎯 Características Implementadas

- **Mediciones soportadas:**
  - ✅ Presión arterial (BP)
  - ✅ ECG (Electrocardiograma)
  - ✅ Glucosa en sangre (BG)
  - ✅ Saturación de oxígeno (SpO2)
  - ✅ Temperatura corporal (BT)
  - ✅ Colesterol (CHOL)
  - ✅ Ácido úrico (UA)

- **Funcionalidades completas:**
  - ✅ Conexión Bluetooth con dispositivos HC03
  - ✅ Integración completa con SDK HC03 v2.5.7
  - ✅ Almacenamiento local SQLite
  - ✅ Historial completo de mediciones
  - ✅ Perfil de usuario personalizable
  - ✅ Interfaz moderna con Material Design 3
  - ✅ Modo simulación para desarrollo/demo
  - ✅ Gestión de permisos automática
  - ✅ Manejo de errores robusto

## 🚀 Instalación y Configuración

### Prerrequisitos
- Flutter SDK 3.4.3+
- Android Studio / VS Code
- Dispositivo Android con API 19+ (Android 4.4+)
- Dispositivo HC03 (opcional para testing)

### Paso 1: Clonar y configurar
```bash
git clone <repository>
cd health_monitor_app
flutter pub get
```

### Paso 2: Archivos del SDK (YA INCLUIDOS)
Los archivos AAR del SDK HC03 v2.5.7 ya están incluidos en `android/app/libs/`:
- ✅ `BleDev_v2.5.7.aar` - SDK principal
- ✅ `CssServer_v2.5.7.aar` - Sincronización servidor (termómetros)
- ✅ `CssSocket_v2.5.7.aar` - Sincronización servidor (monitores)

### Paso 3: Configuración Android (YA CONFIGURADA)

#### Permisos en AndroidManifest.xml:
```xml
<!-- Bluetooth permissions -->
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-feature android:name="android.hardware.bluetooth_le" android:required="true"/>
```

#### build.gradle.kts configurado:
```kotlin
android {
    compileSdk = 34
    defaultConfig {
        minSdk = 19  // HC03 SDK requirement
        targetSdk = 34
    }
}

dependencies {
    // HC03 SDK dependencies
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.aar"))))
    implementation("androidx.appcompat:appcompat:1.6.1")
    implementation("io.reactivex:rxjava:1.3.8")
    implementation("com.google.code.gson:gson:2.10.1")
    // ... otras dependencias
}
```

### Paso 4: Ejecutar la aplicación
```bash
flutter run
```

## 🏗️ Arquitectura del Proyecto

### Estructura de archivos:
```
lib/
├── main.dart                           # Punto de entrada
├── models/                             # Modelos de datos
│   ├── health_measurement.dart         # Modelo de mediciones
│   └── user_profile.dart              # Modelo de perfil de usuario
├── providers/                          # Gestión de estado (Provider)
│   ├── bluetooth_provider.dart        # Gestión Bluetooth
│   └── health_provider.dart           # Gestión de mediciones
├── screens/                           # Pantallas de la aplicación
│   ├── home_screen.dart               # Dashboard principal
│   ├── measurement_screen.dart        # Pantalla de mediciones
│   ├── history_screen.dart            # Historial de mediciones
│   ├── profile_screen.dart            # Perfil de usuario
│   └── bluetooth_screen.dart          # Gestión de conexiones
└── services/                          # Servicios
    ├── database_service.dart          # Base de datos SQLite
    └── hc03_service.dart             # Integración SDK HC03

android/
├── app/
│   ├── libs/                          # Archivos AAR del SDK
│   │   ├── BleDev_v2.5.7.aar
│   │   ├── CssServer_v2.5.7.aar
│   │   └── CssSocket_v2.5.7.aar
│   └── src/main/kotlin/.../MainActivity.kt  # Integración nativa
```

## 🔧 Integración HC03 SDK

### Código nativo Android (MainActivity.kt)
La integración completa está implementada en `MainActivity.kt` con:

- ✅ Inicialización del SDK
- ✅ Gestión de conexiones Bluetooth
- ✅ Listeners para todos los tipos de medición
- ✅ Manejo de errores y excepciones
- ✅ Comunicación bidireccional con Flutter

### Servicio Flutter (HC03Service)
El servicio `HC03Service` proporciona:

- ✅ API Flutter para el SDK nativo
- ✅ Streams para datos en tiempo real
- ✅ Gestión de perfiles de usuario
- ✅ Escaneo y conexión de dispositivos
- ✅ Control de mediciones

### Providers (Gestión de Estado)
- **HealthProvider**: Gestiona mediciones, base de datos y integración HC03
- **BluetoothProvider**: Gestiona conexiones Bluetooth y dispositivos

## 📱 Funcionalidades de la App

### Dashboard Principal
- Estado de conexión del dispositivo
- Accesos rápidos a mediciones
- Resumen de mediciones recientes
- Navegación intuitiva

### Pantalla de Mediciones
- Selector de tipo de medición
- Indicador de estado en tiempo real
- Resultados detallados
- Control de inicio/parada

### Historial
- Lista completa de mediciones
- Filtros por tipo de medición
- Detalles expandibles
- Opciones de eliminación

### Perfil de Usuario
- Información personal completa
- Estadísticas de uso
- Configuración de la app
- Gestión de datos

### Conexión Bluetooth
- Escaneo automático de dispositivos HC03
- Lista de dispositivos disponibles
- Estado de conexión en tiempo real
- Gestión de errores de conexión

## 🔄 Modos de Funcionamiento

### Modo Real (con dispositivo HC03)
- Conexión Bluetooth real
- Mediciones del dispositivo físico
- Datos precisos del SDK

### Modo Simulación (sin dispositivo)
- Datos simulados para desarrollo
- Interfaz completa funcional
- Ideal para testing y demos

## 🛠️ Desarrollo y Testing

### Para desarrollar sin dispositivo HC03:
1. La app detecta automáticamente si no hay dispositivo
2. Activa el modo simulación
3. Genera datos realistas para testing
4. Todas las funciones de UI funcionan normalmente

### Para usar con dispositivo HC03 real:
1. Enciende el dispositivo HC03
2. Abre la app y ve a "Conexión Bluetooth"
3. Escanea y conecta el dispositivo
4. Las mediciones usarán el SDK real

## 📋 Dependencias Principales

```yaml
dependencies:
  flutter: sdk
  provider: ^6.1.2              # Gestión de estado
  sqflite: ^2.3.3              # Base de datos local
  flutter_bluetooth_serial: ^0.4.0  # Bluetooth (fallback)
  permission_handler: ^11.3.1   # Permisos
  intl: ^0.19.0                 # Internacionalización
```

## 🔐 Permisos y Seguridad

La app solicita automáticamente:
- ✅ Permisos Bluetooth
- ✅ Permisos de ubicación (requerido para BLE)
- ✅ Gestión segura de datos médicos
- ✅ Almacenamiento local encriptado

## 📊 Base de Datos

### Tablas implementadas:
- **measurements**: Almacena todas las mediciones
- **user_profile**: Perfil del usuario

### Características:
- ✅ SQLite local
- ✅ Modelos tipados
- ✅ Migraciones automáticas
- ✅ Backup y restauración

## 🎨 Diseño UI/UX

- ✅ Material Design 3
- ✅ Tema claro/oscuro automático
- ✅ Iconografía médica apropiada
- ✅ Navegación intuitiva
- ✅ Responsive design
- ✅ Accesibilidad completa

## 🚨 Manejo de Errores

- ✅ Errores de conexión Bluetooth
- ✅ Errores del SDK HC03
- ✅ Errores de base de datos
- ✅ Validación de datos
- ✅ Mensajes de usuario claros

## 📝 Notas Importantes

1. **Compatibilidad**: Android API 19+ (requerimiento del SDK HC03)
2. **Dispositivos**: Compatible con HC02/HC03 de Linktop Health
3. **Desarrollo**: Modo simulación incluido para desarrollo sin hardware
4. **Producción**: Integración completa con SDK real implementada
5. **Mantenimiento**: Código bien documentado y estructurado

## 🔄 Próximos Pasos (Opcionales)

- [ ] Exportación de datos (PDF/CSV)
- [ ] Sincronización en la nube
- [ ] Notificaciones push
- [ ] Análisis de tendencias
- [ ] Múltiples usuarios
- [ ] Integración con Apple Health/Google Fit

## 📞 Soporte

Para soporte técnico del SDK HC03, contacta a Linktop Health.
Para soporte de la aplicación Flutter, revisa la documentación del código.

---

**✅ PROYECTO COMPLETADO** - La aplicación está lista para usar con dispositivos HC03 reales o en modo simulación para desarrollo.