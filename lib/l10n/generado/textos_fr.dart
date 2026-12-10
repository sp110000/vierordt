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

  @override
  String get modGestion => 'Gestion des modèles';

  @override
  String get modSemanticaTitulo => 'Recherche par le sens dans les documents';

  @override
  String get modSemanticaActiva =>
      'Activée. Trouve dans vos PDF les passages liés à la question même s\'ils utilisent d\'autres mots.';

  @override
  String get modSemanticaDesactivada =>
      'Désactivée par vous. Vierordt ne cherche dans vos documents que les passages qui partagent des mots avec la question. Le modèle reste téléchargé : réactivez-la quand vous voulez.';

  @override
  String modSemanticaInactiva(Object displayName, Object sizeMb) {
    return 'Sans elle, Vierordt ne trouve dans vos PDF que les passages qui partagent des mots avec la question. Téléchargez le modèle $displayName ($sizeMb Mo, une seule fois ; ensuite il fonctionne hors ligne).';
  }

  @override
  String modActivar(Object sizeMb) {
    return 'Activer ($sizeMb Mo)';
  }

  @override
  String get modDescargandoModelo => 'Téléchargement du modèle…';

  @override
  String get modSemanticaActivada => 'Recherche par le sens activée.';

  @override
  String modErrorActivar(Object error) {
    return 'Impossible d\'activer : $error';
  }

  @override
  String modTamano(Object estimatedSizeMb) {
    return 'Taille estimée : $estimatedSizeMb Mo';
  }

  @override
  String get modRequerido =>
      'Ce modèle est nécessaire au fonctionnement principal.';

  @override
  String errorDetalle(Object error) {
    return 'Erreur : $error';
  }

  @override
  String get modCatalogo => 'Catalogue de modèles';

  @override
  String get modBuscarNuevos => 'Chercher des nouveautés';

  @override
  String get modRamDesconocida =>
      'Impossible de mesurer la mémoire de cet appareil ; 4 Go sont supposés.';

  @override
  String modRam(Object valor0) {
    return 'Mémoire de l\'appareil : $valor0 Go. Le meilleur modèle qui tient largement est recommandé.';
  }

  @override
  String modFormato(Object name) {
    return 'format $name';
  }

  @override
  String get modLento => 'peut être lent ou ne pas tenir en mémoire';

  @override
  String get modInstalado => 'Installé';

  @override
  String get modInstalarRecomendado => 'Installer (recommandé)';

  @override
  String get modInstalar => 'Installer';

  @override
  String modInstalarTitulo(Object displayName) {
    return 'Installer $displayName';
  }

  @override
  String get modSustituira =>
      'Il remplacera le modèle actuel, qui sera supprimé de l\'appareil avant le téléchargement du nouveau. Le téléchargement nécessite une connexion ; ensuite tout fonctionne sans internet.';

  @override
  String get modCatalogoActualizado => 'Catalogue mis à jour.';

  @override
  String get modCatalogoReciente =>
      'Vous avez déjà le catalogue le plus récent.';

  @override
  String get modCatalogoNoDisponible =>
      'La mise à jour du catalogue n\'est pas encore disponible dans cette version.';

  @override
  String get modCatalogoError =>
      'Impossible de consulter le catalogue. Vérifiez la connexion.';

  @override
  String get modNoDescargado => 'Non téléchargé';

  @override
  String get modDescargando => 'Téléchargement';

  @override
  String get modEnDisco => 'Sur le disque';

  @override
  String get modCargando => 'Chargement';

  @override
  String get modListo => 'Prêt';

  @override
  String get error => 'Erreur';

  @override
  String get modDescargar => 'Télécharger';

  @override
  String get modCargarMemoria => 'Charger en mémoire';

  @override
  String get modDescargarMemoria => 'Décharger de la mémoire';

  @override
  String get modReintentar => 'Réessayer le téléchargement';

  @override
  String get mmEsperaRespuesta => 'Attendez la fin de la réponse en cours.';

  @override
  String mmNoCargo(Object displayName, Object e) {
    return 'Impossible de charger $displayName : $e';
  }

  @override
  String get mmEligeModelo =>
      'Choisissez un modèle du catalogue ou glissez un fichier .gguf.';

  @override
  String get mmSinUrl =>
      'Modèle non configuré : l\'URL de téléchargement manque.';

  @override
  String get mmChecksum =>
      'Le téléchargement est corrompu (la somme de contrôle ne correspond pas). Réessayez.';

  @override
  String get mmErrorRed =>
      'Erreur réseau pendant le téléchargement. Vérifiez votre connexion et réessayez.';

  @override
  String get mmNoGuardo =>
      'Impossible d\'enregistrer le fichier du modèle sur l\'appareil.';

  @override
  String get mmFalloContexto =>
      'Échec de l\'initialisation du contexte du modèle.';

  @override
  String get mmCorrupto =>
      'Échec du chargement du modèle. Le fichier est peut-être corrompu ou incomplet. Supprimez-le et téléchargez-le à nouveau.';

  @override
  String mmNoCargoSeleccionado(Object e) {
    return 'Impossible de charger le modèle sélectionné : $e';
  }

  @override
  String get mmErrorDesconocido => 'Erreur inconnue';

  @override
  String get asPdfNoDisponible =>
      'L\'import de documents PDF n\'est pas disponible sur cette plateforme.';

  @override
  String asErrorDocumento(Object e) {
    return 'Erreur lors du chargement du document : $e';
  }

  @override
  String get asIndexando => 'Indexation des passages…';

  @override
  String asIndexandoN(Object valor0, Object total) {
    return 'Indexation des passages $valor0/$total…';
  }

  @override
  String get asCodigoNoImportado => 'Impossible d\'importer le code.';

  @override
  String get asIndexandoCodigo => 'Indexation du code…';

  @override
  String asErrorCodigo(Object e) {
    return 'Erreur lors de l\'import du code : $e';
  }

  @override
  String get asSinSelector =>
      'Cette plateforme ne permet pas de sélectionner des fichiers.';

  @override
  String asNoCargoModelo(Object e) {
    return 'Impossible de charger le modèle : $e';
  }

  @override
  String asNoCargoFichero(Object fileName, Object e) {
    return 'Impossible de charger « $fileName » : $e';
  }

  @override
  String asErrorGenerar(Object error) {
    return '⚠️ Erreur lors de la génération de la réponse : $error';
  }

  @override
  String asNoGenero(Object e) {
    return '⚠️ Impossible de générer la réponse : $e';
  }

  @override
  String get asSinConversacion => 'Aucune conversation active.';

  @override
  String get asConvNoEncontrada => 'Conversation introuvable.';

  @override
  String get asSinMensajes => 'Il n\'y a pas encore de messages à exporter.';

  @override
  String get asExportarNoDisponible =>
      'L\'export vers un fichier n\'est pas disponible sur cette plateforme.';

  @override
  String asErrorEliminar(Object e) {
    return 'Échec de la suppression du document : $e';
  }

  @override
  String get asSinModelo => 'Aucun modèle chargé';

  @override
  String get asModeloLocal => 'Modèle local';

  @override
  String get ragDescargando => 'Téléchargement du modèle';

  @override
  String get ragIndexando => 'Indexation des documents';

  @override
  String get ragNoInstalada => 'Recherche par le sens non installée.';

  @override
  String get ragSemantica => 'Recherche par le sens';

  @override
  String get ragPalabras => 'Recherche par mots-clés';

  @override
  String asCargando(Object nombre, Object pct) {
    return 'Chargement de $nombre…$pct';
  }

  @override
  String get modelo => 'modèle';

  @override
  String get sinModeloTitulo => '**Aucun modèle chargé.**';

  @override
  String get sinModeloTexto =>
      'Glissez un fichier `.gguf` sur le chat ou sélectionnez-le avec le bouton de chargement pour commencer à discuter. Tout est traité sur votre appareil : le modèle n\'est envoyé à aucun serveur.';

  @override
  String sinModeloDocs(Object n) {
    return 'Vos documents sont déjà indexés : $n passage(s) pertinent(s) ont été trouvés pour cette question et serviront de contexte dès qu\'un modèle sera disponible.';
  }

  @override
  String pdfLeyendo(Object hechas, Object total) {
    return 'Lecture de la page $hechas sur $total…';
  }

  @override
  String pdfOcr(Object valor0, Object length) {
    return 'Reconnaissance du texte numérisé (page $valor0 sur $length)…';
  }

  @override
  String get pdfSinTexto =>
      'Impossible d\'extraire du texte du PDF. Il s\'agit peut-être d\'un document numérisé de faible qualité ou vide.';

  @override
  String get pdfError =>
      'Erreur lors du traitement du PDF. Le fichier est peut-être endommagé, protégé par mot de passe ou dans un format non pris en charge.';

  @override
  String get impGuardando => 'Enregistrement du document…';

  @override
  String get impExtrayendo => 'Extraction du texte du document…';

  @override
  String impLeyendoFicheros(Object length) {
    return 'Lecture de $length fichiers…';
  }

  @override
  String impCodigoNombre(Object length) {
    return 'Code ($length fichiers)';
  }

  @override
  String get impBuscandoCodigo => 'Recherche de code dans le dossier…';

  @override
  String impLeyendoCodigo(Object length) {
    return 'Lecture du code… $length fichiers';
  }

  @override
  String get impVariosWeb =>
      'Dans le navigateur, choisissez plusieurs fichiers.';

  @override
  String get expTitulo => 'Vierordt — Conversation';

  @override
  String expFecha(Object valor0) {
    return 'Date d\'export : $valor0';
  }

  @override
  String get expUsuario => 'Utilisateur';

  @override
  String get expAsistente => 'Assistant';

  @override
  String get expPie =>
      'Généré par Vierordt avec un modèle local. Vérifiez le contenu : un modèle de langage peut se tromper.';

  @override
  String impResumenCodigo(Object valor0, Object length) {
    return '$valor0 fichiers, $length fragments';
  }

  @override
  String impSinCodigo(Object saltados) {
    return 'Aucun code reconnaissable trouvé$saltados.';
  }

  @override
  String impBinariosSaltados(Object n) {
    return ' ($n fichiers binaires ignorés)';
  }

  @override
  String get hwTitulo => 'Matériel et paramètres';

  @override
  String get hwSub => 'Contexte, cache, GPU et échantillonnage du modèle';

  @override
  String get hwPerfil => 'Profil';

  @override
  String get hwGeneral => 'Général (tous les modèles)';

  @override
  String hwDelModelo(Object modelo) {
    return 'Uniquement $modelo';
  }

  @override
  String get hwBasico => 'Essentiel';

  @override
  String get hwAvanzado => 'Avancé';

  @override
  String get hwAuto => 'Automatique';

  @override
  String get hwContexto => 'Contexte (jetons)';

  @override
  String get hwContextoAyuda =>
      'Quantité de texte prise en compte à la fois : historique et documents. Plus de contexte utilise plus de mémoire et retarde le début de la réponse.';

  @override
  String get hwCacheKv => 'Cache de contexte (KV)';

  @override
  String get hwCacheKvAyuda =>
      'q8_0 occupe presque moitié moins que f16 avec une perte de qualité minime ; q4_0, encore moins mais avec plus de perte.';

  @override
  String get hwTemperatura => 'Température';

  @override
  String get hwTemperaturaAyuda =>
      'Basse : réponses précises et reproductibles. Haute : plus variées.';

  @override
  String get hwMaxTokens => 'Longueur maximale de la réponse (jetons)';

  @override
  String hwMemoria(Object kv) {
    return 'Cache KV estimé : $kv Mo';
  }

  @override
  String get hwMemoriaAviso =>
      'Risque de ne pas tenir en mémoire sur cet appareil : si l’app se ferme ou ralentit, réduisez le contexte ou utilisez q8_0.';

  @override
  String get hwFlash => 'Flash attention';

  @override
  String get hwSi => 'Oui';

  @override
  String get hwNo => 'Non';

  @override
  String get hwHilos => 'Threads CPU (génération)';

  @override
  String get hwHilosPrefill => 'Threads CPU (lecture du prompt)';

  @override
  String get hwLote => 'Lot logique';

  @override
  String get hwLoteFisico => 'Lot physique';

  @override
  String get hwCapasGpu => 'Couches sur GPU (-1 = toutes)';

  @override
  String get hwDispositivoGpu => 'Périphérique GPU (indice)';

  @override
  String get hwMlock => 'Verrouiller le modèle en RAM (mlock)';

  @override
  String get hwMmap => 'Mapper le modèle depuis le disque (mmap)';

  @override
  String get hwTopP => 'Top-p';

  @override
  String get hwTopK => 'Top-k';

  @override
  String get hwMinP => 'Min-p';

  @override
  String get hwRepeticion => 'Pénalité de répétition';

  @override
  String get hwPresencia => 'Pénalité de présence';

  @override
  String get hwFrecuencia => 'Pénalité de fréquence';

  @override
  String get hwSemilla => 'Graine';

  @override
  String get hwVacioAuto => 'Vide = automatique';

  @override
  String get hwGuardar => 'Enregistrer';

  @override
  String get hwRestaurar => 'Rétablir les valeurs recommandées';

  @override
  String get hwGuardado => 'Réglages enregistrés';

  @override
  String get hwRecargar => 'Recharger le modèle';

  @override
  String get hwRecargaPendiente =>
      'Certains changements (contexte, cache, GPU…) s’appliquent au rechargement du modèle.';

  @override
  String get hwRecargado => 'Modèle rechargé';

  @override
  String get hwNoRecargable =>
      'Rechargement impossible pour l’instant (aucun modèle ou réponse en cours).';

  @override
  String hwContextoActual(Object n) {
    return 'Contexte utilisé : $n jetons';
  }

  @override
  String get hwNoWeb =>
      'Dans le navigateur, il n’y a ni GPU, ni mlock, ni mmap : ces réglages ne s’appliquent pas.';

  @override
  String get hwValorInvalido => 'Valeur non valide';

  @override
  String get hwMuestreoAyuda =>
      'La température et le reste de l’échantillonnage s’appliquent dès la prochaine réponse, sans rechargement.';
}
