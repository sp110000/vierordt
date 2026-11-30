// Arranque de Flutter SIN su service worker: lo sustituye `coi_sw.js`
// (registrado en `index.html`), que además activa el multihilo de wllama en
// hosts sin cabeceras COOP/COEP. No pueden convivir dos SW en el mismo ámbito.
{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load();
