// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TextosEn extends Textos {
  TextosEn([String locale = 'en']) : super(locale);

  @override
  String get idiomaSeccion => 'LANGUAGE';

  @override
  String get idiomaTitulo => 'App language';

  @override
  String get idiomaSistema => 'Same as system';

  @override
  String get idiomaAviso =>
      'Vierordt answers in the language you write in, whatever the interface language.';

  @override
  String get chatExportarTitulo => 'Export conversation';

  @override
  String get chatExportarPdf => 'Export to PDF';

  @override
  String get chatExportarTexto => 'Export to text';

  @override
  String chatExportada(Object path) {
    return 'Conversation exported:\n$path';
  }

  @override
  String chatErrorExportar(Object e) {
    return 'Could not export: $e';
  }

  @override
  String get chatModeloCargado => 'Model loaded. You can start chatting.';

  @override
  String get chatCargarModelo => 'Load .gguf model';

  @override
  String get chatExportarTooltip => 'Export conversation';

  @override
  String get chatArrastraGguf => 'Drop a .gguf file here';

  @override
  String get chatSeleccionaGguf => 'Select a .gguf file';

  @override
  String get chatGgufWeb =>
      'or click to select it · it stays in your browser, it is not uploaded to any server';

  @override
  String get chatGgufLocal =>
      'it stays on your device, it is not uploaded to any server';

  @override
  String get chatCargandoMemoria => 'Loading into memory…';

  @override
  String chatCopiado(Object valor0) {
    return '$valor0% copied';
  }

  @override
  String get chatSugerencia1 => 'Explain a complicated concept in simple terms';

  @override
  String get chatSugerencia2 => 'Summarize the main ideas of my documents';

  @override
  String get chatSugerencia3 => 'Help me write and review a text';

  @override
  String get chatSugerencia4 => 'Write and explain a piece of code';

  @override
  String get chatLema => 'Local AI · nothing leaves your device';

  @override
  String get chatBienvenida =>
      'Write whatever you like: the model answers on your device, offline.\n\nAdd PDF documents in the Sources tab when you want it to use them as context.';

  @override
  String get chatSugerencias => 'Quick suggestions';

  @override
  String get chatEscribe => 'Type your message…';

  @override
  String chatPreparando(Object nombre) {
    return 'Preparing $nombre…';
  }

  @override
  String get elModelo => 'the model';

  @override
  String get chatTituloDefecto => 'Conversation';

  @override
  String get detener => 'Stop';

  @override
  String get sinResultados => 'No results';

  @override
  String get convBuscar => 'Search conversations…';

  @override
  String get convVacio => 'No conversations yet';

  @override
  String get convVacioSub => 'Start a conversation with your local model';

  @override
  String get convNueva => 'New conversation';

  @override
  String get convQuitarFavorito => 'Remove from favorites';

  @override
  String get convMarcarFavorito => 'Mark as favorite';

  @override
  String get renombrar => 'Rename';

  @override
  String get eliminar => 'Delete';

  @override
  String get convRenombrarTitulo => 'Rename conversation';

  @override
  String get convNuevoNombre => 'New name';

  @override
  String get cancelar => 'Cancel';

  @override
  String get guardar => 'Save';

  @override
  String convMensajes(Object messageCount) {
    return '$messageCount messages';
  }

  @override
  String get ayer => 'Yesterday';

  @override
  String get fuentes => 'Sources';

  @override
  String get procesando => 'Processing…';

  @override
  String get anadir => 'Add';

  @override
  String get fuentesPdf => 'PDF document';

  @override
  String get fuentesPdfSub => 'Guides, books, notes… (with OCR on the web)';

  @override
  String get fuentesCodigo => 'Code files';

  @override
  String get fuentesCodigoSub => 'Pick one or more to ask about them';

  @override
  String get fuentesCarpeta => 'Project folder';

  @override
  String get fuentesCarpetaSub =>
      'All its code (no dependencies or build output)';

  @override
  String get fuentesVacio =>
      'You haven\'t added any documents yet.\nImport a PDF or your code so the model can use it as context.';

  @override
  String get fuentesBuscar => 'Search documents…';

  @override
  String fuentesDetalle(Object chunkCount, Object sizeKb) {
    return '$chunkCount chunks • $sizeKb KB';
  }

  @override
  String get fuentesSubiendo => 'Uploading document';

  @override
  String get fuentesNoCierres =>
      'Don\'t close the app while it is being processed.';

  @override
  String get fuentesEliminarTitulo => 'Delete document?';

  @override
  String fuentesEliminarTexto(Object name) {
    return 'All chunks of \"$name\" will be removed from the search engine. This cannot be undone.';
  }

  @override
  String fuentesEliminado(Object name) {
    return '\"$name\" deleted';
  }

  @override
  String get memoria => 'Memory';

  @override
  String get memoriaExplicacion =>
      'Vierordt takes this into account in every conversation. Write «Remember that …» in the chat or add it here. It is stored only on this device.';

  @override
  String get memoriaEjemplo => 'E.g.: I code in Flutter and use Windows';

  @override
  String get memoriaVacia => 'Nothing saved yet.';

  @override
  String get olvidar => 'Forget';

  @override
  String get burbujaDetenerLectura => 'Stop reading';

  @override
  String get burbujaLeer => 'Read aloud (device voice)';

  @override
  String get burbujaCopiar => 'Copy answer';

  @override
  String get burbujaCopiada => 'Answer copied';

  @override
  String get navChat => 'Chat';

  @override
  String get ajustes => 'Settings';

  @override
  String get sinConexion => 'Offline · nothing leaves this device';

  @override
  String citaFragmento(Object shortId) {
    return 'Chunk $shortId…';
  }

  @override
  String get codigoVerAplicar => 'View and apply';

  @override
  String get copiar => 'Copy';

  @override
  String get codigoCopiado => 'Code copied';

  @override
  String get aplicarImportaAntes =>
      'Import the project folder first (Documents → Add → Project folder).';

  @override
  String aplicarQueProyecto(Object ruta) {
    return 'Which project does $ruta belong to?';
  }

  @override
  String aplicarCreado(Object ruta) {
    return '$ruta created';
  }

  @override
  String aplicarActualizado(Object ruta) {
    return '$ruta updated (backup in .vierordt.bak)';
  }

  @override
  String aplicarErrorEscribir(Object e) {
    return 'Could not write: $e';
  }

  @override
  String get aplicarCrear => 'Create file';

  @override
  String get aplicarCambios => 'Apply changes';

  @override
  String get ajMotorActivo => 'ACTIVE AI ENGINE';

  @override
  String get ajGpu => 'GPU ACCELERATION';

  @override
  String get ajServidor => 'LOCAL SERVER (PROGRAMMING)';

  @override
  String get ajMemoriaLegal => 'MEMORY, LEGAL AND SUPPORT';

  @override
  String get ajMotorLocal => 'Local AI engine (GGUF) — 100% offline';

  @override
  String get ajModoBasico => 'Basic offline mode (no AI engine)';

  @override
  String get ajMotorActivoTitulo => 'Active engine';

  @override
  String get ajGestionarExplicacion =>
      'Choose the AI model from the catalog to fit your device\'s memory, turn on search by meaning in your documents, or free up space.';

  @override
  String get ajGestionarModelos => 'Manage AI models';

  @override
  String ajCopiado(Object que) {
    return '$que copied';
  }

  @override
  String get ajApiTitulo => 'OpenAI-compatible API';

  @override
  String get ajApiExplicacion =>
      'Use the loaded model from VS Code (Continue, Cline…) or other tools on THIS computer. It only listens on 127.0.0.1 and requires the token.';

  @override
  String get ajUrlBase => 'Base URL';

  @override
  String get ajToken => 'Token';

  @override
  String get ajModelo => 'Model';

  @override
  String get ajCambiarToken => 'Change token';

  @override
  String get ajMemoriaSub => 'What Vierordt remembers across all conversations';

  @override
  String get ajAvisoLegal => 'Legal notice and license';

  @override
  String get ajLicenciasTerceros => 'Third-party licenses';

  @override
  String get ajDiagnostico => 'Browser diagnostics';

  @override
  String get ajDiagnosticoSub => 'Storage, saved models and recent errors';

  @override
  String get ajGpuCerrada =>
      'The app closed the last time it used the GPU, so it has been turned off. Vierordt uses the processor.';

  @override
  String ajGpuEnUso(Object devices) {
    return 'In use: $devices.';
  }

  @override
  String get ajGpuNinguna =>
      'No compatible GPU (Vulkan) was detected. Vierordt uses the processor.';

  @override
  String get ajGpuReinicio => 'Takes effect when the app restarts.';

  @override
  String get ajGpuProcesador => 'Vierordt uses the processor.';

  @override
  String get ajGpuUsar => 'Use GPU (experimental)';

  @override
  String citaFuentes(Object lista) {
    return 'Sources: $lista';
  }

  @override
  String citaDocumentos(Object lista) {
    return 'Documents: $lista';
  }

  @override
  String aplicarResumen(
      Object proyecto, Object raiz, Object tipo, Object mas, Object menos) {
    return '$proyecto · $raiz\n$tipo: +$mas −$menos. Review before applying: the model can make mistakes.';
  }

  @override
  String get aplicarFicheroNuevo => 'NEW file';

  @override
  String get aplicarCambiosTipo => 'Changes';

  @override
  String get ajGpuExplicacion =>
      'With a Vulkan-compatible graphics card answers can be several times faster. Not yet tested on many machines: if the app closes, it turns itself off.';

  @override
  String get ajGpuReabrir => ' Close and reopen Vierordt to apply the change.';

  @override
  String get modGestion => 'Model management';

  @override
  String get modSemanticaTitulo => 'Search by meaning in documents';

  @override
  String get modSemanticaActiva =>
      'On. Finds the passages in your PDFs related to the question even when they use other words.';

  @override
  String get modSemanticaDesactivada =>
      'Turned off by you. Vierordt only finds passages in your documents that share words with the question. The model stays downloaded: turn it back on whenever you like.';

  @override
  String modSemanticaInactiva(Object displayName, Object sizeMb) {
    return 'Without it, Vierordt only finds the passages in your PDFs that share words with the question. Download the $displayName model ($sizeMb MB, once; it then works offline).';
  }

  @override
  String modActivar(Object sizeMb) {
    return 'Turn on ($sizeMb MB)';
  }

  @override
  String get modDescargandoModelo => 'Downloading model…';

  @override
  String get modSemanticaActivada => 'Search by meaning turned on.';

  @override
  String modErrorActivar(Object error) {
    return 'Could not turn on: $error';
  }

  @override
  String modTamano(Object estimatedSizeMb) {
    return 'Estimated size: $estimatedSizeMb MB';
  }

  @override
  String get modRequerido => 'This model is required for the main features.';

  @override
  String errorDetalle(Object error) {
    return 'Error: $error';
  }

  @override
  String get modCatalogo => 'Model catalog';

  @override
  String get modBuscarNuevos => 'Check for new ones';

  @override
  String get modRamDesconocida =>
      'Could not measure this device\'s memory; assuming 4 GB.';

  @override
  String modRam(Object valor0) {
    return 'Device memory: $valor0 GB. The best model that fits comfortably is recommended.';
  }

  @override
  String modFormato(Object name) {
    return '$name format';
  }

  @override
  String get modLento => 'may be slow or not fit in memory';

  @override
  String get modInstalado => 'Installed';

  @override
  String get modInstalarRecomendado => 'Install (recommended)';

  @override
  String get modInstalar => 'Install';

  @override
  String modInstalarTitulo(Object displayName) {
    return 'Install $displayName';
  }

  @override
  String get modSustituira =>
      'It will replace the current model, which is deleted from the device before downloading the new one. The download needs a connection; afterwards everything works offline.';

  @override
  String get modCatalogoActualizado => 'Catalog updated.';

  @override
  String get modCatalogoReciente => 'You already have the latest catalog.';

  @override
  String get modCatalogoNoDisponible =>
      'Catalog updates are not available in this version yet.';

  @override
  String get modCatalogoError =>
      'Could not fetch the catalog. Check your connection.';

  @override
  String get modNoDescargado => 'Not downloaded';

  @override
  String get modDescargando => 'Downloading';

  @override
  String get modEnDisco => 'On disk';

  @override
  String get modCargando => 'Loading';

  @override
  String get modListo => 'Ready';

  @override
  String get error => 'Error';

  @override
  String get modDescargar => 'Download';

  @override
  String get modCargarMemoria => 'Load into memory';

  @override
  String get modDescargarMemoria => 'Unload from memory';

  @override
  String get modReintentar => 'Retry download';

  @override
  String get mmEsperaRespuesta => 'Wait for the current answer to finish.';

  @override
  String mmNoCargo(Object displayName, Object e) {
    return 'Could not load $displayName: $e';
  }

  @override
  String get mmEligeModelo =>
      'Choose a model from the catalog or drop a .gguf file.';

  @override
  String get mmSinUrl => 'Model not configured: the download URL is missing.';

  @override
  String get mmChecksum =>
      'The download is corrupted (checksum mismatch). Retry the download.';

  @override
  String get mmErrorRed =>
      'Network error during the download. Check your connection and retry.';

  @override
  String get mmNoGuardo => 'Could not save the model file on the device.';

  @override
  String get mmFalloContexto => 'Failed to initialize the model context.';

  @override
  String get mmCorrupto =>
      'Failed to load the model. The file may be corrupted or incomplete. Delete it and download it again.';

  @override
  String mmNoCargoSeleccionado(Object e) {
    return 'Could not load the selected model: $e';
  }

  @override
  String get mmErrorDesconocido => 'Unknown error';

  @override
  String get asPdfNoDisponible =>
      'PDF import is not available on this platform.';

  @override
  String asErrorDocumento(Object e) {
    return 'Error loading the document: $e';
  }

  @override
  String get asIndexando => 'Indexing chunks…';

  @override
  String asIndexandoN(Object valor0, Object total) {
    return 'Indexing chunks $valor0/$total…';
  }

  @override
  String get asCodigoNoImportado => 'Could not import the code.';

  @override
  String get asIndexandoCodigo => 'Indexing code…';

  @override
  String asErrorCodigo(Object e) {
    return 'Error importing code: $e';
  }

  @override
  String get asSinSelector => 'This platform does not allow selecting files.';

  @override
  String asNoCargoModelo(Object e) {
    return 'Could not load the model: $e';
  }

  @override
  String asNoCargoFichero(Object fileName, Object e) {
    return 'Could not load \"$fileName\": $e';
  }

  @override
  String asErrorGenerar(Object error) {
    return '⚠️ Error generating the answer: $error';
  }

  @override
  String asNoGenero(Object e) {
    return '⚠️ Could not generate the answer: $e';
  }

  @override
  String get asSinConversacion => 'There is no active conversation.';

  @override
  String get asConvNoEncontrada => 'Conversation not found.';

  @override
  String get asSinMensajes => 'There are no messages to export yet.';

  @override
  String get asExportarNoDisponible =>
      'Exporting to a file is not available on this platform.';

  @override
  String asErrorEliminar(Object e) {
    return 'Failed to delete the document: $e';
  }

  @override
  String get asSinModelo => 'No model loaded';

  @override
  String get asModeloLocal => 'Local model';

  @override
  String get ragDescargando => 'Downloading model';

  @override
  String get ragIndexando => 'Indexing documents';

  @override
  String get ragNoInstalada => 'Search by meaning is not installed.';

  @override
  String get ragSemantica => 'Search by meaning';

  @override
  String get ragPalabras => 'Keyword search';

  @override
  String asCargando(Object nombre, Object pct) {
    return 'Loading $nombre…$pct';
  }

  @override
  String get modelo => 'model';

  @override
  String get sinModeloTitulo => '**No model loaded.**';

  @override
  String get sinModeloTexto =>
      'Drop a `.gguf` file on the chat or select it with the load button to start chatting. Everything is processed on your device: the model is not uploaded to any server.';

  @override
  String sinModeloDocs(Object n) {
    return 'Your documents are already indexed: $n relevant chunk(s) were found for this question and will be used as context as soon as a model is available.';
  }

  @override
  String pdfLeyendo(Object hechas, Object total) {
    return 'Reading page $hechas of $total…';
  }

  @override
  String pdfOcr(Object valor0, Object length) {
    return 'Recognizing scanned text (page $valor0 of $length)…';
  }

  @override
  String get pdfSinTexto =>
      'Could not extract any text from the PDF. It may be a low-quality scan or empty.';

  @override
  String get pdfError =>
      'Error processing the PDF. The file may be damaged, password-protected or in an unsupported format.';

  @override
  String get impGuardando => 'Saving document…';

  @override
  String get impExtrayendo => 'Extracting text from the document…';

  @override
  String impLeyendoFicheros(Object length) {
    return 'Reading $length files…';
  }

  @override
  String impCodigoNombre(Object length) {
    return 'Code ($length files)';
  }

  @override
  String get impBuscandoCodigo => 'Looking for code in the folder…';

  @override
  String impLeyendoCodigo(Object length) {
    return 'Reading code… $length files';
  }

  @override
  String get impVariosWeb => 'In the browser, choose several files.';

  @override
  String get expTitulo => 'Vierordt — Conversation';

  @override
  String expFecha(Object valor0) {
    return 'Export date: $valor0';
  }

  @override
  String get expUsuario => 'User';

  @override
  String get expAsistente => 'Assistant';

  @override
  String get expPie =>
      'Generated by Vierordt with a local model. Review the content: a language model can make mistakes.';

  @override
  String impResumenCodigo(Object valor0, Object length) {
    return '$valor0 files, $length chunks';
  }

  @override
  String impSinCodigo(Object saltados) {
    return 'No recognizable code was found$saltados.';
  }

  @override
  String impBinariosSaltados(Object n) {
    return ' ($n binary files skipped)';
  }

  @override
  String get hwTitulo => 'Hardware and parameters';

  @override
  String get hwSub => 'Context, cache, GPU and model sampling';

  @override
  String get hwPerfil => 'Profile';

  @override
  String get hwGeneral => 'General (all models)';

  @override
  String hwDelModelo(Object modelo) {
    return 'Only $modelo';
  }

  @override
  String get hwBasico => 'Basic';

  @override
  String get hwAvanzado => 'Advanced';

  @override
  String get hwAuto => 'Automatic';

  @override
  String get hwContexto => 'Context (tokens)';

  @override
  String get hwContextoAyuda =>
      'How much text it keeps in view at once: history and documents. More context uses more memory and takes longer to start answering.';

  @override
  String get hwCacheKv => 'Context cache (KV)';

  @override
  String get hwCacheKvAyuda =>
      'q8_0 takes about half the memory of f16 with minimal quality loss; q4_0 takes even less but loses more.';

  @override
  String get hwTemperatura => 'Temperature';

  @override
  String get hwTemperaturaAyuda =>
      'Low: precise, repeatable answers. High: more varied.';

  @override
  String get hwMaxTokens => 'Maximum answer length (tokens)';

  @override
  String hwMemoria(Object kv) {
    return 'Estimated KV cache: $kv MB';
  }

  @override
  String get hwMemoriaAviso =>
      'May not fit in this device’s memory: if the app closes or slows down, lower the context or use q8_0.';

  @override
  String get hwFlash => 'Flash attention';

  @override
  String get hwSi => 'Yes';

  @override
  String get hwNo => 'No';

  @override
  String get hwHilos => 'CPU threads (generation)';

  @override
  String get hwHilosPrefill => 'CPU threads (prompt reading)';

  @override
  String get hwLote => 'Logical batch';

  @override
  String get hwLoteFisico => 'Physical batch';

  @override
  String get hwCapasGpu => 'GPU layers (-1 = all)';

  @override
  String get hwDispositivoGpu => 'GPU device (index)';

  @override
  String get hwMlock => 'Lock the model in RAM (mlock)';

  @override
  String get hwMmap => 'Map the model from disk (mmap)';

  @override
  String get hwTopP => 'Top-p';

  @override
  String get hwTopK => 'Top-k';

  @override
  String get hwMinP => 'Min-p';

  @override
  String get hwRepeticion => 'Repetition penalty';

  @override
  String get hwPresencia => 'Presence penalty';

  @override
  String get hwFrecuencia => 'Frequency penalty';

  @override
  String get hwSemilla => 'Seed';

  @override
  String get hwVacioAuto => 'Empty = automatic';

  @override
  String get hwGuardar => 'Save';

  @override
  String get hwRestaurar => 'Restore recommended';

  @override
  String get hwGuardado => 'Settings saved';

  @override
  String get hwRecargar => 'Reload the model';

  @override
  String get hwRecargaPendiente =>
      'Some changes (context, cache, GPU…) apply when the model is reloaded.';

  @override
  String get hwRecargado => 'Model reloaded';

  @override
  String get hwNoRecargable =>
      'Can’t reload now (no model loaded or an answer is in progress).';

  @override
  String hwContextoActual(Object n) {
    return 'Context in use: $n tokens';
  }

  @override
  String get hwNoWeb =>
      'The browser has no GPU, mlock or mmap: those settings don’t apply.';

  @override
  String get hwValorInvalido => 'Invalid value';

  @override
  String get hwMuestreoAyuda =>
      'Temperature and the rest of sampling apply to the next answer, without reloading.';
}
