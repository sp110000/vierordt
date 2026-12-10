// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:vierordt/services/catalog/model_catalog.dart';
import 'package:vierordt/services/embedding/embedding_model.dart';
import 'package:vierordt/services/model_manager.dart';
import 'package:vierordt/services/rag_service.dart';
import '../services/idioma/idioma.dart';

class ModelManagementScreen extends StatefulWidget {
  const ModelManagementScreen({super.key});

  @override
  State<ModelManagementScreen> createState() => _ModelManagementScreenState();
}

class _ModelManagementScreenState extends State<ModelManagementScreen> {
  final ModelManager _modelManager = ModelManager.instance;

  @override
  void initState() {
    super.initState();
    _modelManager.addListener(_onModelStateChanged);
  }

  @override
  void dispose() {
    _modelManager.removeListener(_onModelStateChanged);
    super.dispose();
  }

  void _onModelStateChanged() {
    // Forzamos la reconstrucción del widget cuando el ModelManager notifica cambios.
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t.modGestion),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildSemanticCard(),
          ..._modelManager.models.values.map(_buildModelTile),
          ..._buildCatalogSection(),
        ],
      ),
    );
  }

  // ── Búsqueda por significado (embeddings) ───────────────────────────────

  // La instalación (manual o la automática del arranque) la publica
  // `RagService.instalacion`: la tarjeta solo la refleja.
  Widget _buildSemanticCard() {
    return ValueListenableBuilder<(String, double)?>(
      valueListenable: RagService.instance.instalacion,
      builder: (context, progreso, _) {
        final rag = RagService.instance;
        final active = rag.isOnnxActive;
        final String texto;
        if (progreso != null) {
          texto = t.modSemanticaInactiva(
              EmbeddingModel.displayName, EmbeddingModel.sizeMb);
        } else if (rag.modeloCargado) {
          texto = active ? t.modSemanticaActiva : t.modSemanticaDesactivada;
        } else {
          texto = t.modSemanticaInactiva(
              EmbeddingModel.displayName, EmbeddingModel.sizeMb);
        }
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(active ? Icons.check_circle : Icons.manage_search,
                      color: active ? Colors.green : null),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(t.modSemanticaTitulo,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  if (rag.modeloCargado && progreso == null)
                    Switch(
                      value: active,
                      onChanged: (v) async {
                        await rag.setActiva(v);
                        if (mounted) setState(() {});
                      },
                    ),
                ]),
                const SizedBox(height: 8),
                Text(texto),
                if (progreso != null) ...[
                  const SizedBox(height: 12),
                  Text('${progreso.$1}… ${(progreso.$2 * 100).round()}%'),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: progreso.$2),
                ] else if (!rag.modeloCargado) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _installSemantic,
                      icon: const Icon(Icons.download),
                      label: Text(t.modActivar(EmbeddingModel.sizeMb)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _installSemantic() async {
    String? error;
    try {
      await RagService.instance.installSemantic();
    } catch (e) {
      error = '$e';
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error == null
            ? t.modSemanticaActivada
            : t.modErrorActivar(error))));
  }

  Widget _buildModelTile(ModelConfig config) {
    final state = _modelManager.getState(config.id);
    final progress = _modelManager.getProgress(config.id);
    final error = _modelManager.getError(config.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    config.displayName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                _buildStateChip(state),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t.modTamano(config.estimatedSizeMb),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (config.isRequired)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  t.modRequerido,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.orange.shade700),
                ),
              ),
            const SizedBox(height: 16),
            if (state == ModelState.downloading)
              LinearProgressIndicator(value: progress > 0 ? progress : null),
            if (state == ModelState.error && error != null)
              Text(
                t.errorDetalle(error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _buildActionButtons(config, state),
            ),
          ],
        ),
      ),
    );
  }

  // --- Catálogo ---

  bool _refreshing = false;

  List<Widget> _buildCatalogSection() {
    final mm = _modelManager;
    final platform = mm.deviceProfile?.platform ?? 'android';
    final ram = mm.deviceProfile?.totalRamMb;
    final busy = {
      ModelState.downloading,
      ModelState.loading,
      ModelState.unloading
    }.contains(mm.getState(ModelId.general));
    final theme = Theme.of(context);

    return [
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text(t.modCatalogo, style: theme.textTheme.titleLarge),
          ),
          TextButton.icon(
            onPressed: _refreshing ? null : _refreshCatalog,
            icon: _refreshing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            label: Text(t.modBuscarNuevos),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          ram == null
              ? t.modRamDesconocida
              : t.modRam((ram / 1024).toStringAsFixed(1)),
          style: theme.textTheme.bodySmall,
        ),
      ),
      for (final e in mm.catalog.forPlatform(platform))
        _buildCatalogTile(e, ram, busy),
    ];
  }

  Widget _buildCatalogTile(CatalogEntry e, int? ram, bool busy) {
    final mm = _modelManager;
    final installed = mm.installedCatalogId == e.id;
    final recommended = mm.recommendedModel?.id == e.id;
    final tooBig = e.minRamMb > (ram ?? DeviceProfile.assumedRamMb);
    final size = e.sizeMb >= 1024
        ? '${(e.sizeMb / 1024).toStringAsFixed(1)} GB'
        : '${e.sizeMb} MB';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(e.displayName),
        subtitle: Text([
          size,
          t.modFormato(e.template.name),
          if (tooBig) t.modLento,
        ].join(' · ')),
        leading: Icon(
          installed
              ? Icons.check_circle
              : recommended
                  ? Icons.star
                  : Icons.memory,
          color: installed
              ? Colors.green
              : recommended
                  ? Colors.amber.shade700
                  : null,
        ),
        trailing: installed
            ? Text(t.modInstalado)
            : TextButton(
                onPressed: busy ? null : () => _confirmInstall(e),
                child: Text(
                    recommended ? t.modInstalarRecomendado : t.modInstalar),
              ),
      ),
    );
  }

  Future<void> _confirmInstall(CatalogEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.modInstalarTitulo(e.displayName)),
        content: Text(t.modSustituira),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancelar)),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.modInstalar)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _modelManager.installCatalogModel(e);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$err')));
      }
    }
  }

  Future<void> _refreshCatalog() async {
    setState(() => _refreshing = true);
    final r = await _modelManager.refreshCatalog();
    if (!mounted) return;
    setState(() => _refreshing = false);
    final msg = switch (r) {
      CatalogRefresh.updated => t.modCatalogoActualizado,
      CatalogRefresh.upToDate => t.modCatalogoReciente,
      CatalogRefresh.notConfigured => t.modCatalogoNoDisponible,
      CatalogRefresh.failed => t.modCatalogoError,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildStateChip(ModelState state) {
    Color color;
    String label;
    switch (state) {
      case ModelState.notDownloaded:
        color = Colors.grey;
        label = t.modNoDescargado;
        break;
      case ModelState.downloading:
        color = Colors.blue;
        label = t.modDescargando;
        break;
      case ModelState.downloaded:
        color = Colors.indigo;
        label = t.modEnDisco;
        break;
      case ModelState.loading:
        color = Colors.orange;
        label = t.modCargando;
        break;
      case ModelState.ready:
        color = Colors.green;
        label = t.modListo;
        break;
      case ModelState.unloading:
        color = Colors.orange.shade200;
        label = t.modDescargando;
        break;
      case ModelState.error:
        color = Colors.red;
        label = t.error;
        break;
    }
    return Chip(
      label: Text(label),
      backgroundColor: color,
      labelStyle: const TextStyle(color: Colors.white),
    );
  }

  List<Widget> _buildActionButtons(ModelConfig config, ModelState state) {
    final bool isRequired = config.isRequired;

    switch (state) {
      case ModelState.notDownloaded:
        return [
          ElevatedButton(
            onPressed: () => _modelManager.downloadModel(config.id),
            child: Text(t.modDescargar),
          ),
        ];
      case ModelState.downloading:
        return [
          OutlinedButton(
            onPressed: () => _modelManager.cancelDownload(config.id),
            child: Text(t.cancelar),
          ),
        ];
      case ModelState.downloaded:
        return [
          if (!isRequired)
            TextButton(
              onPressed: () async {
                await _modelManager.deleteModel(config.id);
                if (mounted) setState(() {});
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(t.eliminar),
            ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _modelManager.loadModel(config.id),
            child: Text(t.modCargarMemoria),
          ),
        ];
      case ModelState.ready:
        return [
          if (!isRequired)
            TextButton(
              onPressed: () async {
                await _modelManager.deleteModel(config.id);
                if (mounted) setState(() {});
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(t.eliminar),
            ),
          const SizedBox(width: 8),
          if (!isRequired)
            OutlinedButton(
              onPressed: () => _modelManager.unloadModel(config.id),
              child: Text(t.modDescargarMemoria),
            ),
        ];
      case ModelState.error:
        return [
          ElevatedButton(
            onPressed: () => _modelManager.downloadModel(config.id),
            child: Text(t.modReintentar),
          ),
        ];
      case ModelState.loading:
      case ModelState.unloading:
        return [const CircularProgressIndicator()];
    }
  }
}
