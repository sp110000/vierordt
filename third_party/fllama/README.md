# fllama vendorizado

Copia de **fllama 0.0.1** (pub.dev, `sha256 a58f9163…de3b`) sin la carpeta
`example/`, con **un único cambio**: el parche T4 en
`src/android/src/main/jni.cpp` (marcado con `[Vierordt · T4]`).

## Por qué

`startCompletion` creaba ~4 referencias locales JNI por token emitido y no las
liberaba hasta terminar la generación. ART aborta el proceso al pasar de 512
referencias, es decir, hacia el token ~128 de cualquier respuesta con
streaming. Detalle, causa y verificación en `0001-jni-local-ref-overflow.patch`
(el hunk de ese fichero omite contexto y no aplica con `patch`; se aplicó a mano
en dos puntos exactos: `PushLocalFrame(32)` al abrir cada iteración que emite un
token y `PopLocalFrame(nullptr)` al cerrarla, sin `break`/`continue` entre medias).

## Estado

- ✅ Aplicado y analizado: `clang++ -std=c++20 -fsyntax-only` contra las
  cabeceras JNI del JDK → 0 errores, igual que el original.
- ⏳ **Sin verificar en dispositivo**: el contenedor de desarrollo no tiene SDK/NDK
  de Android. Verificación pendiente (ver el `.patch`):

  ```bash
  flutter clean && flutter pub get && flutter build apk --release
  adb logcat | grep -iE "local reference|GEN"
  ```

  Antes: abort con `local reference table overflow (max=512)` en respuestas de
  más de ~128 tokens. Después: la traza cierra con `[GEN#n] done … tokens=N`.

## Plataformas

fllama 0.0.1 **solo declara Android e iOS**. En macOS, Windows y Linux la app
compila, pero no hay motor de inferencia nativo (ver `docs/09`, D1).

## Actualizar

Si se sube de versión de fllama, vuelve a copiar el paquete aquí y reaplica el
cambio de `jni.cpp` (o comprueba si el upstream ya lo corrigió).
