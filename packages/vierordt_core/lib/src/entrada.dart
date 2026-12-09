// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// packages/vierordt_core/lib/src/entrada.dart
//
// Lo que llega al núcleo para que responda, con su ORIGEN. Hoy solo existe el
// texto tecleado; el origen deja preparado el dictado (whisper.cpp, punto 15)
// o un sensor sin que haya que rediseñar el núcleo, y queda en la huella de la
// respuesta (de dónde vino la orden).

/// Canal por el que llegó una entrada.
enum OrigenEntrada {
  /// Texto escrito por la persona en la interfaz.
  teclado,

  /// Voz transcrita en el dispositivo.
  dictado,

  /// Señal de un sensor convertida en texto u orden.
  sensor,

  /// Petición de otro programa (p. ej. el servidor local).
  api,
}

/// Una entrada para el núcleo: el texto y por dónde llegó.
class Entrada {
  final String texto;
  final OrigenEntrada origen;

  const Entrada(this.texto, {this.origen = OrigenEntrada.teclado});
}
