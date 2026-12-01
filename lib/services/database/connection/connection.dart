// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/services/database/connection/connection.dart
//
// Selección del backend de la base de datos drift por plataforma, con imports
// condicionales: en web se compila `connection_web.dart` (drift/wasm, sqlite3
// en WebAssembly), y en el resto `connection_native.dart` (drift/native,
// sqlite3 FFI). `database.dart` llama a `openConnection()` sin conocer la
// plataforma — así el bundle de web no arrastra el binding FFI de sqlite3 (que
// no compila a JS).
export 'connection_native.dart'
    if (dart.library.js_interop) 'connection_web.dart';
