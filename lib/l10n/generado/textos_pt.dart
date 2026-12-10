// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'textos.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class TextosPt extends Textos {
  TextosPt([String locale = 'pt']) : super(locale);

  @override
  String get idiomaSeccion => 'IDIOMA';

  @override
  String get idiomaTitulo => 'Idioma do aplicativo';

  @override
  String get idiomaSistema => 'Igual ao sistema';

  @override
  String get idiomaAviso =>
      'O Vierordt responde no idioma em que você escrever, seja qual for o da interface.';

  @override
  String get chatExportarTitulo => 'Exportar conversa';

  @override
  String get chatExportarPdf => 'Exportar para PDF';

  @override
  String get chatExportarTexto => 'Exportar para texto';

  @override
  String chatExportada(Object path) {
    return 'Conversa exportada:\n$path';
  }

  @override
  String chatErrorExportar(Object e) {
    return 'Não foi possível exportar: $e';
  }

  @override
  String get chatModeloCargado => 'Modelo carregado. Você já pode conversar.';

  @override
  String get chatCargarModelo => 'Carregar modelo .gguf';

  @override
  String get chatExportarTooltip => 'Exportar conversa';

  @override
  String get chatArrastraGguf => 'Arraste um arquivo .gguf para cá';

  @override
  String get chatSeleccionaGguf => 'Selecione um arquivo .gguf';

  @override
  String get chatGgufWeb =>
      'ou toque para selecioná-lo · fica salvo no seu navegador, não é enviado a nenhum servidor';

  @override
  String get chatGgufLocal =>
      'fica no seu dispositivo, não é enviado a nenhum servidor';

  @override
  String get chatCargandoMemoria => 'Carregando na memória…';

  @override
  String chatCopiado(Object valor0) {
    return '$valor0 % copiado';
  }

  @override
  String get chatSugerencia1 =>
      'Explique um conceito complicado de forma simples';

  @override
  String get chatSugerencia2 =>
      'Resuma as ideias principais dos meus documentos';

  @override
  String get chatSugerencia3 => 'Ajude-me a redigir e revisar um texto';

  @override
  String get chatSugerencia4 => 'Escreva e explique um trecho de código';

  @override
  String get chatLema => 'IA local · nada sai do seu dispositivo';

  @override
  String get chatBienvenida =>
      'Escreva o que quiser: o modelo responde no seu dispositivo, sem conexão.\n\nAdicione documentos PDF na aba Fontes quando quiser que ele os use como contexto.';

  @override
  String get chatSugerencias => 'Sugestões rápidas';

  @override
  String get chatEscribe => 'Escreva sua mensagem…';

  @override
  String chatPreparando(Object nombre) {
    return 'Preparando $nombre…';
  }

  @override
  String get elModelo => 'o modelo';

  @override
  String get chatTituloDefecto => 'Conversa';

  @override
  String get detener => 'Parar';

  @override
  String get sinResultados => 'Sem resultados';

  @override
  String get convBuscar => 'Buscar conversas…';

  @override
  String get convVacio => 'Ainda não há conversas';

  @override
  String get convVacioSub => 'Comece uma conversa com seu modelo local';

  @override
  String get convNueva => 'Nova conversa';

  @override
  String get convQuitarFavorito => 'Remover dos favoritos';

  @override
  String get convMarcarFavorito => 'Marcar como favorita';

  @override
  String get renombrar => 'Renomear';

  @override
  String get eliminar => 'Excluir';

  @override
  String get convRenombrarTitulo => 'Renomear conversa';

  @override
  String get convNuevoNombre => 'Novo nome';

  @override
  String get cancelar => 'Cancelar';

  @override
  String get guardar => 'Salvar';

  @override
  String convMensajes(Object messageCount) {
    return '$messageCount mensagens';
  }

  @override
  String get ayer => 'Ontem';

  @override
  String get fuentes => 'Fontes';

  @override
  String get procesando => 'Processando…';

  @override
  String get anadir => 'Adicionar';

  @override
  String get fuentesPdf => 'Documento PDF';

  @override
  String get fuentesPdfSub => 'Guias, livros, anotações… (com OCR na web)';

  @override
  String get fuentesCodigo => 'Arquivos de código';

  @override
  String get fuentesCodigoSub =>
      'Escolha um ou vários para perguntar sobre eles';

  @override
  String get fuentesCarpeta => 'Pasta de um projeto';

  @override
  String get fuentesCarpetaSub =>
      'Todo o seu código (sem dependências nem compilados)';

  @override
  String get fuentesVacio =>
      'Você ainda não adicionou documentos.\nImporte um PDF ou seu código para que o modelo o use como contexto.';

  @override
  String get fuentesBuscar => 'Buscar documentos…';

  @override
  String fuentesDetalle(Object chunkCount, Object sizeKb) {
    return '$chunkCount fragmentos • $sizeKb KB';
  }

  @override
  String get fuentesSubiendo => 'Enviando documento';

  @override
  String get fuentesNoCierres =>
      'Não feche o app enquanto o documento é processado.';

  @override
  String get fuentesEliminarTitulo => 'Excluir documento?';

  @override
  String fuentesEliminarTexto(Object name) {
    return 'Todos os fragmentos de \"$name\" serão apagados do mecanismo de busca. Esta ação não pode ser desfeita.';
  }

  @override
  String fuentesEliminado(Object name) {
    return '\"$name\" excluído';
  }

  @override
  String get memoria => 'Memória';

  @override
  String get memoriaExplicacion =>
      'O Vierordt leva em conta estes dados em todas as conversas. Escreva no chat «Lembre que …» ou adicione-os aqui. Ficam salvos apenas neste dispositivo.';

  @override
  String get memoriaEjemplo => 'Ex.: Programo em Flutter e uso Windows';

  @override
  String get memoriaVacia => 'Ainda não há nada salvo.';

  @override
  String get olvidar => 'Esquecer';

  @override
  String get burbujaDetenerLectura => 'Parar a leitura';

  @override
  String get burbujaLeer => 'Ler em voz alta (voz do dispositivo)';

  @override
  String get burbujaCopiar => 'Copiar resposta';

  @override
  String get burbujaCopiada => 'Resposta copiada';

  @override
  String get navChat => 'Chat';

  @override
  String get ajustes => 'Ajustes';

  @override
  String get sinConexion => 'Sem conexão · nada sai deste computador';

  @override
  String citaFragmento(Object shortId) {
    return 'Fragmento $shortId…';
  }

  @override
  String get codigoVerAplicar => 'Ver e aplicar';

  @override
  String get copiar => 'Copiar';

  @override
  String get codigoCopiado => 'Código copiado';

  @override
  String get aplicarImportaAntes =>
      'Importe antes a pasta do projeto (Documentos → Adicionar → Pasta de um projeto).';

  @override
  String aplicarQueProyecto(Object ruta) {
    return 'Em qual projeto vai $ruta?';
  }

  @override
  String aplicarCreado(Object ruta) {
    return '$ruta criado';
  }

  @override
  String aplicarActualizado(Object ruta) {
    return '$ruta atualizado (cópia em .vierordt.bak)';
  }

  @override
  String aplicarErrorEscribir(Object e) {
    return 'Não foi possível gravar: $e';
  }

  @override
  String get aplicarCrear => 'Criar arquivo';

  @override
  String get aplicarCambios => 'Aplicar alterações';

  @override
  String get ajMotorActivo => 'MOTOR DE IA ATIVO';

  @override
  String get ajGpu => 'ACELERAÇÃO POR GPU';

  @override
  String get ajServidor => 'SERVIDOR LOCAL (PROGRAMAÇÃO)';

  @override
  String get ajMemoriaLegal => 'MEMÓRIA, JURÍDICO E SUPORTE';

  @override
  String get ajMotorLocal => 'Motor de IA local (GGUF) — 100% offline';

  @override
  String get ajModoBasico => 'Modo offline básico (sem motor de IA)';

  @override
  String get ajMotorActivoTitulo => 'Motor ativo';

  @override
  String get ajGestionarExplicacion =>
      'Escolha o modelo de IA do catálogo de acordo com a memória do seu equipamento, ative a busca por significado nos seus documentos ou libere espaço.';

  @override
  String get ajGestionarModelos => 'Gerenciar modelos de IA';

  @override
  String ajCopiado(Object que) {
    return '$que copiado';
  }

  @override
  String get ajApiTitulo => 'API compatível com OpenAI';

  @override
  String get ajApiExplicacion =>
      'Use o modelo carregado a partir do VS Code (Continue, Cline…) ou de outras ferramentas DESTE computador. Só escuta em 127.0.0.1 e exige o token.';

  @override
  String get ajUrlBase => 'URL base';

  @override
  String get ajToken => 'Token';

  @override
  String get ajModelo => 'Modelo';

  @override
  String get ajCambiarToken => 'Trocar token';

  @override
  String get ajMemoriaSub => 'O que o Vierordt lembra em todas as conversas';

  @override
  String get ajAvisoLegal => 'Aviso legal e licença';

  @override
  String get ajLicenciasTerceros => 'Licenças de terceiros';

  @override
  String get ajDiagnostico => 'Diagnóstico do navegador';

  @override
  String get ajDiagnosticoSub => 'Espaço, modelos salvos e últimos erros';

  @override
  String get ajGpuCerrada =>
      'O app fechou da última vez que usou a GPU, então ela foi desativada. O Vierordt usa o processador.';

  @override
  String ajGpuEnUso(Object devices) {
    return 'Em uso: $devices.';
  }

  @override
  String get ajGpuNinguna =>
      'Nenhuma GPU compatível (Vulkan) foi detectada. O Vierordt usa o processador.';

  @override
  String get ajGpuReinicio => 'Será aplicado ao reiniciar o app.';

  @override
  String get ajGpuProcesador => 'O Vierordt usa o processador.';

  @override
  String get ajGpuUsar => 'Usar GPU (experimental)';

  @override
  String citaFuentes(Object lista) {
    return 'Fontes: $lista';
  }

  @override
  String citaDocumentos(Object lista) {
    return 'Documentos: $lista';
  }

  @override
  String aplicarResumen(
      Object proyecto, Object raiz, Object tipo, Object mas, Object menos) {
    return '$proyecto · $raiz\n$tipo: +$mas −$menos. Revise antes de aplicar: o modelo pode errar.';
  }

  @override
  String get aplicarFicheroNuevo => 'Arquivo NOVO';

  @override
  String get aplicarCambiosTipo => 'Alterações';

  @override
  String get ajGpuExplicacion =>
      'Com uma placa de vídeo compatível com Vulkan as respostas podem ser várias vezes mais rápidas. Ainda não foi testado em muitos equipamentos: se o app fechar, a opção se desativa sozinha.';

  @override
  String get ajGpuReabrir =>
      ' Feche e abra o Vierordt de novo para aplicar a alteração.';

  @override
  String get modGestion => 'Gestão de modelos';

  @override
  String get modSemanticaTitulo => 'Busca por significado nos documentos';

  @override
  String get modSemanticaActiva =>
      'Ativa. Encontra nos seus PDF os trechos relacionados à pergunta mesmo que usem outras palavras.';

  @override
  String get modSemanticaDesactivada =>
      'Desativada por você. O Vierordt só busca nos seus documentos os trechos que compartilham palavras com a pergunta. O modelo continua baixado: ative-a de novo quando quiser.';

  @override
  String modSemanticaInactiva(Object displayName, Object sizeMb) {
    return 'Sem ela, o Vierordt só encontra nos seus PDF os trechos que compartilham palavras com a pergunta. Baixe o modelo $displayName ($sizeMb MB, uma única vez; depois funciona sem conexão).';
  }

  @override
  String modActivar(Object sizeMb) {
    return 'Ativar ($sizeMb MB)';
  }

  @override
  String get modDescargandoModelo => 'Baixando modelo…';

  @override
  String get modSemanticaActivada => 'Busca por significado ativada.';

  @override
  String modErrorActivar(Object error) {
    return 'Não foi possível ativar: $error';
  }

  @override
  String modTamano(Object estimatedSizeMb) {
    return 'Tamanho estimado: $estimatedSizeMb MB';
  }

  @override
  String get modRequerido =>
      'Este modelo é necessário para o funcionamento principal.';

  @override
  String errorDetalle(Object error) {
    return 'Erro: $error';
  }

  @override
  String get modCatalogo => 'Catálogo de modelos';

  @override
  String get modBuscarNuevos => 'Buscar novos';

  @override
  String get modRamDesconocida =>
      'Não foi possível medir a memória deste dispositivo; assume-se 4 GB.';

  @override
  String modRam(Object valor0) {
    return 'Memória do dispositivo: $valor0 GB. Recomenda-se o melhor modelo que cabe com folga.';
  }

  @override
  String modFormato(Object name) {
    return 'formato $name';
  }

  @override
  String get modLento => 'pode ficar lento ou não caber na memória';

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
      'Substituirá o modelo atual, que será apagado do dispositivo antes de baixar o novo. O download precisa de conexão; depois tudo funciona sem internet.';

  @override
  String get modCatalogoActualizado => 'Catálogo atualizado.';

  @override
  String get modCatalogoReciente => 'Você já tem o catálogo mais recente.';

  @override
  String get modCatalogoNoDisponible =>
      'A atualização do catálogo ainda não está disponível nesta versão.';

  @override
  String get modCatalogoError =>
      'Não foi possível consultar o catálogo. Verifique a conexão.';

  @override
  String get modNoDescargado => 'Não baixado';

  @override
  String get modDescargando => 'Baixando';

  @override
  String get modEnDisco => 'No disco';

  @override
  String get modCargando => 'Carregando';

  @override
  String get modListo => 'Pronto';

  @override
  String get error => 'Erro';

  @override
  String get modDescargar => 'Baixar';

  @override
  String get modCargarMemoria => 'Carregar na memória';

  @override
  String get modDescargarMemoria => 'Liberar da memória';

  @override
  String get modReintentar => 'Tentar baixar de novo';

  @override
  String get mmEsperaRespuesta => 'Aguarde a resposta em andamento terminar.';

  @override
  String mmNoCargo(Object displayName, Object e) {
    return 'Não foi possível carregar $displayName: $e';
  }

  @override
  String get mmEligeModelo =>
      'Escolha um modelo do catálogo ou arraste um arquivo .gguf.';

  @override
  String get mmSinUrl => 'Modelo não configurado: falta a URL de download.';

  @override
  String get mmChecksum =>
      'O download foi corrompido (o checksum não confere). Tente baixar de novo.';

  @override
  String get mmErrorRed =>
      'Erro de rede durante o download. Verifique sua conexão e tente de novo.';

  @override
  String get mmNoGuardo =>
      'Não foi possível salvar o arquivo do modelo no dispositivo.';

  @override
  String get mmFalloContexto => 'Falha ao inicializar o contexto do modelo.';

  @override
  String get mmCorrupto =>
      'Falha ao carregar o modelo. O arquivo pode estar corrompido ou incompleto. Exclua-o e baixe-o de novo.';

  @override
  String mmNoCargoSeleccionado(Object e) {
    return 'Não foi possível carregar o modelo selecionado: $e';
  }

  @override
  String get mmErrorDesconocido => 'Erro desconhecido';

  @override
  String get asPdfNoDisponible =>
      'A importação de documentos PDF não está disponível nesta plataforma.';

  @override
  String asErrorDocumento(Object e) {
    return 'Erro ao carregar o documento: $e';
  }

  @override
  String get asIndexando => 'Indexando trechos…';

  @override
  String asIndexandoN(Object valor0, Object total) {
    return 'Indexando trechos $valor0/$total…';
  }

  @override
  String get asCodigoNoImportado => 'Não foi possível importar o código.';

  @override
  String get asIndexandoCodigo => 'Indexando código…';

  @override
  String asErrorCodigo(Object e) {
    return 'Erro ao importar código: $e';
  }

  @override
  String get asSinSelector =>
      'Esta plataforma não permite selecionar arquivos.';

  @override
  String asNoCargoModelo(Object e) {
    return 'Não foi possível carregar o modelo: $e';
  }

  @override
  String asNoCargoFichero(Object fileName, Object e) {
    return 'Não foi possível carregar \"$fileName\": $e';
  }

  @override
  String asErrorGenerar(Object error) {
    return '⚠️ Erro ao gerar a resposta: $error';
  }

  @override
  String asNoGenero(Object e) {
    return '⚠️ Não foi possível gerar a resposta: $e';
  }

  @override
  String get asSinConversacion => 'Não há uma conversa ativa.';

  @override
  String get asConvNoEncontrada => 'Conversa não encontrada.';

  @override
  String get asSinMensajes => 'Ainda não há mensagens para exportar.';

  @override
  String get asExportarNoDisponible =>
      'A exportação para arquivo não está disponível nesta plataforma.';

  @override
  String asErrorEliminar(Object e) {
    return 'Falha ao excluir o documento: $e';
  }

  @override
  String get asSinModelo => 'Nenhum modelo carregado';

  @override
  String get asModeloLocal => 'Modelo local';

  @override
  String get ragDescargando => 'Baixando modelo';

  @override
  String get ragIndexando => 'Indexando documentos';

  @override
  String get ragNoInstalada => 'Busca por significado não instalada.';

  @override
  String get ragSemantica => 'Busca por significado';

  @override
  String get ragPalabras => 'Busca por palavras-chave';

  @override
  String asCargando(Object nombre, Object pct) {
    return 'Carregando $nombre…$pct';
  }

  @override
  String get modelo => 'modelo';

  @override
  String get sinModeloTitulo => '**Nenhum modelo carregado.**';

  @override
  String get sinModeloTexto =>
      'Arraste um arquivo `.gguf` para o chat ou selecione-o com o botão de carregar para começar a conversar. Tudo é processado no seu dispositivo: o modelo não é enviado a nenhum servidor.';

  @override
  String sinModeloDocs(Object n) {
    return 'Seus documentos já estão indexados: foram encontrados $n trecho(s) relevantes para esta pergunta, que serão usados como contexto assim que houver um modelo disponível.';
  }

  @override
  String pdfLeyendo(Object hechas, Object total) {
    return 'Lendo página $hechas de $total…';
  }

  @override
  String pdfOcr(Object valor0, Object length) {
    return 'Reconhecendo texto digitalizado (página $valor0 de $length)…';
  }

  @override
  String get pdfSinTexto =>
      'Não foi possível extrair texto do PDF. Pode ser um documento digitalizado de baixa qualidade ou vazio.';

  @override
  String get pdfError =>
      'Erro ao processar o PDF. O arquivo pode estar danificado, protegido por senha ou em um formato não compatível.';

  @override
  String get impGuardando => 'Salvando documento…';

  @override
  String get impExtrayendo => 'Extraindo texto do documento…';

  @override
  String impLeyendoFicheros(Object length) {
    return 'Lendo $length arquivos…';
  }

  @override
  String impCodigoNombre(Object length) {
    return 'Código ($length arquivos)';
  }

  @override
  String get impBuscandoCodigo => 'Procurando código na pasta…';

  @override
  String impLeyendoCodigo(Object length) {
    return 'Lendo código… $length arquivos';
  }

  @override
  String get impVariosWeb => 'No navegador, escolha vários arquivos.';

  @override
  String get expTitulo => 'Vierordt — Conversa';

  @override
  String expFecha(Object valor0) {
    return 'Data de exportação: $valor0';
  }

  @override
  String get expUsuario => 'Usuário';

  @override
  String get expAsistente => 'Assistente';

  @override
  String get expPie =>
      'Gerado pelo Vierordt com um modelo local. Revise o conteúdo: um modelo de linguagem pode errar.';

  @override
  String impResumenCodigo(Object valor0, Object length) {
    return '$valor0 arquivos, $length trechos';
  }

  @override
  String impSinCodigo(Object saltados) {
    return 'Nenhum código reconhecível foi encontrado$saltados.';
  }

  @override
  String impBinariosSaltados(Object n) {
    return ' ($n arquivos binários ignorados)';
  }

  @override
  String get hwTitulo => 'Hardware e parâmetros';

  @override
  String get hwSub => 'Contexto, cache, GPU e amostragem do modelo';

  @override
  String get hwPerfil => 'Perfil';

  @override
  String get hwGeneral => 'Geral (todos os modelos)';

  @override
  String hwDelModelo(Object modelo) {
    return 'Somente $modelo';
  }

  @override
  String get hwBasico => 'Básico';

  @override
  String get hwAvanzado => 'Avançado';

  @override
  String get hwAuto => 'Automático';

  @override
  String get hwContexto => 'Contexto (tokens)';

  @override
  String get hwContextoAyuda =>
      'Quanto texto considera de uma vez: histórico e documentos. Mais contexto usa mais memória e demora mais para começar a responder.';

  @override
  String get hwCacheKv => 'Cache de contexto (KV)';

  @override
  String get hwCacheKvAyuda =>
      'q8_0 ocupa quase metade de f16 com perda de qualidade mínima; q4_0, menos ainda, mas com mais perda.';

  @override
  String get hwTemperatura => 'Temperatura';

  @override
  String get hwTemperaturaAyuda =>
      'Baixa: respostas precisas e repetíveis. Alta: mais variadas.';

  @override
  String get hwMaxTokens => 'Tamanho máximo da resposta (tokens)';

  @override
  String hwMemoria(Object kv) {
    return 'Cache KV estimado: $kv MB';
  }

  @override
  String get hwMemoriaAviso =>
      'Pode não caber na memória deste dispositivo: se o app fechar ou ficar lento, reduza o contexto ou use q8_0.';

  @override
  String get hwFlash => 'Flash attention';

  @override
  String get hwSi => 'Sim';

  @override
  String get hwNo => 'Não';

  @override
  String get hwHilos => 'Threads de CPU (geração)';

  @override
  String get hwHilosPrefill => 'Threads de CPU (leitura do prompt)';

  @override
  String get hwLote => 'Lote lógico';

  @override
  String get hwLoteFisico => 'Lote físico';

  @override
  String get hwCapasGpu => 'Camadas na GPU (-1 = todas)';

  @override
  String get hwDispositivoGpu => 'Dispositivo GPU (índice)';

  @override
  String get hwMlock => 'Fixar o modelo na RAM (mlock)';

  @override
  String get hwMmap => 'Mapear o modelo do disco (mmap)';

  @override
  String get hwTopP => 'Top-p';

  @override
  String get hwTopK => 'Top-k';

  @override
  String get hwMinP => 'Min-p';

  @override
  String get hwRepeticion => 'Penalidade de repetição';

  @override
  String get hwPresencia => 'Penalidade de presença';

  @override
  String get hwFrecuencia => 'Penalidade de frequência';

  @override
  String get hwSemilla => 'Semente';

  @override
  String get hwVacioAuto => 'Vazio = automático';

  @override
  String get hwGuardar => 'Salvar';

  @override
  String get hwRestaurar => 'Restaurar recomendados';

  @override
  String get hwGuardado => 'Ajustes salvos';

  @override
  String get hwRecargar => 'Recarregar o modelo';

  @override
  String get hwRecargaPendiente =>
      'Há mudanças (contexto, cache, GPU…) que se aplicam ao recarregar o modelo.';

  @override
  String get hwRecargado => 'Modelo recarregado';

  @override
  String get hwNoRecargable =>
      'Não é possível recarregar agora (sem modelo ou respondendo).';

  @override
  String hwContextoActual(Object n) {
    return 'Contexto em uso: $n tokens';
  }

  @override
  String get hwNoWeb =>
      'No navegador não há GPU, mlock nem mmap: esses ajustes não se aplicam.';

  @override
  String get hwValorInvalido => 'Valor inválido';

  @override
  String get hwMuestreoAyuda =>
      'A temperatura e o restante da amostragem se aplicam na próxima resposta, sem recarregar.';
}
