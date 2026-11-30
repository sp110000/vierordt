// lib/app_version.dart
//
// Fuente única de verdad para la versión visible de la app.
//
// Debe mantenerse alineada con el campo `version` de `pubspec.yaml`
// (actualmente `1.2.0+5`; lo comprueba test/app_version_test.dart). No se usa `package_info_plus` para no añadir una
// dependencia nueva a un proyecto offline; al actualizar la versión, cambia
// AMBOS sitios (este archivo y `pubspec.yaml`).
const String kAppVersion = '1.2.0';
