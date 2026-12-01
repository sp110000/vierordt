// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/voz/voz.dart
//
// Lectura en voz alta de las respuestas. Solo con voces LOCALES del
// dispositivo (sin enviar texto a ningún servidor). Hoy solo en web
// (speechSynthesis); en nativo `disponible` es false.
export 'voz_io.dart' if (dart.library.js_interop) 'voz_web.dart';
