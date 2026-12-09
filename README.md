# 🎮 Gravity Ball — Flutter

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white) ![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)

Proyecto didáctico de **Desarrollo de Aplicaciones Móviles**. Aprende a utilizar los sensores de un teléfono Android mediante un videojuego desarrollado con Flutter y Dart.

El objetivo es controlar una bolita inclinando el celular, recoger objetivos verdes y evitar obstáculos rojos.

## 📚 Contenido

- [Funcionalidades](#funcionalidades)
- [Instalación](#instalación)
- [Generar la APK](#generar-la-apk)
- [Arquitectura](#arquitectura)
- [Funcionamiento del sensor](#funcionamiento-del-sensor)
- [Física del juego](#física-del-juego)
- [Pruebas](#pruebas)
- [Retos del taller](#retos-del-taller)

## Funcionalidades

| Elemento | Comportamiento |
|---|---|
| 🟠 Bolita | Se mueve según la inclinación del dispositivo |
| 🟢 Objetivo | Otorga 10 puntos y cambia de posición |
| 🟥 Obstáculos | Restan una vida y devuelven la bolita al centro |
| ❤️ Vidas | Tres por partida en los modos normales; hasta diez en Infinito Espacial |
| 🕹️ Modos | Clásico: recoge 10 objetivos; Contrarreloj: logra la mayor puntuación en 60 segundos. Cada modo cuenta como completado al terminar con al menos 100 puntos |
| 🌌 Infinito Espacial | Se desbloquea al completar Clásico y Contrarreloj con al menos 100 puntos en cada uno; guarda el desbloqueo |
| ☄️ Eventos espaciales | Obstáculos móviles, asteroides lentos (dos vidas) y corazones recuperables; sin escudos |
| 🔥 Bola en llamas | En Infinito, racha de tres objetivos activa fuego y acelera la bola; se apaga al romperse el combo |
| 🔥 Combo | Recoge objetivos en menos de 3 segundos para multiplicar puntos (hasta x3) |
| ✨ Potenciadores | Escudo de un impacto o puntuación doble durante 8 segundos; aparecen cada 4 objetivos |
| 🏆 Récords | Puntaje máximo guardado por modo y visible en HUD/resultados |
| 📈 Dificultad | Cada 3 objetivos aumenta la aceleración y el límite de velocidad; aparecen más obstáculos |
| 📊 HUD | Puntaje, nivel, vidas, combo, modo y estado del sensor en tiempo real |
| ⏸️ Pausa y reinicio | Pausa manual o automática al salir de la app; reanuda o reinicia desde la barra superior |
| 🏁 Resultados | Pantallas distintas para victoria, derrota y fin del contrarreloj |
| Bordes | Rebote con pérdida de velocidad |
| Vibración | Retroalimentación háptica al recoger objetivos o chocar |
| Control alternativo | Flechas táctiles disponibles desde el inicio para probar sin sensor |
| Acelerómetro | Calibración inicial, suavizado de señal y fallback automático si no responde |
| Ciclo de vida | Pausa al salir de la aplicación |

## Instalación

### 1. Requisitos

- Flutter SDK estable con Dart 3.4 o superior (dentro de la serie 3.x).
- Android Studio, Android SDK y herramientas de plataforma.
- Git y un dispositivo Android o emulador.
- Plugins Flutter y Dart si se utiliza Android Studio como editor.

Comprueba el entorno:

```bash
flutter doctor -v
flutter doctor --android-licenses
```

### 2. Clonar el repositorio

```bash
git clone https://github.com/jzaldumbide/flutter_gravity_ball.git
cd flutter_gravity_ball
```

### 3. Preparar el proyecto

Si la carpeta `android/` ya existe, ejecuta únicamente `flutter pub get`. Si no existe, genera la configuración nativa con el SDK instalado:

**macOS / Linux**

```bash
bash preparar.sh
```

**Windows (PowerShell)**

```powershell
.\preparar.bat
```

Si no están disponibles los scripts, el equivalente es:

```bash
flutter create --platforms=android --org ec.edu.taller --project-name flutter_gravity_ball .
flutter pub get
```

No uses `--overwrite`: conserva los archivos Dart existentes. Abre la carpeta raíz del proyecto, no solamente `android/`, desde Android Studio o VS Code.

### 4. Ejecutar en el celular

1. Activa las opciones de desarrollador y la depuración USB en Android.
2. Conecta el teléfono mediante un cable de datos y acepta la autorización de depuración.
3. Ejecuta:

```bash
flutter devices
flutter run
```

Si hay varios dispositivos, utiliza `flutter run -d ID_DEL_DISPOSITIVO`.

Pulsa **Jugar / continuar**, inclina suavemente el teléfono y observa el movimiento. Para el emulador, activa **Control manual** y mantén pulsadas las flechas.

## Generar la APK

Para una prueba local:

```bash
flutter build apk --debug
```

Archivo resultante: `build/app/outputs/flutter-apk/app-debug.apk`.

Para generar una compilación optimizada:

```bash
flutter build apk --release
```

Archivo resultante: `build/app/outputs/flutter-apk/app-release.apk`. Para distribución formal configura una clave de firma propia.

Instala la APK de depuración con el teléfono conectado:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## Arquitectura

```mermaid
flowchart TD
    A[Acelerómetro Android] --> B[sensors_plus]
    B --> C[GameInputController]
    M[Control manual] --> C
    C --> D[GamePage]
    T[Ticker] --> E[GameEngine]
    D --> E
    E --> F[GameState]
    F --> G[Widgets de UI / GameBoard]
    E --> H[Colisiones, puntos, vidas y niveles]
    D --> I[HapticFeedback]
    D --> J[GameProgressController]
    J --> K[SharedPreferences]
```

### Estructura del código

```text
flutter_gravity_ball/
├── lib/
│   ├── main.dart
│   └── game/
│       ├── data/game_progress_repository.dart
│       ├── data/game_progress_repository.dart
│       ├── models/game_state.dart
│       ├── logic/game_engine.dart
│       ├── input/game_input_controller.dart
│       └── presentation/
│           ├── game_page.dart
│           └── widgets/
│               ├── game_board.dart
│               ├── game_controls.dart
│               ├── game_hud.dart
│               └── game_status_overlay.dart
├── test/
│   ├── game_test.dart
│   ├── game_input_controller_test.dart
│   └── game_progress_repository_test.dart
│   └── game_progress_repository_test.dart
├── android/            # Plataforma generada por Flutter
├── pubspec.yaml        # Dependencias
├── preparar.sh         # Preparación macOS/Linux
├── preparar.bat        # Preparación Windows
└── README.md
```

`GameState` contiene el estado observable; `GameEngine` aplica movimiento, colisiones, puntuación, vidas, pausa, variantes, potenciadores y progresión. `GameInputController` adapta el acelerómetro o los controles manuales. `GameProgressRepository` persiste desbloqueos y récords en `SharedPreferences`; `GamePage` coordina ciclo de vida y ticker, mientras el HUD, los controles, el tablero y los resultados reciben estado y callbacks.

El Modo Infinito Espacial se habilita al ganar Clásico y terminar Contrarreloj con al menos 100 puntos en cada modo. El selector y la pantalla de resultados muestran el estado completado o pendiente de ambos modos y si Infinito Espacial está bloqueado o desbloqueado. El selector recarga el progreso local al volver desde resultados. Se conservan las marcas máximas de cada modo, aunque la partida termine por derrota; una derrota no completa el modo, aunque el puntaje haya alcanzado 100.

## Funcionamiento del sensor

El proyecto utiliza [`sensors_plus`](https://pub.dev/packages/sensors_plus), declarado en `pubspec.yaml` como `^6.1.2`.

El acelerómetro mide aceleración en m/s², incluyendo la componente gravitatoria. No mide directamente el ángulo de inclinación; cuando el teléfono está relativamente quieto, la gravedad proyectada sobre sus ejes permite aproximar la inclinación. `GameInputController` toma 15 lecturas al iniciar o al pulsar **Calibrar posición** para establecer la posición neutra. Después aplica un filtro de paso bajo (`α = 0.18`), una zona muerta de `0.3 m/s²` y limita la inclinación para reducir cambios bruscos.

La disponibilidad se confirma al recibir la primera lectura. Si el stream informa un error o no llegan lecturas en dos segundos, la aplicación selecciona el control táctil y muestra el estado del sensor. El interruptor permite activar los botones antes de esa comprobación; en emuladores o equipos sin acelerómetro se pueden mantener pulsadas las flechas.

| Eje | Interpretación |
|---|---|
| X | Horizontal del dispositivo |
| Y | Vertical del dispositivo |
| Z | Perpendicular a la pantalla |

Se invierte X para adaptar el movimiento a las coordenadas de dibujo en orientación vertical. El juego usa X e Y; Z se muestra como dato de diagnóstico, pero no interviene en el movimiento. No requiere permiso de ubicación.

La suscripción se cancela en `dispose()` y se pausa cuando la aplicación pasa a segundo plano.

## Física del juego

El motor utiliza integración discreta: actualiza velocidad y posición en cada cuadro, considerando el tiempo transcurrido (`dt`).

```dart
velocity = (velocity + tilt * (95 * dt))
    * pow(.97, dt * 60).toDouble();
var p = ball + velocity * dt;
```

- `95`: aceleración base; aumenta un 12 % por nivel.
- `.97`: amortiguación que simula fricción.
- `450`: límite de velocidad inicial en píxeles lógicos por segundo; aumenta 35 por nivel hasta 600.
- `.65`: factor de restitución al rebotar.
- Cada tres objetivos aumenta el nivel y se activa un obstáculo adicional.
- En modo clásico, recoger diez objetivos concede la victoria. En contrarreloj, la sesión termina al agotarse el minuto.
- Tres vidas por partida; cada objetivo vale diez puntos base. Combos de tres y seis objetivos consecutivos aplican x2 y x3.
- Cada cuatro objetivos aparece un potenciador: el escudo absorbe un choque; los puntos dobles duran ocho segundos.
- Completar Clásico (victoria) y Contrarreloj (tiempo agotado) con al menos 100 puntos en cada modo desbloquea Infinito Espacial. El estado se guarda localmente.
- En Infinito, los obstáculos se desplazan, los corazones recuperan una vida hasta un máximo de diez y no aparecen escudos. Una racha de tres enciende y acelera la bola; romper el combo apaga las llamas. Asteroides ocasionales y lentos restan dos vidas.
- Se guarda y muestra el récord de cada modo, incluido Infinito Espacial.

La colisión con un obstáculo rectangular se calcula buscando el punto del rectángulo más cercano al centro de la bolita y comparando la distancia con su radio. Para los objetivos circulares se compara la distancia entre centros con la suma de radios.

## Kotlin nativo vs. Flutter

| Concepto | Kotlin Android | Flutter |
|---|---|---|
| Lenguaje | Kotlin | Dart |
| Sensor | SensorManager | sensors_plus |
| Eventos | SensorEventListener | StreamSubscription |
| Dibujo | View / Canvas | CustomPainter / Canvas |
| Redibujado | invalidate() | setState() |
| Ciclo de vida | onResume / onPause | WidgetsBindingObserver |
| Vibración | Vibrator | HapticFeedback |

## Pruebas

```bash
flutter analyze
flutter test
```

Prueba también en un celular físico: inclinación en cuatro direcciones, rebotes, suma de puntos, pérdida de vidas, reinicio y pausa al cambiar de aplicación.

### Solución de problemas

| Problema | Acción |
|---|---|
| No aparece el celular | Revisar cable, autorización USB y `flutter devices` |
| Faltan archivos Gradle | Generar `android/` siguiendo el paso 3 |
| Dependencias sin resolver | Ejecutar `flutter pub get` y revisar `flutter doctor -v` |
| Sensor no disponible | Activar el control manual |
| APK no instala | Revisar versión de Android, firma y espacio disponible |

## Retos del taller

| Nivel | Actividad |
|---|---|
| Básico | Cambiar colores, radios y sensibilidad |
| Básico | Mostrar la velocidad de la bolita |
| Intermedio | Incorporar niveles y nuevos obstáculos |
| Intermedio | Agregar un temporizador y dificultad progresiva |
| Avanzado | Guardar el récord localmente y añadir calibración del sensor |

**Entregable sugerido:** repositorio GitHub con el código modificado, descripción de los cambios, capturas de pantalla y video de funcionamiento en un celular.

## Recursos

- [Documentación de Flutter](https://docs.flutter.dev/)
- [Dart](https://dart.dev/)
- [sensors_plus](https://pub.dev/packages/sensors_plus)
- [Sensores de Android](https://developer.android.com/develop/sensors-and-location/sensors/sensors_overview)

---

**Autor:** Juan Pablo Zaldumbide · Material didáctico de Desarrollo de Aplicaciones Móviles.
