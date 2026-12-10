import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'textos_en.dart';
import 'textos_es.dart';
import 'textos_fr.dart';
import 'textos_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Textos
/// returned by `Textos.of(context)`.
///
/// Applications need to include `Textos.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generado/textos.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Textos.localizationsDelegates,
///   supportedLocales: Textos.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Textos.supportedLocales
/// property.
abstract class Textos {
  Textos(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Textos of(BuildContext context) {
    return Localizations.of<Textos>(context, Textos)!;
  }

  static const LocalizationsDelegate<Textos> delegate = _TextosDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('pt')
  ];

  /// No description provided for @idiomaSeccion.
  ///
  /// In es, this message translates to:
  /// **'IDIOMA'**
  String get idiomaSeccion;

  /// No description provided for @idiomaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Idioma de la aplicación'**
  String get idiomaTitulo;

  /// No description provided for @idiomaSistema.
  ///
  /// In es, this message translates to:
  /// **'Como el sistema'**
  String get idiomaSistema;

  /// Aclara que el idioma de la interfaz no limita el de las respuestas.
  ///
  /// In es, this message translates to:
  /// **'Vierordt responde en el idioma en que le escribas, sea cual sea el de la interfaz.'**
  String get idiomaAviso;

  /// No description provided for @chatExportarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Exportar conversación'**
  String get chatExportarTitulo;

  /// No description provided for @chatExportarPdf.
  ///
  /// In es, this message translates to:
  /// **'Exportar a PDF'**
  String get chatExportarPdf;

  /// No description provided for @chatExportarTexto.
  ///
  /// In es, this message translates to:
  /// **'Exportar a texto'**
  String get chatExportarTexto;

  /// No description provided for @chatExportada.
  ///
  /// In es, this message translates to:
  /// **'Conversación exportada:\n{path}'**
  String chatExportada(Object path);

  /// No description provided for @chatErrorExportar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo exportar: {e}'**
  String chatErrorExportar(Object e);

  /// No description provided for @chatModeloCargado.
  ///
  /// In es, this message translates to:
  /// **'Modelo cargado. Ya puedes chatear.'**
  String get chatModeloCargado;

  /// No description provided for @chatCargarModelo.
  ///
  /// In es, this message translates to:
  /// **'Cargar modelo .gguf'**
  String get chatCargarModelo;

  /// No description provided for @chatExportarTooltip.
  ///
  /// In es, this message translates to:
  /// **'Exportar conversación'**
  String get chatExportarTooltip;

  /// No description provided for @chatArrastraGguf.
  ///
  /// In es, this message translates to:
  /// **'Arrastra aquí un archivo .gguf'**
  String get chatArrastraGguf;

  /// No description provided for @chatSeleccionaGguf.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un archivo .gguf'**
  String get chatSeleccionaGguf;

  /// No description provided for @chatGgufWeb.
  ///
  /// In es, this message translates to:
  /// **'o pulsa para seleccionarlo · se guarda en tu navegador, no se sube a ningún servidor'**
  String get chatGgufWeb;

  /// No description provided for @chatGgufLocal.
  ///
  /// In es, this message translates to:
  /// **'se queda en tu dispositivo, no se sube a ningún servidor'**
  String get chatGgufLocal;

  /// No description provided for @chatCargandoMemoria.
  ///
  /// In es, this message translates to:
  /// **'Cargando en memoria…'**
  String get chatCargandoMemoria;

  /// No description provided for @chatCopiado.
  ///
  /// In es, this message translates to:
  /// **'{valor0} % copiado'**
  String chatCopiado(Object valor0);

  /// No description provided for @chatSugerencia1.
  ///
  /// In es, this message translates to:
  /// **'Explícame un concepto complicado de forma sencilla'**
  String get chatSugerencia1;

  /// No description provided for @chatSugerencia2.
  ///
  /// In es, this message translates to:
  /// **'Resume las ideas principales de mis documentos'**
  String get chatSugerencia2;

  /// No description provided for @chatSugerencia3.
  ///
  /// In es, this message translates to:
  /// **'Ayúdame a redactar y revisar un texto'**
  String get chatSugerencia3;

  /// No description provided for @chatSugerencia4.
  ///
  /// In es, this message translates to:
  /// **'Escribe y explica un fragmento de código'**
  String get chatSugerencia4;

  /// No description provided for @chatLema.
  ///
  /// In es, this message translates to:
  /// **'IA local · nada sale de tu dispositivo'**
  String get chatLema;

  /// No description provided for @chatBienvenida.
  ///
  /// In es, this message translates to:
  /// **'Escribe lo que quieras: el modelo responde en tu dispositivo, sin conexión.\n\nAñade documentos PDF en la pestaña Fuentes cuando quieras que los use como contexto.'**
  String get chatBienvenida;

  /// No description provided for @chatSugerencias.
  ///
  /// In es, this message translates to:
  /// **'Sugerencias rápidas'**
  String get chatSugerencias;

  /// No description provided for @chatEscribe.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu mensaje…'**
  String get chatEscribe;

  /// No description provided for @chatPreparando.
  ///
  /// In es, this message translates to:
  /// **'Preparando {nombre}…'**
  String chatPreparando(Object nombre);

  /// No description provided for @elModelo.
  ///
  /// In es, this message translates to:
  /// **'el modelo'**
  String get elModelo;

  /// No description provided for @chatTituloDefecto.
  ///
  /// In es, this message translates to:
  /// **'Conversación'**
  String get chatTituloDefecto;

  /// No description provided for @detener.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get detener;

  /// No description provided for @sinResultados.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get sinResultados;

  /// No description provided for @convBuscar.
  ///
  /// In es, this message translates to:
  /// **'Buscar conversaciones…'**
  String get convBuscar;

  /// No description provided for @convVacio.
  ///
  /// In es, this message translates to:
  /// **'Sin conversaciones aún'**
  String get convVacio;

  /// No description provided for @convVacioSub.
  ///
  /// In es, this message translates to:
  /// **'Empieza una conversación con tu modelo local'**
  String get convVacioSub;

  /// No description provided for @convNueva.
  ///
  /// In es, this message translates to:
  /// **'Nueva conversación'**
  String get convNueva;

  /// No description provided for @convQuitarFavorito.
  ///
  /// In es, this message translates to:
  /// **'Quitar de favoritos'**
  String get convQuitarFavorito;

  /// No description provided for @convMarcarFavorito.
  ///
  /// In es, this message translates to:
  /// **'Marcar como favorito'**
  String get convMarcarFavorito;

  /// No description provided for @renombrar.
  ///
  /// In es, this message translates to:
  /// **'Renombrar'**
  String get renombrar;

  /// No description provided for @eliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get eliminar;

  /// No description provided for @convRenombrarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Renombrar conversación'**
  String get convRenombrarTitulo;

  /// No description provided for @convNuevoNombre.
  ///
  /// In es, this message translates to:
  /// **'Nuevo nombre'**
  String get convNuevoNombre;

  /// No description provided for @cancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancelar;

  /// No description provided for @guardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get guardar;

  /// No description provided for @convMensajes.
  ///
  /// In es, this message translates to:
  /// **'{messageCount} mensajes'**
  String convMensajes(Object messageCount);

  /// No description provided for @ayer.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get ayer;

  /// No description provided for @fuentes.
  ///
  /// In es, this message translates to:
  /// **'Fuentes'**
  String get fuentes;

  /// No description provided for @procesando.
  ///
  /// In es, this message translates to:
  /// **'Procesando…'**
  String get procesando;

  /// No description provided for @anadir.
  ///
  /// In es, this message translates to:
  /// **'Añadir'**
  String get anadir;

  /// No description provided for @fuentesPdf.
  ///
  /// In es, this message translates to:
  /// **'Documento PDF'**
  String get fuentesPdf;

  /// No description provided for @fuentesPdfSub.
  ///
  /// In es, this message translates to:
  /// **'Guías, libros, apuntes… (con OCR en web)'**
  String get fuentesPdfSub;

  /// No description provided for @fuentesCodigo.
  ///
  /// In es, this message translates to:
  /// **'Ficheros de código'**
  String get fuentesCodigo;

  /// No description provided for @fuentesCodigoSub.
  ///
  /// In es, this message translates to:
  /// **'Elige uno o varios para preguntar sobre ellos'**
  String get fuentesCodigoSub;

  /// No description provided for @fuentesCarpeta.
  ///
  /// In es, this message translates to:
  /// **'Carpeta de un proyecto'**
  String get fuentesCarpeta;

  /// No description provided for @fuentesCarpetaSub.
  ///
  /// In es, this message translates to:
  /// **'Todo su código (sin dependencias ni compilados)'**
  String get fuentesCarpetaSub;

  /// No description provided for @fuentesVacio.
  ///
  /// In es, this message translates to:
  /// **'Aún no has añadido documentos.\nImporta un PDF o tu código para que el modelo lo use como contexto.'**
  String get fuentesVacio;

  /// No description provided for @fuentesBuscar.
  ///
  /// In es, this message translates to:
  /// **'Buscar documentos…'**
  String get fuentesBuscar;

  /// No description provided for @fuentesDetalle.
  ///
  /// In es, this message translates to:
  /// **'{chunkCount} fragmentos • {sizeKb} KB'**
  String fuentesDetalle(Object chunkCount, Object sizeKb);

  /// No description provided for @fuentesSubiendo.
  ///
  /// In es, this message translates to:
  /// **'Subiendo documento'**
  String get fuentesSubiendo;

  /// No description provided for @fuentesNoCierres.
  ///
  /// In es, this message translates to:
  /// **'No cierres la app mientras se procesa.'**
  String get fuentesNoCierres;

  /// No description provided for @fuentesEliminarTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar documento?'**
  String get fuentesEliminarTitulo;

  /// No description provided for @fuentesEliminarTexto.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán todos los fragmentos de \"{name}\" del motor de búsqueda. Esta acción no se puede deshacer.'**
  String fuentesEliminarTexto(Object name);

  /// No description provided for @fuentesEliminado.
  ///
  /// In es, this message translates to:
  /// **'\"{name}\" eliminado correctamente'**
  String fuentesEliminado(Object name);

  /// No description provided for @memoria.
  ///
  /// In es, this message translates to:
  /// **'Memoria'**
  String get memoria;

  /// No description provided for @memoriaExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Vierordt tiene en cuenta estos datos en todas las conversaciones. Escribe en el chat «Recuerda que …» o añádelos aquí. Se guardan solo en este dispositivo.'**
  String get memoriaExplicacion;

  /// No description provided for @memoriaEjemplo.
  ///
  /// In es, this message translates to:
  /// **'Ej.: Programo en Flutter y uso Windows'**
  String get memoriaEjemplo;

  /// No description provided for @memoriaVacia.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay nada guardado.'**
  String get memoriaVacia;

  /// No description provided for @olvidar.
  ///
  /// In es, this message translates to:
  /// **'Olvidar'**
  String get olvidar;

  /// No description provided for @burbujaDetenerLectura.
  ///
  /// In es, this message translates to:
  /// **'Detener la lectura'**
  String get burbujaDetenerLectura;

  /// No description provided for @burbujaLeer.
  ///
  /// In es, this message translates to:
  /// **'Leer en voz alta (voz del dispositivo)'**
  String get burbujaLeer;

  /// No description provided for @burbujaCopiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar respuesta'**
  String get burbujaCopiar;

  /// No description provided for @burbujaCopiada.
  ///
  /// In es, this message translates to:
  /// **'Respuesta copiada'**
  String get burbujaCopiada;

  /// No description provided for @navChat.
  ///
  /// In es, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @ajustes.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get ajustes;

  /// No description provided for @sinConexion.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión · nada sale de este equipo'**
  String get sinConexion;

  /// No description provided for @citaFragmento.
  ///
  /// In es, this message translates to:
  /// **'Fragmento {shortId}…'**
  String citaFragmento(Object shortId);

  /// No description provided for @codigoVerAplicar.
  ///
  /// In es, this message translates to:
  /// **'Ver y aplicar'**
  String get codigoVerAplicar;

  /// No description provided for @copiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get copiar;

  /// No description provided for @codigoCopiado.
  ///
  /// In es, this message translates to:
  /// **'Código copiado'**
  String get codigoCopiado;

  /// No description provided for @aplicarImportaAntes.
  ///
  /// In es, this message translates to:
  /// **'Importa antes la carpeta del proyecto (Documentos → Añadir → Carpeta de un proyecto).'**
  String get aplicarImportaAntes;

  /// No description provided for @aplicarQueProyecto.
  ///
  /// In es, this message translates to:
  /// **'¿En qué proyecto va {ruta}?'**
  String aplicarQueProyecto(Object ruta);

  /// No description provided for @aplicarCreado.
  ///
  /// In es, this message translates to:
  /// **'{ruta} creado'**
  String aplicarCreado(Object ruta);

  /// No description provided for @aplicarActualizado.
  ///
  /// In es, this message translates to:
  /// **'{ruta} actualizado (copia en .vierordt.bak)'**
  String aplicarActualizado(Object ruta);

  /// No description provided for @aplicarErrorEscribir.
  ///
  /// In es, this message translates to:
  /// **'No se pudo escribir: {e}'**
  String aplicarErrorEscribir(Object e);

  /// No description provided for @aplicarCrear.
  ///
  /// In es, this message translates to:
  /// **'Crear fichero'**
  String get aplicarCrear;

  /// No description provided for @aplicarCambios.
  ///
  /// In es, this message translates to:
  /// **'Aplicar cambios'**
  String get aplicarCambios;

  /// No description provided for @ajMotorActivo.
  ///
  /// In es, this message translates to:
  /// **'MOTOR IA ACTIVO'**
  String get ajMotorActivo;

  /// No description provided for @ajGpu.
  ///
  /// In es, this message translates to:
  /// **'ACELERACIÓN POR GPU'**
  String get ajGpu;

  /// No description provided for @ajServidor.
  ///
  /// In es, this message translates to:
  /// **'SERVIDOR LOCAL (PROGRAMACIÓN)'**
  String get ajServidor;

  /// No description provided for @ajMemoriaLegal.
  ///
  /// In es, this message translates to:
  /// **'MEMORIA, LEGAL Y SOPORTE'**
  String get ajMemoriaLegal;

  /// No description provided for @ajMotorLocal.
  ///
  /// In es, this message translates to:
  /// **'Motor IA Local (GGUF) — Offline 100%'**
  String get ajMotorLocal;

  /// No description provided for @ajModoBasico.
  ///
  /// In es, this message translates to:
  /// **'Modo Offline Básico (sin motor IA)'**
  String get ajModoBasico;

  /// No description provided for @ajMotorActivoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Motor activo'**
  String get ajMotorActivoTitulo;

  /// No description provided for @ajGestionarExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Elige el modelo de IA del catálogo según la memoria de tu equipo, activa la búsqueda por significado en tus documentos o libera espacio.'**
  String get ajGestionarExplicacion;

  /// No description provided for @ajGestionarModelos.
  ///
  /// In es, this message translates to:
  /// **'Gestionar Modelos de IA'**
  String get ajGestionarModelos;

  /// No description provided for @ajCopiado.
  ///
  /// In es, this message translates to:
  /// **'{que} copiado'**
  String ajCopiado(Object que);

  /// No description provided for @ajApiTitulo.
  ///
  /// In es, this message translates to:
  /// **'API compatible con OpenAI'**
  String get ajApiTitulo;

  /// No description provided for @ajApiExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Usa el modelo cargado desde VS Code (Continue, Cline…) u otras herramientas de ESTE equipo. Solo escucha en 127.0.0.1 y pide el token.'**
  String get ajApiExplicacion;

  /// No description provided for @ajUrlBase.
  ///
  /// In es, this message translates to:
  /// **'URL base'**
  String get ajUrlBase;

  /// No description provided for @ajToken.
  ///
  /// In es, this message translates to:
  /// **'Token'**
  String get ajToken;

  /// No description provided for @ajModelo.
  ///
  /// In es, this message translates to:
  /// **'Modelo'**
  String get ajModelo;

  /// No description provided for @ajCambiarToken.
  ///
  /// In es, this message translates to:
  /// **'Cambiar token'**
  String get ajCambiarToken;

  /// No description provided for @ajMemoriaSub.
  ///
  /// In es, this message translates to:
  /// **'Lo que Vierordt recuerda en todas las conversaciones'**
  String get ajMemoriaSub;

  /// No description provided for @ajAvisoLegal.
  ///
  /// In es, this message translates to:
  /// **'Aviso legal y licencia'**
  String get ajAvisoLegal;

  /// No description provided for @ajLicenciasTerceros.
  ///
  /// In es, this message translates to:
  /// **'Licencias de terceros'**
  String get ajLicenciasTerceros;

  /// No description provided for @ajDiagnostico.
  ///
  /// In es, this message translates to:
  /// **'Diagnóstico del navegador'**
  String get ajDiagnostico;

  /// No description provided for @ajDiagnosticoSub.
  ///
  /// In es, this message translates to:
  /// **'Espacio, modelos guardados y últimos errores'**
  String get ajDiagnosticoSub;

  /// No description provided for @ajGpuCerrada.
  ///
  /// In es, this message translates to:
  /// **'La app se cerró la última vez que usó la GPU, así que se ha desactivado. Vierordt usa el procesador.'**
  String get ajGpuCerrada;

  /// No description provided for @ajGpuEnUso.
  ///
  /// In es, this message translates to:
  /// **'En uso: {devices}.'**
  String ajGpuEnUso(Object devices);

  /// No description provided for @ajGpuNinguna.
  ///
  /// In es, this message translates to:
  /// **'No se detectó ninguna GPU compatible (Vulkan). Vierordt usa el procesador.'**
  String get ajGpuNinguna;

  /// No description provided for @ajGpuReinicio.
  ///
  /// In es, this message translates to:
  /// **'Se aplicará al reiniciar la app.'**
  String get ajGpuReinicio;

  /// No description provided for @ajGpuProcesador.
  ///
  /// In es, this message translates to:
  /// **'Vierordt usa el procesador.'**
  String get ajGpuProcesador;

  /// No description provided for @ajGpuUsar.
  ///
  /// In es, this message translates to:
  /// **'Usar GPU (experimental)'**
  String get ajGpuUsar;

  /// No description provided for @citaFuentes.
  ///
  /// In es, this message translates to:
  /// **'Fuentes: {lista}'**
  String citaFuentes(Object lista);

  /// No description provided for @citaDocumentos.
  ///
  /// In es, this message translates to:
  /// **'Documentos: {lista}'**
  String citaDocumentos(Object lista);

  /// No description provided for @aplicarResumen.
  ///
  /// In es, this message translates to:
  /// **'{proyecto} · {raiz}\n{tipo}: +{mas} −{menos}. Revisa antes de aplicar: el modelo puede equivocarse.'**
  String aplicarResumen(
      Object proyecto, Object raiz, Object tipo, Object mas, Object menos);

  /// No description provided for @aplicarFicheroNuevo.
  ///
  /// In es, this message translates to:
  /// **'Fichero NUEVO'**
  String get aplicarFicheroNuevo;

  /// No description provided for @aplicarCambiosTipo.
  ///
  /// In es, this message translates to:
  /// **'Cambios'**
  String get aplicarCambiosTipo;

  /// No description provided for @ajGpuExplicacion.
  ///
  /// In es, this message translates to:
  /// **'Con una tarjeta gráfica compatible con Vulkan las respuestas pueden ser varias veces más rápidas. Aún no se ha probado en muchos equipos: si la app se cierra, se desactiva sola.'**
  String get ajGpuExplicacion;

  /// No description provided for @ajGpuReabrir.
  ///
  /// In es, this message translates to:
  /// **' Cierra y vuelve a abrir Vierordt para aplicar el cambio.'**
  String get ajGpuReabrir;

  /// No description provided for @modGestion.
  ///
  /// In es, this message translates to:
  /// **'Gestión de Modelos'**
  String get modGestion;

  /// No description provided for @modSemanticaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por significado en documentos'**
  String get modSemanticaTitulo;

  /// No description provided for @modSemanticaActiva.
  ///
  /// In es, this message translates to:
  /// **'Activa. Encuentra en tus PDF los fragmentos relacionados con la pregunta aunque usen otras palabras.'**
  String get modSemanticaActiva;

  /// No description provided for @modSemanticaDesactivada.
  ///
  /// In es, this message translates to:
  /// **'Desactivada por ti. Vierordt solo busca en tus documentos los fragmentos que comparten palabras con la pregunta. El modelo sigue descargado: actívala de nuevo cuando quieras.'**
  String get modSemanticaDesactivada;

  /// No description provided for @modSemanticaInactiva.
  ///
  /// In es, this message translates to:
  /// **'Sin ella, Vierordt solo encuentra en tus PDF los fragmentos que comparten palabras con la pregunta. Descarga el modelo {displayName} ({sizeMb} MB, una sola vez; después funciona sin conexión).'**
  String modSemanticaInactiva(Object displayName, Object sizeMb);

  /// No description provided for @modActivar.
  ///
  /// In es, this message translates to:
  /// **'Activar ({sizeMb} MB)'**
  String modActivar(Object sizeMb);

  /// No description provided for @modDescargandoModelo.
  ///
  /// In es, this message translates to:
  /// **'Descargando modelo…'**
  String get modDescargandoModelo;

  /// No description provided for @modSemanticaActivada.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por significado activada.'**
  String get modSemanticaActivada;

  /// No description provided for @modErrorActivar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo activar: {error}'**
  String modErrorActivar(Object error);

  /// No description provided for @modTamano.
  ///
  /// In es, this message translates to:
  /// **'Tamaño estimado: {estimatedSizeMb} MB'**
  String modTamano(Object estimatedSizeMb);

  /// No description provided for @modRequerido.
  ///
  /// In es, this message translates to:
  /// **'Este modelo es requerido para el funcionamiento principal.'**
  String get modRequerido;

  /// No description provided for @errorDetalle.
  ///
  /// In es, this message translates to:
  /// **'Error: {error}'**
  String errorDetalle(Object error);

  /// No description provided for @modCatalogo.
  ///
  /// In es, this message translates to:
  /// **'Catálogo de modelos'**
  String get modCatalogo;

  /// No description provided for @modBuscarNuevos.
  ///
  /// In es, this message translates to:
  /// **'Buscar nuevos'**
  String get modBuscarNuevos;

  /// No description provided for @modRamDesconocida.
  ///
  /// In es, this message translates to:
  /// **'No se pudo medir la memoria de este dispositivo; se asume 4 GB.'**
  String get modRamDesconocida;

  /// No description provided for @modRam.
  ///
  /// In es, this message translates to:
  /// **'Memoria del dispositivo: {valor0} GB. Se recomienda el mejor modelo que cabe con holgura.'**
  String modRam(Object valor0);

  /// No description provided for @modFormato.
  ///
  /// In es, this message translates to:
  /// **'formato {name}'**
  String modFormato(Object name);

  /// No description provided for @modLento.
  ///
  /// In es, this message translates to:
  /// **'puede ir lento o no caber en memoria'**
  String get modLento;

  /// No description provided for @modInstalado.
  ///
  /// In es, this message translates to:
  /// **'Instalado'**
  String get modInstalado;

  /// No description provided for @modInstalarRecomendado.
  ///
  /// In es, this message translates to:
  /// **'Instalar (recomendado)'**
  String get modInstalarRecomendado;

  /// No description provided for @modInstalar.
  ///
  /// In es, this message translates to:
  /// **'Instalar'**
  String get modInstalar;

  /// No description provided for @modInstalarTitulo.
  ///
  /// In es, this message translates to:
  /// **'Instalar {displayName}'**
  String modInstalarTitulo(Object displayName);

  /// No description provided for @modSustituira.
  ///
  /// In es, this message translates to:
  /// **'Sustituirá al modelo actual, que se borrará del dispositivo antes de descargar el nuevo. La descarga necesita conexión; después todo funciona sin internet.'**
  String get modSustituira;

  /// No description provided for @modCatalogoActualizado.
  ///
  /// In es, this message translates to:
  /// **'Catálogo actualizado.'**
  String get modCatalogoActualizado;

  /// No description provided for @modCatalogoReciente.
  ///
  /// In es, this message translates to:
  /// **'Ya tienes el catálogo más reciente.'**
  String get modCatalogoReciente;

  /// No description provided for @modCatalogoNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'La actualización del catálogo aún no está disponible en esta versión.'**
  String get modCatalogoNoDisponible;

  /// No description provided for @modCatalogoError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo consultar el catálogo. Comprueba la conexión.'**
  String get modCatalogoError;

  /// No description provided for @modNoDescargado.
  ///
  /// In es, this message translates to:
  /// **'No Descargado'**
  String get modNoDescargado;

  /// No description provided for @modDescargando.
  ///
  /// In es, this message translates to:
  /// **'Descargando'**
  String get modDescargando;

  /// No description provided for @modEnDisco.
  ///
  /// In es, this message translates to:
  /// **'En Disco'**
  String get modEnDisco;

  /// No description provided for @modCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando'**
  String get modCargando;

  /// No description provided for @modListo.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get modListo;

  /// No description provided for @error.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @modDescargar.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get modDescargar;

  /// No description provided for @modCargarMemoria.
  ///
  /// In es, this message translates to:
  /// **'Cargar en Memoria'**
  String get modCargarMemoria;

  /// No description provided for @modDescargarMemoria.
  ///
  /// In es, this message translates to:
  /// **'Descargar de Memoria'**
  String get modDescargarMemoria;

  /// No description provided for @modReintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar Descarga'**
  String get modReintentar;

  /// No description provided for @mmEsperaRespuesta.
  ///
  /// In es, this message translates to:
  /// **'Espera a que termine la respuesta en curso.'**
  String get mmEsperaRespuesta;

  /// No description provided for @mmNoCargo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar {displayName}: {e}'**
  String mmNoCargo(Object displayName, Object e);

  /// No description provided for @mmEligeModelo.
  ///
  /// In es, this message translates to:
  /// **'Elige un modelo del catálogo o arrastra un archivo .gguf.'**
  String get mmEligeModelo;

  /// No description provided for @mmSinUrl.
  ///
  /// In es, this message translates to:
  /// **'Modelo no configurado: falta la URL de descarga.'**
  String get mmSinUrl;

  /// No description provided for @mmChecksum.
  ///
  /// In es, this message translates to:
  /// **'La descarga se corrompió (checksum no coincide). Reintenta la descarga.'**
  String get mmChecksum;

  /// No description provided for @mmErrorRed.
  ///
  /// In es, this message translates to:
  /// **'Error de red durante la descarga. Verifica tu conexión y reintenta.'**
  String get mmErrorRed;

  /// No description provided for @mmNoGuardo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el archivo del modelo en el dispositivo.'**
  String get mmNoGuardo;

  /// No description provided for @mmFalloContexto.
  ///
  /// In es, this message translates to:
  /// **'Fallo al inicializar el contexto del modelo.'**
  String get mmFalloContexto;

  /// No description provided for @mmCorrupto.
  ///
  /// In es, this message translates to:
  /// **'Fallo al cargar el modelo. El archivo puede estar corrupto o incompleto. Por favor, elimínelo y descárguelo de nuevo.'**
  String get mmCorrupto;

  /// No description provided for @mmNoCargoSeleccionado.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el modelo seleccionado: {e}'**
  String mmNoCargoSeleccionado(Object e);

  /// No description provided for @mmErrorDesconocido.
  ///
  /// In es, this message translates to:
  /// **'Error desconocido'**
  String get mmErrorDesconocido;

  /// No description provided for @asPdfNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'La importación de documentos PDF no está disponible en esta plataforma.'**
  String get asPdfNoDisponible;

  /// No description provided for @asErrorDocumento.
  ///
  /// In es, this message translates to:
  /// **'Error en carga de documento: {e}'**
  String asErrorDocumento(Object e);

  /// No description provided for @asIndexando.
  ///
  /// In es, this message translates to:
  /// **'Indexando fragmentos…'**
  String get asIndexando;

  /// No description provided for @asIndexandoN.
  ///
  /// In es, this message translates to:
  /// **'Indexando fragmentos {valor0}/{total}…'**
  String asIndexandoN(Object valor0, Object total);

  /// No description provided for @asCodigoNoImportado.
  ///
  /// In es, this message translates to:
  /// **'No se pudo importar el código.'**
  String get asCodigoNoImportado;

  /// No description provided for @asIndexandoCodigo.
  ///
  /// In es, this message translates to:
  /// **'Indexando código…'**
  String get asIndexandoCodigo;

  /// No description provided for @asErrorCodigo.
  ///
  /// In es, this message translates to:
  /// **'Error al importar código: {e}'**
  String asErrorCodigo(Object e);

  /// No description provided for @asSinSelector.
  ///
  /// In es, this message translates to:
  /// **'Esta plataforma no permite seleccionar ficheros.'**
  String get asSinSelector;

  /// No description provided for @asNoCargoModelo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar el modelo: {e}'**
  String asNoCargoModelo(Object e);

  /// No description provided for @asNoCargoFichero.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar \"{fileName}\": {e}'**
  String asNoCargoFichero(Object fileName, Object e);

  /// No description provided for @asErrorGenerar.
  ///
  /// In es, this message translates to:
  /// **'⚠️ Error al generar respuesta: {error}'**
  String asErrorGenerar(Object error);

  /// No description provided for @asNoGenero.
  ///
  /// In es, this message translates to:
  /// **'⚠️ No se pudo generar la respuesta: {e}'**
  String asNoGenero(Object e);

  /// No description provided for @asSinConversacion.
  ///
  /// In es, this message translates to:
  /// **'No hay una conversación activa.'**
  String get asSinConversacion;

  /// No description provided for @asConvNoEncontrada.
  ///
  /// In es, this message translates to:
  /// **'Conversación no encontrada.'**
  String get asConvNoEncontrada;

  /// No description provided for @asSinMensajes.
  ///
  /// In es, this message translates to:
  /// **'No hay mensajes que exportar todavía.'**
  String get asSinMensajes;

  /// No description provided for @asExportarNoDisponible.
  ///
  /// In es, this message translates to:
  /// **'La exportación a fichero no está disponible en esta plataforma.'**
  String get asExportarNoDisponible;

  /// No description provided for @asErrorEliminar.
  ///
  /// In es, this message translates to:
  /// **'Fallo al eliminar documento: {e}'**
  String asErrorEliminar(Object e);

  /// No description provided for @asSinModelo.
  ///
  /// In es, this message translates to:
  /// **'Sin modelo cargado'**
  String get asSinModelo;

  /// No description provided for @asModeloLocal.
  ///
  /// In es, this message translates to:
  /// **'Modelo local'**
  String get asModeloLocal;

  /// No description provided for @ragDescargando.
  ///
  /// In es, this message translates to:
  /// **'Descargando modelo'**
  String get ragDescargando;

  /// No description provided for @ragIndexando.
  ///
  /// In es, this message translates to:
  /// **'Indexando documentos'**
  String get ragIndexando;

  /// No description provided for @ragNoInstalada.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por significado no instalada.'**
  String get ragNoInstalada;

  /// No description provided for @ragSemantica.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por significado'**
  String get ragSemantica;

  /// No description provided for @ragPalabras.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda por palabras clave'**
  String get ragPalabras;

  /// No description provided for @asCargando.
  ///
  /// In es, this message translates to:
  /// **'Cargando {nombre}…{pct}'**
  String asCargando(Object nombre, Object pct);

  /// No description provided for @modelo.
  ///
  /// In es, this message translates to:
  /// **'modelo'**
  String get modelo;

  /// No description provided for @sinModeloTitulo.
  ///
  /// In es, this message translates to:
  /// **'**No hay ningún modelo cargado.**'**
  String get sinModeloTitulo;

  /// No description provided for @sinModeloTexto.
  ///
  /// In es, this message translates to:
  /// **'Arrastra un archivo `.gguf` sobre el chat o selecciónalo con el botón de carga para empezar a conversar. Todo se procesa en tu dispositivo: el modelo no se sube a ningún servidor.'**
  String get sinModeloTexto;

  /// No description provided for @sinModeloDocs.
  ///
  /// In es, this message translates to:
  /// **'Tus documentos ya están indexados: se encontraron {n} fragmento(s) relevantes para esta pregunta y se usarán como contexto en cuanto haya un modelo disponible.'**
  String sinModeloDocs(Object n);

  /// No description provided for @pdfLeyendo.
  ///
  /// In es, this message translates to:
  /// **'Leyendo página {hechas} de {total}…'**
  String pdfLeyendo(Object hechas, Object total);

  /// No description provided for @pdfOcr.
  ///
  /// In es, this message translates to:
  /// **'Reconociendo texto escaneado (página {valor0} de {length})…'**
  String pdfOcr(Object valor0, Object length);

  /// No description provided for @pdfSinTexto.
  ///
  /// In es, this message translates to:
  /// **'No se pudo extraer contenido textual del PDF. Puede que sea un documento escaneado de baja calidad o esté vacío.'**
  String get pdfSinTexto;

  /// No description provided for @pdfError.
  ///
  /// In es, this message translates to:
  /// **'Error al procesar el PDF. El archivo podría estar dañado, protegido con contraseña o en un formato no compatible.'**
  String get pdfError;

  /// No description provided for @impGuardando.
  ///
  /// In es, this message translates to:
  /// **'Guardando documento…'**
  String get impGuardando;

  /// No description provided for @impExtrayendo.
  ///
  /// In es, this message translates to:
  /// **'Extrayendo texto del documento…'**
  String get impExtrayendo;

  /// No description provided for @impLeyendoFicheros.
  ///
  /// In es, this message translates to:
  /// **'Leyendo {length} ficheros…'**
  String impLeyendoFicheros(Object length);

  /// No description provided for @impCodigoNombre.
  ///
  /// In es, this message translates to:
  /// **'Código ({length} ficheros)'**
  String impCodigoNombre(Object length);

  /// No description provided for @impBuscandoCodigo.
  ///
  /// In es, this message translates to:
  /// **'Buscando código en la carpeta…'**
  String get impBuscandoCodigo;

  /// No description provided for @impLeyendoCodigo.
  ///
  /// In es, this message translates to:
  /// **'Leyendo código… {length} ficheros'**
  String impLeyendoCodigo(Object length);

  /// No description provided for @impVariosWeb.
  ///
  /// In es, this message translates to:
  /// **'En el navegador, elige varios ficheros.'**
  String get impVariosWeb;

  /// No description provided for @expTitulo.
  ///
  /// In es, this message translates to:
  /// **'Vierordt — Conversación'**
  String get expTitulo;

  /// No description provided for @expFecha.
  ///
  /// In es, this message translates to:
  /// **'Fecha de exportación: {valor0}'**
  String expFecha(Object valor0);

  /// No description provided for @expUsuario.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get expUsuario;

  /// No description provided for @expAsistente.
  ///
  /// In es, this message translates to:
  /// **'Asistente'**
  String get expAsistente;

  /// No description provided for @expPie.
  ///
  /// In es, this message translates to:
  /// **'Generado por Vierordt con un modelo local. Revisa el contenido: un modelo de lenguaje puede equivocarse.'**
  String get expPie;

  /// No description provided for @impResumenCodigo.
  ///
  /// In es, this message translates to:
  /// **'{valor0} ficheros, {length} fragmentos'**
  String impResumenCodigo(Object valor0, Object length);

  /// No description provided for @impSinCodigo.
  ///
  /// In es, this message translates to:
  /// **'No se encontró código reconocible{saltados}.'**
  String impSinCodigo(Object saltados);

  /// No description provided for @impBinariosSaltados.
  ///
  /// In es, this message translates to:
  /// **' ({n} ficheros binarios saltados)'**
  String impBinariosSaltados(Object n);

  /// No description provided for @hwTitulo.
  ///
  /// In es, this message translates to:
  /// **'Hardware y parámetros'**
  String get hwTitulo;

  /// No description provided for @hwSub.
  ///
  /// In es, this message translates to:
  /// **'Contexto, caché, GPU y muestreo del modelo'**
  String get hwSub;

  /// No description provided for @hwPerfil.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get hwPerfil;

  /// No description provided for @hwGeneral.
  ///
  /// In es, this message translates to:
  /// **'General (todos los modelos)'**
  String get hwGeneral;

  /// No description provided for @hwDelModelo.
  ///
  /// In es, this message translates to:
  /// **'Solo {modelo}'**
  String hwDelModelo(Object modelo);

  /// No description provided for @hwBasico.
  ///
  /// In es, this message translates to:
  /// **'Básico'**
  String get hwBasico;

  /// No description provided for @hwAvanzado.
  ///
  /// In es, this message translates to:
  /// **'Avanzado'**
  String get hwAvanzado;

  /// No description provided for @hwAuto.
  ///
  /// In es, this message translates to:
  /// **'Automático'**
  String get hwAuto;

  /// No description provided for @hwContexto.
  ///
  /// In es, this message translates to:
  /// **'Contexto (tokens)'**
  String get hwContexto;

  /// No description provided for @hwContextoAyuda.
  ///
  /// In es, this message translates to:
  /// **'Cuánto texto tiene presente a la vez: historial y documentos. Más contexto usa más memoria y tarda más en empezar a responder.'**
  String get hwContextoAyuda;

  /// No description provided for @hwCacheKv.
  ///
  /// In es, this message translates to:
  /// **'Caché de contexto (KV)'**
  String get hwCacheKv;

  /// No description provided for @hwCacheKvAyuda.
  ///
  /// In es, this message translates to:
  /// **'q8_0 ocupa casi la mitad que f16 con una pérdida de calidad mínima; q4_0, menos aún pero con más pérdida.'**
  String get hwCacheKvAyuda;

  /// No description provided for @hwTemperatura.
  ///
  /// In es, this message translates to:
  /// **'Temperatura'**
  String get hwTemperatura;

  /// No description provided for @hwTemperaturaAyuda.
  ///
  /// In es, this message translates to:
  /// **'Baja: respuestas precisas y repetibles. Alta: más variadas.'**
  String get hwTemperaturaAyuda;

  /// No description provided for @hwMaxTokens.
  ///
  /// In es, this message translates to:
  /// **'Longitud máxima de la respuesta (tokens)'**
  String get hwMaxTokens;

  /// No description provided for @hwMemoria.
  ///
  /// In es, this message translates to:
  /// **'Caché KV estimada: {kv} MB'**
  String hwMemoria(Object kv);

  /// No description provided for @hwMemoriaAviso.
  ///
  /// In es, this message translates to:
  /// **'Puede no caber en la memoria de este equipo: si la app se cierra o va lenta, baja el contexto o usa q8_0.'**
  String get hwMemoriaAviso;

  /// No description provided for @hwFlash.
  ///
  /// In es, this message translates to:
  /// **'Flash attention'**
  String get hwFlash;

  /// No description provided for @hwSi.
  ///
  /// In es, this message translates to:
  /// **'Sí'**
  String get hwSi;

  /// No description provided for @hwNo.
  ///
  /// In es, this message translates to:
  /// **'No'**
  String get hwNo;

  /// No description provided for @hwHilos.
  ///
  /// In es, this message translates to:
  /// **'Hilos de CPU (generación)'**
  String get hwHilos;

  /// No description provided for @hwHilosPrefill.
  ///
  /// In es, this message translates to:
  /// **'Hilos de CPU (lectura del prompt)'**
  String get hwHilosPrefill;

  /// No description provided for @hwLote.
  ///
  /// In es, this message translates to:
  /// **'Lote lógico'**
  String get hwLote;

  /// No description provided for @hwLoteFisico.
  ///
  /// In es, this message translates to:
  /// **'Lote físico'**
  String get hwLoteFisico;

  /// No description provided for @hwCapasGpu.
  ///
  /// In es, this message translates to:
  /// **'Capas en GPU (-1 = todas)'**
  String get hwCapasGpu;

  /// No description provided for @hwDispositivoGpu.
  ///
  /// In es, this message translates to:
  /// **'Dispositivo GPU (índice)'**
  String get hwDispositivoGpu;

  /// No description provided for @hwMlock.
  ///
  /// In es, this message translates to:
  /// **'Fijar el modelo en RAM (mlock)'**
  String get hwMlock;

  /// No description provided for @hwMmap.
  ///
  /// In es, this message translates to:
  /// **'Mapear el modelo desde disco (mmap)'**
  String get hwMmap;

  /// No description provided for @hwTopP.
  ///
  /// In es, this message translates to:
  /// **'Top-p'**
  String get hwTopP;

  /// No description provided for @hwTopK.
  ///
  /// In es, this message translates to:
  /// **'Top-k'**
  String get hwTopK;

  /// No description provided for @hwMinP.
  ///
  /// In es, this message translates to:
  /// **'Min-p'**
  String get hwMinP;

  /// No description provided for @hwRepeticion.
  ///
  /// In es, this message translates to:
  /// **'Penalización por repetición'**
  String get hwRepeticion;

  /// No description provided for @hwPresencia.
  ///
  /// In es, this message translates to:
  /// **'Penalización por presencia'**
  String get hwPresencia;

  /// No description provided for @hwFrecuencia.
  ///
  /// In es, this message translates to:
  /// **'Penalización por frecuencia'**
  String get hwFrecuencia;

  /// No description provided for @hwSemilla.
  ///
  /// In es, this message translates to:
  /// **'Semilla'**
  String get hwSemilla;

  /// No description provided for @hwVacioAuto.
  ///
  /// In es, this message translates to:
  /// **'Vacío = automático'**
  String get hwVacioAuto;

  /// No description provided for @hwGuardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get hwGuardar;

  /// No description provided for @hwRestaurar.
  ///
  /// In es, this message translates to:
  /// **'Restaurar recomendados'**
  String get hwRestaurar;

  /// No description provided for @hwGuardado.
  ///
  /// In es, this message translates to:
  /// **'Ajustes guardados'**
  String get hwGuardado;

  /// No description provided for @hwRecargar.
  ///
  /// In es, this message translates to:
  /// **'Recargar el modelo'**
  String get hwRecargar;

  /// No description provided for @hwRecargaPendiente.
  ///
  /// In es, this message translates to:
  /// **'Hay cambios (contexto, caché, GPU…) que se aplican al recargar el modelo.'**
  String get hwRecargaPendiente;

  /// No description provided for @hwRecargado.
  ///
  /// In es, this message translates to:
  /// **'Modelo recargado'**
  String get hwRecargado;

  /// No description provided for @hwNoRecargable.
  ///
  /// In es, this message translates to:
  /// **'No se puede recargar ahora (sin modelo o respondiendo).'**
  String get hwNoRecargable;

  /// No description provided for @hwContextoActual.
  ///
  /// In es, this message translates to:
  /// **'Contexto en uso: {n} tokens'**
  String hwContextoActual(Object n);

  /// No description provided for @hwNoWeb.
  ///
  /// In es, this message translates to:
  /// **'En el navegador no hay GPU, mlock ni mmap: esos ajustes no aplican.'**
  String get hwNoWeb;

  /// No description provided for @hwValorInvalido.
  ///
  /// In es, this message translates to:
  /// **'Valor no válido'**
  String get hwValorInvalido;

  /// No description provided for @hwMuestreoAyuda.
  ///
  /// In es, this message translates to:
  /// **'La temperatura y el resto del muestreo se aplican en la siguiente respuesta, sin recargar.'**
  String get hwMuestreoAyuda;
}

class _TextosDelegate extends LocalizationsDelegate<Textos> {
  const _TextosDelegate();

  @override
  Future<Textos> load(Locale locale) {
    return SynchronousFuture<Textos>(lookupTextos(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_TextosDelegate old) => false;
}

Textos lookupTextos(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return TextosEn();
    case 'es':
      return TextosEs();
    case 'fr':
      return TextosFr();
    case 'pt':
      return TextosPt();
  }

  throw FlutterError(
      'Textos.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
