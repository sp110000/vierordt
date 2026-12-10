// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class TextosFr extends Textos {
  TextosFr([String locale = 'fr']) : super(locale);

  @override
  String get idiomaSeccion => 'LANGUE';

  @override
  String get idiomaTitulo => 'Langue de l\'application';

  @override
  String get idiomaSistema => 'Comme le système';

  @override
  String get idiomaAviso =>
      'Vierordt répond dans la langue dans laquelle vous écrivez, quelle que soit celle de l\'interface.';

  @override
  String get chatExportarTitulo => 'Exporter la conversation';

  @override
  String get chatExportarPdf => 'Exporter en PDF';

  @override
  String get chatExportarTexto => 'Exporter en texte';

  @override
  String chatExportada(Object path) {
    return 'Conversation exportée :\n$path';
  }

  @override
  String chatErrorExportar(Object e) {
    return 'Impossible d\'exporter : $e';
  }

  @override
  String get chatModeloCargado => 'Modèle chargé. Vous pouvez discuter.';

  @override
  String get chatCargarModelo => 'Charger un modèle .gguf';

  @override
  String get chatExportarTooltip => 'Exporter la conversation';

  @override
  String get chatArrastraGguf => 'Glissez ici un fichier .gguf';

  @override
  String get chatSeleccionaGguf => 'Sélectionnez un fichier .gguf';

  @override
  String get chatGgufWeb =>
      'ou cliquez pour le sélectionner · il reste dans votre navigateur, il n\'est envoyé à aucun serveur';

  @override
  String get chatGgufLocal =>
      'il reste sur votre appareil, il n\'est envoyé à aucun serveur';

  @override
  String get chatCargandoMemoria => 'Chargement en mémoire…';

  @override
  String chatCopiado(Object valor0) {
    return '$valor0 % copié';
  }

  @override
  String get chatSugerencia1 => 'Explique-moi un concept compliqué simplement';

  @override
  String get chatSugerencia2 => 'Résume les idées principales de mes documents';

  @override
  String get chatSugerencia3 => 'Aide-moi à rédiger et relire un texte';

  @override
  String get chatSugerencia4 => 'Écris et explique un extrait de code';

  @override
  String get chatLema => 'IA locale · rien ne quitte votre appareil';

  @override
  String get chatBienvenida =>
      'Écrivez ce que vous voulez : le modèle répond sur votre appareil, sans connexion.\n\nAjoutez des documents PDF dans l\'onglet Sources quand vous voulez qu\'il s\'en serve comme contexte.';

  @override
  String get chatSugerencias => 'Suggestions rapides';

  @override
  String get chatEscribe => 'Écrivez votre message…';

  @override
  String chatPreparando(Object nombre) {
    return 'Préparation de $nombre…';
  }

  @override
  String get elModelo => 'le modèle';

  @override
  String get chatTituloDefecto => 'Conversation';

  @override
  String get detener => 'Arrêter';

  @override
  String get sinResultados => 'Aucun résultat';

  @override
  String get convBuscar => 'Rechercher des conversations…';

  @override
  String get convVacio => 'Aucune conversation pour l\'instant';

  @override
  String get convVacioSub =>
      'Commencez une conversation avec votre modèle local';

  @override
  String get convNueva => 'Nouvelle conversation';

  @override
  String get convQuitarFavorito => 'Retirer des favoris';

  @override
  String get convMarcarFavorito => 'Marquer comme favori';

  @override
  String get renombrar => 'Renommer';

  @override
  String get eliminar => 'Supprimer';

  @override
  String get convRenombrarTitulo => 'Renommer la conversation';

  @override
  String get convNuevoNombre => 'Nouveau nom';

  @override
  String get cancelar => 'Annuler';

  @override
  String get guardar => 'Enregistrer';

  @override
  String convMensajes(Object messageCount) {
    return '$messageCount messages';
  }

  @override
  String get ayer => 'Hier';

  @override
  String get fuentes => 'Sources';

  @override
  String get procesando => 'Traitement…';

  @override
  String get anadir => 'Ajouter';

  @override
  String get fuentesPdf => 'Document PDF';

  @override
  String get fuentesPdfSub => 'Guides, livres, notes… (avec OCR sur le web)';

  @override
  String get fuentesCodigo => 'Fichiers de code';

  @override
  String get fuentesCodigoSub =>
      'Choisissez-en un ou plusieurs pour poser des questions';

  @override
  String get fuentesCarpeta => 'Dossier d\'un projet';

  @override
  String get fuentesCarpetaSub =>
      'Tout son code (sans dépendances ni fichiers compilés)';

  @override
  String get fuentesVacio =>
      'Vous n\'avez encore ajouté aucun document.\nImportez un PDF ou votre code pour que le modèle s\'en serve comme contexte.';

  @override
  String get fuentesBuscar => 'Rechercher des documents…';

  @override
  String fuentesDetalle(Object chunkCount, Object sizeKb) {
    return '$chunkCount fragments • $sizeKb Ko';
  }

  @override
  String get fuentesSubiendo => 'Envoi du document';

  @override
  String get fuentesNoCierres =>
      'Ne fermez pas l\'application pendant le traitement.';

  @override
  String get fuentesEliminarTitulo => 'Supprimer le document ?';

  @override
  String fuentesEliminarTexto(Object name) {
    return 'Tous les fragments de « $name » seront supprimés du moteur de recherche. Cette action est irréversible.';
  }

  @override
  String fuentesEliminado(Object name) {
    return '« $name » supprimé';
  }

  @override
  String get memoria => 'Mémoire';

  @override
  String get memoriaExplicacion =>
      'Vierordt tient compte de ces informations dans toutes les conversations. Écrivez dans le chat « Souviens-toi que … » ou ajoutez-les ici. Elles restent uniquement sur cet appareil.';

  @override
  String get memoriaEjemplo =>
      'Ex. : Je programme en Flutter et j\'utilise Windows';

  @override
  String get memoriaVacia => 'Rien n\'est encore enregistré.';

  @override
  String get olvidar => 'Oublier';

  @override
  String get burbujaDetenerLectura => 'Arrêter la lecture';

  @override
  String get burbujaLeer => 'Lire à voix haute (voix de l\'appareil)';

  @override
  String get burbujaCopiar => 'Copier la réponse';

  @override
  String get burbujaCopiada => 'Réponse copiée';

  @override
  String get navChat => 'Chat';

  @override
  String get ajustes => 'Réglages';

  @override
  String get sinConexion => 'Hors ligne · rien ne quitte cet appareil';

  @override
  String citaFragmento(Object shortId) {
    return 'Fragment $shortId…';
  }

  @override
  String get codigoVerAplicar => 'Voir et appliquer';

  @override
  String get copiar => 'Copier';

  @override
  String get codigoCopiado => 'Code copié';

  @override
  String get aplicarImportaAntes =>
      'Importez d\'abord le dossier du projet (Documents → Ajouter → Dossier d\'un projet).';

  @override
  String aplicarQueProyecto(Object ruta) {
    return 'Dans quel projet va $ruta ?';
  }

  @override
  String aplicarCreado(Object ruta) {
    return '$ruta créé';
  }

  @override
  String aplicarActualizado(Object ruta) {
    return '$ruta mis à jour (copie dans .vierordt.bak)';
  }

  @override
  String aplicarErrorEscribir(Object e) {
    return 'Impossible d\'écrire : $e';
  }

  @override
  String get aplicarCrear => 'Créer le fichier';

  @override
  String get aplicarCambios => 'Appliquer les modifications';

  @override
  String get ajMotorActivo => 'MOTEUR IA ACTIF';

  @override
  String get ajGpu => 'ACCÉLÉRATION GPU';

  @override
  String get ajServidor => 'SERVEUR LOCAL (PROGRAMMATION)';

  @override
  String get ajMemoriaLegal => 'MÉMOIRE, MENTIONS LÉGALES ET ASSISTANCE';

  @override
  String get ajMotorLocal => 'Moteur IA local (GGUF) — 100 % hors ligne';

  @override
  String get ajModoBasico => 'Mode hors ligne de base (sans moteur IA)';

  @override
  String get ajMotorActivoTitulo => 'Moteur actif';

  @override
  String get ajGestionarExplicacion =>
      'Choisissez le modèle d\'IA du catalogue selon la mémoire de votre appareil, activez la recherche par le sens dans vos documents ou libérez de l\'espace.';

  @override
  String get ajGestionarModelos => 'Gérer les modèles d\'IA';

  @override
  String ajCopiado(Object que) {
    return '$que copié';
  }

  @override
  String get ajApiTitulo => 'API compatible OpenAI';

  @override
  String get ajApiExplicacion =>
      'Utilisez le modèle chargé depuis VS Code (Continue, Cline…) ou d\'autres outils de CET appareil. N\'écoute que sur 127.0.0.1 et demande le jeton.';

  @override
  String get ajUrlBase => 'URL de base';

  @override
  String get ajToken => 'Jeton';

  @override
  String get ajModelo => 'Modèle';

  @override
  String get ajCambiarToken => 'Changer de jeton';

  @override
  String get ajMemoriaSub =>
      'Ce dont Vierordt se souvient dans toutes les conversations';

  @override
  String get ajAvisoLegal => 'Mentions légales et licence';

  @override
  String get ajLicenciasTerceros => 'Licences tierces';

  @override
  String get ajDiagnostico => 'Diagnostic du navigateur';

  @override
  String get ajDiagnosticoSub =>
      'Espace, modèles enregistrés et dernières erreurs';

  @override
  String get ajGpuCerrada =>
      'L\'application s\'est fermée la dernière fois qu\'elle a utilisé le GPU : il a été désactivé. Vierordt utilise le processeur.';

  @override
  String ajGpuEnUso(Object devices) {
    return 'En cours d\'utilisation : $devices.';
  }

  @override
  String get ajGpuNinguna =>
      'Aucun GPU compatible (Vulkan) détecté. Vierordt utilise le processeur.';

  @override
  String get ajGpuReinicio => 'Sera appliqué au redémarrage de l\'application.';

  @override
  String get ajGpuProcesador => 'Vierordt utilise le processeur.';

  @override
  String get ajGpuUsar => 'Utiliser le GPU (expérimental)';

  @override
  String citaFuentes(Object lista) {
    return 'Sources : $lista';
  }

  @override
  String citaDocumentos(Object lista) {
    return 'Documents : $lista';
  }

  @override
  String aplicarResumen(
      Object proyecto, Object raiz, Object tipo, Object mas, Object menos) {
    return '$proyecto · $raiz\n$tipo : +$mas −$menos. Vérifiez avant d\'appliquer : le modèle peut se tromper.';
  }

  @override
  String get aplicarFicheroNuevo => 'Fichier NOUVEAU';

  @override
  String get aplicarCambiosTipo => 'Modifications';

  @override
  String get ajGpuExplicacion =>
      'Avec une carte graphique compatible Vulkan, les réponses peuvent être plusieurs fois plus rapides. Pas encore testé sur beaucoup d\'appareils : si l\'application se ferme, l\'option se désactive toute seule.';

  @override
  String get ajGpuReabrir =>
      ' Fermez puis rouvrez Vierordt pour appliquer le changement.';
}
