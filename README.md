# Gravity Ball

Gravity Ball es un videojuego móvil didáctico desarrollado con Flutter y Dart. El jugador controla una bola inclinando el teléfono, recoge objetivos para sumar puntos y evita los obstáculos para conservar sus vidas. También se puede jugar con controles táctiles, por ejemplo, en un emulador o en un dispositivo sin sensor disponible.

## Objetivo del juego

- **Clásico:** recoge diez objetivos y evita los obstáculos. La partida se completa al ganar con al menos 100 puntos.
- **Contrarreloj:** consigue puntos durante 60 segundos. La partida se completa cuando termina el tiempo con al menos 100 puntos.
- **Infinito espacial:** se desbloquea al completar Clásico y Contrarreloj con 100 puntos o más en cada modo. Sobrevive, recoge corazones y mantén una racha para encender la bola. Los obstáculos se mueven y los asteroides lentos quitan dos vidas al impactar.

Los modos normales comienzan con tres vidas. En Infinito espacial se pueden recuperar vidas con corazones, hasta un máximo de diez; no aparecen escudos. El juego incluye combos, potenciadores, dificultad progresiva y récords locales por modo.

## Sensores y controles

La aplicación utiliza el **acelerómetro** mediante el paquete [`sensors_plus`](https://pub.dev/packages/sensors_plus) (`^6.1.2`). No utiliza giroscopio ni sensor de proximidad para controlar el juego.

El acelerómetro mide la aceleración en los ejes X, Y y Z, incluida la componente de la gravedad. Cuando el teléfono está relativamente quieto, la orientación de esa componente en X e Y permite estimar la inclinación. El juego transforma esas lecturas en una dirección de movimiento para la bola; no interpreta Z como dirección de juego.

Para que el control sea estable, `GameInputController`:

1. Calibra la posición neutra usando 15 lecturas al iniciar o al solicitar **Calibrar posición**.
2. Suaviza las lecturas con un filtro de paso bajo (`α = 0.18`) y aplica una zona muerta para reducir pequeñas vibraciones.
3. Limita la inclinación procesada para evitar cambios bruscos en el movimiento.
4. Comprueba si el sensor está disponible. Si no recibe lecturas en dos segundos, o el stream falla, activa el control táctil y muestra el estado del sensor.

El dispositivo se mantiene en orientación vertical. Para probar sin teléfono, activa **Control manual** y usa el pad táctil en pantalla.

## Arquitectura

El proyecto separa el estado, las reglas del juego, la entrada del dispositivo, la persistencia y la presentación:

```mermaid
flowchart TD
    A[Acelerómetro] --> B[sensors_plus]
    B --> C[GameInputController]
    T[Control táctil] --> C
    C --> D[GamePage]
    D --> E[GameEngine]
    E --> F[GameState]
    F --> G[HUD, GameBoard y resultados]
    D --> H[GameProgressController]
    H --> I[GameProgressRepository]
    I --> J[SharedPreferences]
```

- `lib/main.dart`: configura y ejecuta la aplicación.
- `lib/game/models/game_state.dart`: estado inmutable de la partida, modos, vidas, puntuación, objetivos, obstáculos y potenciadores.
- `lib/game/logic/game_engine.dart`: ciclo de juego, movimiento, colisiones, puntuación, reglas, combos y progresión de dificultad.
- `lib/game/input/game_input_controller.dart`: acelerómetro, calibración, filtrado y control manual alternativo.
- `lib/game/data/game_progress_repository.dart`: guarda localmente la progresión y los récords mediante `shared_preferences`.
- `lib/game/presentation/game_page.dart`: coordina el motor, la entrada, el ciclo de vida de la aplicación y la persistencia.
- `lib/game/presentation/widgets/`: HUD, tablero, controles y overlays de selección, pausa y resultados.

## Instalación y ejecución

### Requisitos

- Flutter estable con Dart 3.4 o posterior dentro de la serie 3.x.
- Android Studio y Android SDK para ejecutar o compilar para Android.
- Un dispositivo Android o un emulador. Para usar la inclinación, el dispositivo debe tener acelerómetro.

Comprueba las herramientas y acepta las licencias de Android:

```bash
flutter doctor -v
flutter doctor --android-licenses
```

### Descargar y preparar el proyecto

```bash
git clone https://github.com/gabrielt007/flutter_ball.git
cd flutter_ball
flutter pub get
```

### Ejecutar

Conecta un dispositivo Android con la depuración USB activada o inicia un emulador. Lista los dispositivos y ejecuta la aplicación:

```bash
flutter devices
flutter run
```

Si hay varios dispositivos, indica su identificador:

```bash
flutter run -d ID_DEL_DISPOSITIVO
```

Al iniciar, calibra el teléfono manteniéndolo en la posición neutra. En un emulador o sin acelerómetro, activa **Control manual** y utiliza los botones táctiles.

## Compilar el APK de lanzamiento

Desde la carpeta raíz del proyecto, ejecuta:

```bash
flutter build apk --release
```

El APK se genera en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Para distribuir la aplicación, configura la firma de lanzamiento con tu propia clave según la documentación de Android y Flutter.

## Pruebas

Ejecuta el análisis estático y las pruebas automatizadas con:

```bash
flutter analyze
flutter test
```
