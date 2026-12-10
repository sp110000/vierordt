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
