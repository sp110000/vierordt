// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class TextosEs extends Textos {
  TextosEs([String locale = 'es']) : super(locale);

  @override
  String get idiomaSeccion => 'IDIOMA';

  @override
  String get idiomaTitulo => 'Idioma de la aplicación';

  @override
  String get idiomaSistema => 'Como el sistema';

  @override
  String get idiomaAviso =>
      'Vierordt responde en el idioma en que le escribas, sea cual sea el de la interfaz.';

  @override
  String get chatExportarTitulo => 'Exportar conversación';

  @override
  String get chatExportarPdf => 'Exportar a PDF';

  @override
  String get chatExportarTexto => 'Exportar a texto';

  @override
  String chatExportada(Object path) {
    return 'Conversación exportada:\n$path';
  }

  @override
  String chatErrorExportar(Object e) {
    return 'No se pudo exportar: $e';
  }

  @override
  String get chatModeloCargado => 'Modelo cargado. Ya puedes chatear.';

  @override
  String get chatCargarModelo => 'Cargar modelo .gguf';

  @override
  String get chatExportarTooltip => 'Exportar conversación';

  @override
  String get chatArrastraGguf => 'Arrastra aquí un archivo .gguf';

  @override
  String get chatSeleccionaGguf => 'Selecciona un archivo .gguf';

  @override
  String get chatGgufWeb =>
      'o pulsa para seleccionarlo · se guarda en tu navegador, no se sube a ningún servidor';

  @override
  String get chatGgufLocal =>
      'se queda en tu dispositivo, no se sube a ningún servidor';

  @override
  String get chatCargandoMemoria => 'Cargando en memoria…';

  @override
  String chatCopiado(Object valor0) {
    return '$valor0 % copiado';
  }

  @override
  String get chatSugerencia1 =>
      'Explícame un concepto complicado de forma sencilla';

  @override
  String get chatSugerencia2 =>
      'Resume las ideas principales de mis documentos';

  @override
  String get chatSugerencia3 => 'Ayúdame a redactar y revisar un texto';

  @override
  String get chatSugerencia4 => 'Escribe y explica un fragmento de código';

  @override
  String get chatLema => 'IA local · nada sale de tu dispositivo';

  @override
  String get chatBienvenida =>
      'Escribe lo que quieras: el modelo responde en tu dispositivo, sin conexión.\n\nAñade documentos PDF en la pestaña Fuentes cuando quieras que los use como contexto.';

  @override
  String get chatSugerencias => 'Sugerencias rápidas';

  @override
  String get chatEscribe => 'Escribe tu mensaje…';

  @override
  String chatPreparando(Object nombre) {
    return 'Preparando $nombre…';
  }

  @override
  String get elModelo => 'el modelo';

  @override
  String get chatTituloDefecto => 'Conversación';

  @override
  String get detener => 'Detener';

  @override
  String get sinResultados => 'Sin resultados';

  @override
  String get convBuscar => 'Buscar conversaciones…';

  @override
  String get convVacio => 'Sin conversaciones aún';

  @override
  String get convVacioSub => 'Empieza una conversación con tu modelo local';

  @override
  String get convNueva => 'Nueva conversación';

  @override
  String get convQuitarFavorito => 'Quitar de favoritos';

  @override
  String get convMarcarFavorito => 'Marcar como favorito';

  @override
  String get renombrar => 'Renombrar';

  @override
  String get eliminar => 'Eliminar';

  @override
  String get convRenombrarTitulo => 'Renombrar conversación';

  @override
  String get convNuevoNombre => 'Nuevo nombre';

  @override
  String get cancelar => 'Cancelar';

  @override
  String get guardar => 'Guardar';

  @override
  String convMensajes(Object messageCount) {
    return '$messageCount mensajes';
  }

  @override
  String get ayer => 'Ayer';

  @override
  String get fuentes => 'Fuentes';

  @override
  String get procesando => 'Procesando…';

  @override
  String get anadir => 'Añadir';

  @override
  String get fuentesPdf => 'Documento PDF';

  @override
  String get fuentesPdfSub => 'Guías, libros, apuntes… (con OCR en web)';

  @override
  String get fuentesCodigo => 'Ficheros de código';

  @override
  String get fuentesCodigoSub =>
      'Elige uno o varios para preguntar sobre ellos';

  @override
  String get fuentesCarpeta => 'Carpeta de un proyecto';

  @override
  String get fuentesCarpetaSub =>
      'Todo su código (sin dependencias ni compilados)';

  @override
  String get fuentesVacio =>
      'Aún no has añadido documentos.\nImporta un PDF o tu código para que el modelo lo use como contexto.';

  @override
  String get fuentesBuscar => 'Buscar documentos…';

  @override
  String fuentesDetalle(Object chunkCount, Object sizeKb) {
    return '$chunkCount fragmentos • $sizeKb KB';
  }

  @override
  String get fuentesSubiendo => 'Subiendo documento';

  @override
  String get fuentesNoCierres => 'No cierres la app mientras se procesa.';

  @override
  String get fuentesEliminarTitulo => '¿Eliminar documento?';

  @override
  String fuentesEliminarTexto(Object name) {
    return 'Se borrarán todos los fragmentos de \"$name\" del motor de búsqueda. Esta acción no se puede deshacer.';
  }

  @override
  String fuentesEliminado(Object name) {
    return '\"$name\" eliminado correctamente';
  }

  @override
  String get memoria => 'Memoria';

  @override
  String get memoriaExplicacion =>
      'Vierordt tiene en cuenta estos datos en todas las conversaciones. Escribe en el chat «Recuerda que …» o añádelos aquí. Se guardan solo en este dispositivo.';

  @override
  String get memoriaEjemplo => 'Ej.: Programo en Flutter y uso Windows';

  @override
  String get memoriaVacia => 'Todavía no hay nada guardado.';

  @override
  String get olvidar => 'Olvidar';

  @override
  String get burbujaDetenerLectura => 'Detener la lectura';

  @override
  String get burbujaLeer => 'Leer en voz alta (voz del dispositivo)';

  @override
  String get burbujaCopiar => 'Copiar respuesta';

  @override
  String get burbujaCopiada => 'Respuesta copiada';

  @override
  String get navChat => 'Chat';

  @override
  String get ajustes => 'Ajustes';

  @override
  String get sinConexion => 'Sin conexión · nada sale de este equipo';

  @override
  String citaFragmento(Object shortId) {
    return 'Fragmento $shortId…';
  }

  @override
  String get codigoVerAplicar => 'Ver y aplicar';

  @override
  String get copiar => 'Copiar';

  @override
  String get codigoCopiado => 'Código copiado';

  @override
  String get aplicarImportaAntes =>
      'Importa antes la carpeta del proyecto (Documentos → Añadir → Carpeta de un proyecto).';

  @override
  String aplicarQueProyecto(Object ruta) {
    return '¿En qué proyecto va $ruta?';
  }

  @override
  String aplicarCreado(Object ruta) {
    return '$ruta creado';
  }

  @override
  String aplicarActualizado(Object ruta) {
    return '$ruta actualizado (copia en .vierordt.bak)';
  }

  @override
  String aplicarErrorEscribir(Object e) {
    return 'No se pudo escribir: $e';
  }

  @override
  String get aplicarCrear => 'Crear fichero';

  @override
  String get aplicarCambios => 'Aplicar cambios';

  @override
  String get ajMotorActivo => 'MOTOR IA ACTIVO';

  @override
  String get ajGpu => 'ACELERACIÓN POR GPU';

  @override
  String get ajServidor => 'SERVIDOR LOCAL (PROGRAMACIÓN)';

  @override
  String get ajMemoriaLegal => 'MEMORIA, LEGAL Y SOPORTE';

  @override
  String get ajMotorLocal => 'Motor IA Local (GGUF) — Offline 100%';

  @override
  String get ajModoBasico => 'Modo Offline Básico (sin motor IA)';

  @override
  String get ajMotorActivoTitulo => 'Motor activo';

  @override
  String get ajGestionarExplicacion =>
      'Elige el modelo de IA del catálogo según la memoria de tu equipo, activa la búsqueda por significado en tus documentos o libera espacio.';

  @override
  String get ajGestionarModelos => 'Gestionar Modelos de IA';

  @override
  String ajCopiado(Object que) {
    return '$que copiado';
  }

  @override
  String get ajApiTitulo => 'API compatible con OpenAI';

  @override
  String get ajApiExplicacion =>
      'Usa el modelo cargado desde VS Code (Continue, Cline…) u otras herramientas de ESTE equipo. Solo escucha en 127.0.0.1 y pide el token.';

  @override
  String get ajUrlBase => 'URL base';

  @override
  String get ajToken => 'Token';

  @override
  String get ajModelo => 'Modelo';

  @override
  String get ajCambiarToken => 'Cambiar token';

  @override
  String get ajMemoriaSub =>
      'Lo que Vierordt recuerda en todas las conversaciones';

  @override
  String get ajAvisoLegal => 'Aviso legal y licencia';

  @override
  String get ajLicenciasTerceros => 'Licencias de terceros';

  @override
  String get ajDiagnostico => 'Diagnóstico del navegador';

  @override
  String get ajDiagnosticoSub => 'Espacio, modelos guardados y últimos errores';

  @override
  String get ajGpuCerrada =>
      'La app se cerró la última vez que usó la GPU, así que se ha desactivado. Vierordt usa el procesador.';

  @override
  String ajGpuEnUso(Object devices) {
    return 'En uso: $devices.';
  }

  @override
  String get ajGpuNinguna =>
      'No se detectó ninguna GPU compatible (Vulkan). Vierordt usa el procesador.';

  @override
  String get ajGpuReinicio => 'Se aplicará al reiniciar la app.';

  @override
  String get ajGpuProcesador => 'Vierordt usa el procesador.';

  @override
  String get ajGpuUsar => 'Usar GPU (experimental)';

  @override
  String citaFuentes(Object lista) {
    return 'Fuentes: $lista';
  }

  @override
  String citaDocumentos(Object lista) {
    return 'Documentos: $lista';
  }

  @override
  String aplicarResumen(
      Object proyecto, Object raiz, Object tipo, Object mas, Object menos) {
    return '$proyecto · $raiz\n$tipo: +$mas −$menos. Revisa antes de aplicar: el modelo puede equivocarse.';
  }

  @override
  String get aplicarFicheroNuevo => 'Fichero NUEVO';

  @override
  String get aplicarCambiosTipo => 'Cambios';

  @override
  String get ajGpuExplicacion =>
      'Con una tarjeta gráfica compatible con Vulkan las respuestas pueden ser varias veces más rápidas. Aún no se ha probado en muchos equipos: si la app se cierra, se desactiva sola.';

  @override
  String get ajGpuReabrir =>
      ' Cierra y vuelve a abrir Vierordt para aplicar el cambio.';
}
