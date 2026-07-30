# pdf.js vendorizado

`pdf.min.mjs` y `pdf.worker.min.mjs` de **pdfjs-dist 4.6.82**
(https://github.com/mozilla/pdf.js), licencia Apache-2.0.

## Por qué están aquí

El paquete `pdfx` declara un **plugin de web** en su `pubspec.yaml`:

```yaml
flutter:
  plugin:
    platforms:
      web:
        pluginClass: PdfxPlugin
        fileName: src/renderer/web/pdfx_plugin.dart
```

Eso hace que Flutter emita `PdfxPlugin.registerWith(registrar)` en el registrante
de plugins **generado**, y ese registrante se ejecuta al arrancar la app. La
registración la decide la **dependencia del pubspec**, no nuestros imports: da
igual que `WebPdfRasterizer` sea un stub y que nada en Dart llame a pdfx en web.

`PdfxPlugin.registerWith` construye `PdfxWeb()`, cuyo constructor hace:

```dart
assert(checkPdfjsLibInstallation(),
    'pdf.js not added in web/index.html. Run «flutter pub run pdfx:install_web»…');
```

y `checkPdfjsLibInstallation()` es `globalThis.pdfjsLib != null`.

Conclusión: **sin pdf.js cargado, la app no arranca en debug.** En release no se
nota porque Dart elimina los `assert`.

## Por qué en local y no desde un CDN

`flutter pub run pdfx:install_web` inyecta etiquetas que apuntan a
`cdn.jsdelivr.net`. No sirve aquí:

1. `Cross-Origin-Embedder-Policy: require-corp` —que la app necesita para el
   WebAssembly multihilo de wllama— **bloquea** cualquier subrecurso de otro
   origen que no envíe `Cross-Origin-Resource-Policy`.
2. El proyecto es offline por diseño.

Por eso los ficheros se sirven desde `web/pdfjs/` con rutas **relativas**, que
respetan `--base-href`.

## La versión está fijada

**4.6.82**, la que espera pdfx 2.9.2: su `bin/install_web.dart` declara
`const String pdfjsVersion = '4.6.82'` y comprueba consistencia de versión. Su
enlace `dart:js_interop` está escrito contra esa API.

Al actualizar `pdfx`, mira su `bin/install_web.dart` y, si cambió la versión,
sustituye estos dos ficheros:

```bash
V=<nueva-version>
curl -sSLo web/pdfjs/pdf.min.mjs \
  "https://cdn.jsdelivr.net/npm/pdfjs-dist@$V/build/pdf.min.mjs"
curl -sSLo web/pdfjs/pdf.worker.min.mjs \
  "https://cdn.jsdelivr.net/npm/pdfjs-dist@$V/build/pdf.worker.min.mjs"
```

**No ejecutes `pdfx:install_web`**: reintroduciría las etiquetas del CDN.

## Los cMaps NO están vendorizados

`web/index.html` apunta `cMapUrl` a `pdfjs/cmaps/`, un directorio que **no
existe** a propósito. Los cMaps solo hacen falta para extraer texto de PDFs con
codificaciones CJK, y en web **no se renderiza ni se rasteriza ningún PDF**: el
rasterizador declara `isSupported => false` y la extracción de texto la hace
syncfusion (Dart puro).

Lo que **no** se puede hacer es dejar `pdfRenderOptions` sin definir: pdfx caería
en `Constants.defaultPdfjsRenderOptions`, que apunta los cMaps a
`cdn.jsdelivr.net` (`pdfx/src/renderer/web/constants.dart:5`) y reintroduciría el
CDN por la puerta de atrás.

Si algún día se habilita el renderizado de PDF en web, vendoriza los cMaps aquí:

```bash
curl -sSLo /tmp/cmaps.tgz "https://registry.npmjs.org/pdfjs-dist/-/pdfjs-dist-4.6.82.tgz"
tar -xzf /tmp/cmaps.tgz -C /tmp package/cmaps
mv /tmp/package/cmaps web/pdfjs/cmaps
```

## Coste

- `pdf.min.mjs` · 330 KB · se carga en el arranque.
- `pdf.worker.min.mjs` · 1,4 MB · **perezoso**: solo se descarga al abrir un
  documento, algo que hoy no ocurre en web. No pesa en el arranque.
