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

  @override
  String get modGestion => 'Gestión de Modelos';

  @override
  String get modSemanticaTitulo => 'Búsqueda por significado en documentos';

  @override
  String get modSemanticaActiva =>
      'Activa. Encuentra en tus PDF los fragmentos relacionados con la pregunta aunque usen otras palabras.';

  @override
  String get modSemanticaDesactivada =>
      'Desactivada por ti. Vierordt solo busca en tus documentos los fragmentos que comparten palabras con la pregunta. El modelo sigue descargado: actívala de nuevo cuando quieras.';

  @override
  String modSemanticaInactiva(Object displayName, Object sizeMb) {
    return 'Sin ella, Vierordt solo encuentra en tus PDF los fragmentos que comparten palabras con la pregunta. Descarga el modelo $displayName ($sizeMb MB, una sola vez; después funciona sin conexión).';
  }

  @override
  String modActivar(Object sizeMb) {
    return 'Activar ($sizeMb MB)';
  }

  @override
  String get modDescargandoModelo => 'Descargando modelo…';

  @override
  String get modSemanticaActivada => 'Búsqueda por significado activada.';

  @override
  String modErrorActivar(Object error) {
    return 'No se pudo activar: $error';
  }

  @override
  String modTamano(Object estimatedSizeMb) {
    return 'Tamaño estimado: $estimatedSizeMb MB';
  }

  @override
  String get modRequerido =>
      'Este modelo es requerido para el funcionamiento principal.';

  @override
  String errorDetalle(Object error) {
    return 'Error: $error';
  }

  @override
  String get modCatalogo => 'Catálogo de modelos';

  @override
  String get modBuscarNuevos => 'Buscar nuevos';

  @override
  String get modRamDesconocida =>
      'No se pudo medir la memoria de este dispositivo; se asume 4 GB.';

  @override
  String modRam(Object valor0) {
    return 'Memoria del dispositivo: $valor0 GB. Se recomienda el mejor modelo que cabe con holgura.';
  }

  @override
  String modFormato(Object name) {
    return 'formato $name';
  }

  @override
  String get modLento => 'puede ir lento o no caber en memoria';

  @override
  String get modInstalado => 'Instalado';

  @override
  String get modInstalarRecomendado => 'Instalar (recomendado)';

  @override
  String get modInstalar => 'Instalar';

  @override
  String modInstalarTitulo(Object displayName) {
    return 'Instalar $displayName';
  }

  @override
  String get modSustituira =>
      'Sustituirá al modelo actual, que se borrará del dispositivo antes de descargar el nuevo. La descarga necesita conexión; después todo funciona sin internet.';

  @override
  String get modCatalogoActualizado => 'Catálogo actualizado.';

  @override
  String get modCatalogoReciente => 'Ya tienes el catálogo más reciente.';

  @override
  String get modCatalogoNoDisponible =>
      'La actualización del catálogo aún no está disponible en esta versión.';

  @override
  String get modCatalogoError =>
      'No se pudo consultar el catálogo. Comprueba la conexión.';

  @override
  String get modNoDescargado => 'No Descargado';

  @override
  String get modDescargando => 'Descargando';

  @override
  String get modEnDisco => 'En Disco';

  @override
  String get modCargando => 'Cargando';

  @override
  String get modListo => 'Listo';

  @override
  String get error => 'Error';

  @override
  String get modDescargar => 'Descargar';

  @override
  String get modCargarMemoria => 'Cargar en Memoria';

  @override
  String get modDescargarMemoria => 'Descargar de Memoria';

  @override
  String get modReintentar => 'Reintentar Descarga';

  @override
  String get mmEsperaRespuesta => 'Espera a que termine la respuesta en curso.';

  @override
  String mmNoCargo(Object displayName, Object e) {
    return 'No se pudo cargar $displayName: $e';
  }

  @override
  String get mmEligeModelo =>
      'Elige un modelo del catálogo o arrastra un archivo .gguf.';

  @override
  String get mmSinUrl => 'Modelo no configurado: falta la URL de descarga.';

  @override
  String get mmChecksum =>
      'La descarga se corrompió (checksum no coincide). Reintenta la descarga.';

  @override
  String get mmErrorRed =>
      'Error de red durante la descarga. Verifica tu conexión y reintenta.';

  @override
  String get mmNoGuardo =>
      'No se pudo guardar el archivo del modelo en el dispositivo.';

  @override
  String get mmFalloContexto => 'Fallo al inicializar el contexto del modelo.';

  @override
  String get mmCorrupto =>
      'Fallo al cargar el modelo. El archivo puede estar corrupto o incompleto. Por favor, elimínelo y descárguelo de nuevo.';

  @override
  String mmNoCargoSeleccionado(Object e) {
    return 'No se pudo cargar el modelo seleccionado: $e';
  }

  @override
  String get mmErrorDesconocido => 'Error desconocido';

  @override
  String get asPdfNoDisponible =>
      'La importación de documentos PDF no está disponible en esta plataforma.';

  @override
  String asErrorDocumento(Object e) {
    return 'Error en carga de documento: $e';
  }

  @override
  String get asIndexando => 'Indexando fragmentos…';

  @override
  String asIndexandoN(Object valor0, Object total) {
    return 'Indexando fragmentos $valor0/$total…';
  }

  @override
  String get asCodigoNoImportado => 'No se pudo importar el código.';

  @override
  String get asIndexandoCodigo => 'Indexando código…';

  @override
  String asErrorCodigo(Object e) {
    return 'Error al importar código: $e';
  }

  @override
  String get asSinSelector =>
      'Esta plataforma no permite seleccionar ficheros.';

  @override
  String asNoCargoModelo(Object e) {
    return 'No se pudo cargar el modelo: $e';
  }

  @override
  String asNoCargoFichero(Object fileName, Object e) {
    return 'No se pudo cargar \"$fileName\": $e';
  }

  @override
  String asErrorGenerar(Object error) {
    return '⚠️ Error al generar respuesta: $error';
  }

  @override
  String asNoGenero(Object e) {
    return '⚠️ No se pudo generar la respuesta: $e';
  }

  @override
  String get asSinConversacion => 'No hay una conversación activa.';

  @override
  String get asConvNoEncontrada => 'Conversación no encontrada.';

  @override
  String get asSinMensajes => 'No hay mensajes que exportar todavía.';

  @override
  String get asExportarNoDisponible =>
      'La exportación a fichero no está disponible en esta plataforma.';

  @override
  String asErrorEliminar(Object e) {
    return 'Fallo al eliminar documento: $e';
  }

  @override
  String get asSinModelo => 'Sin modelo cargado';

  @override
  String get asModeloLocal => 'Modelo local';

  @override
  String get ragDescargando => 'Descargando modelo';

  @override
  String get ragIndexando => 'Indexando documentos';

  @override
  String get ragNoInstalada => 'Búsqueda por significado no instalada.';

  @override
  String get ragSemantica => 'Búsqueda por significado';

  @override
  String get ragPalabras => 'Búsqueda por palabras clave';

  @override
  String asCargando(Object nombre, Object pct) {
    return 'Cargando $nombre…$pct';
  }

  @override
  String get modelo => 'modelo';

  @override
  String get sinModeloTitulo => '**No hay ningún modelo cargado.**';

  @override
  String get sinModeloTexto =>
      'Arrastra un archivo `.gguf` sobre el chat o selecciónalo con el botón de carga para empezar a conversar. Todo se procesa en tu dispositivo: el modelo no se sube a ningún servidor.';

  @override
  String sinModeloDocs(Object n) {
    return 'Tus documentos ya están indexados: se encontraron $n fragmento(s) relevantes para esta pregunta y se usarán como contexto en cuanto haya un modelo disponible.';
  }

  @override
  String pdfLeyendo(Object hechas, Object total) {
    return 'Leyendo página $hechas de $total…';
  }

  @override
  String pdfOcr(Object valor0, Object length) {
    return 'Reconociendo texto escaneado (página $valor0 de $length)…';
  }

  @override
  String get pdfSinTexto =>
      'No se pudo extraer contenido textual del PDF. Puede que sea un documento escaneado de baja calidad o esté vacío.';

  @override
  String get pdfError =>
      'Error al procesar el PDF. El archivo podría estar dañado, protegido con contraseña o en un formato no compatible.';

  @override
  String get impGuardando => 'Guardando documento…';

  @override
  String get impExtrayendo => 'Extrayendo texto del documento…';

  @override
  String impLeyendoFicheros(Object length) {
    return 'Leyendo $length ficheros…';
  }

  @override
  String impCodigoNombre(Object length) {
    return 'Código ($length ficheros)';
  }

  @override
  String get impBuscandoCodigo => 'Buscando código en la carpeta…';

  @override
  String impLeyendoCodigo(Object length) {
    return 'Leyendo código… $length ficheros';
  }

  @override
  String get impVariosWeb => 'En el navegador, elige varios ficheros.';

  @override
  String get expTitulo => 'Vierordt — Conversación';

  @override
  String expFecha(Object valor0) {
    return 'Fecha de exportación: $valor0';
  }

  @override
  String get expUsuario => 'Usuario';

  @override
  String get expAsistente => 'Asistente';

  @override
  String get expPie =>
      'Generado por Vierordt con un modelo local. Revisa el contenido: un modelo de lenguaje puede equivocarse.';

  @override
  String impResumenCodigo(Object valor0, Object length) {
    return '$valor0 ficheros, $length fragmentos';
  }

  @override
  String impSinCodigo(Object saltados) {
    return 'No se encontró código reconocible$saltados.';
  }

  @override
  String impBinariosSaltados(Object n) {
    return ' ($n ficheros binarios saltados)';
  }

  @override
  String get hwTitulo => 'Hardware y parámetros';

  @override
  String get hwSub => 'Contexto, caché, GPU y muestreo del modelo';

  @override
  String get hwPerfil => 'Perfil';

  @override
  String get hwGeneral => 'General (todos los modelos)';

  @override
  String hwDelModelo(Object modelo) {
    return 'Solo $modelo';
  }

  @override
  String get hwBasico => 'Básico';

  @override
  String get hwAvanzado => 'Avanzado';

  @override
  String get hwAuto => 'Automático';

  @override
  String get hwContexto => 'Contexto (tokens)';

  @override
  String get hwContextoAyuda =>
      'Cuánto texto tiene presente a la vez: historial y documentos. Más contexto usa más memoria y tarda más en empezar a responder.';

  @override
  String get hwCacheKv => 'Caché de contexto (KV)';

  @override
  String get hwCacheKvAyuda =>
      'q8_0 ocupa casi la mitad que f16 con una pérdida de calidad mínima; q4_0, menos aún pero con más pérdida.';

  @override
  String get hwTemperatura => 'Temperatura';

  @override
  String get hwTemperaturaAyuda =>
      'Baja: respuestas precisas y repetibles. Alta: más variadas.';

  @override
  String get hwMaxTokens => 'Longitud máxima de la respuesta (tokens)';

  @override
  String hwMemoria(Object kv) {
    return 'Caché KV estimada: $kv MB';
  }

  @override
  String get hwMemoriaAviso =>
      'Puede no caber en la memoria de este equipo: si la app se cierra o va lenta, baja el contexto o usa q8_0.';

  @override
  String get hwFlash => 'Flash attention';

  @override
  String get hwSi => 'Sí';

  @override
  String get hwNo => 'No';

  @override
  String get hwHilos => 'Hilos de CPU (generación)';

  @override
  String get hwHilosPrefill => 'Hilos de CPU (lectura del prompt)';

  @override
  String get hwLote => 'Lote lógico';

  @override
  String get hwLoteFisico => 'Lote físico';

  @override
  String get hwCapasGpu => 'Capas en GPU (-1 = todas)';

  @override
  String get hwDispositivoGpu => 'Dispositivo GPU (índice)';

  @override
  String get hwMlock => 'Fijar el modelo en RAM (mlock)';

  @override
  String get hwMmap => 'Mapear el modelo desde disco (mmap)';

  @override
  String get hwTopP => 'Top-p';

  @override
  String get hwTopK => 'Top-k';

  @override
  String get hwMinP => 'Min-p';

  @override
  String get hwRepeticion => 'Penalización por repetición';

  @override
  String get hwPresencia => 'Penalización por presencia';

  @override
  String get hwFrecuencia => 'Penalización por frecuencia';

  @override
  String get hwSemilla => 'Semilla';

  @override
  String get hwVacioAuto => 'Vacío = automático';

  @override
  String get hwGuardar => 'Guardar';

  @override
  String get hwRestaurar => 'Restaurar recomendados';

  @override
  String get hwGuardado => 'Ajustes guardados';

  @override
  String get hwRecargar => 'Recargar el modelo';

  @override
  String get hwRecargaPendiente =>
      'Hay cambios (contexto, caché, GPU…) que se aplican al recargar el modelo.';

  @override
  String get hwRecargado => 'Modelo recargado';

  @override
  String get hwNoRecargable =>
      'No se puede recargar ahora (sin modelo o respondiendo).';

  @override
  String hwContextoActual(Object n) {
    return 'Contexto en uso: $n tokens';
  }

  @override
  String get hwNoWeb =>
      'En el navegador no hay GPU, mlock ni mmap: esos ajustes no aplican.';

  @override
  String get hwValorInvalido => 'Valor no válido';

  @override
  String get hwMuestreoAyuda =>
      'La temperatura y el resto del muestreo se aplican en la siguiente respuesta, sin recargar.';
}
