// lib/services/catalog/catalog_persistence.dart
//
// Persistencia mínima del catálogo: qué modelo del catálogo eligió el usuario
// y la última copia del manifiesto remoto (para seguir funcionando sin red).
// Seleccionado por plataforma con imports condicionales.
export 'catalog_persistence_io.dart'
    if (dart.library.js_interop) 'catalog_persistence_web.dart';
