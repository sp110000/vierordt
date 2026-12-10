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
}
