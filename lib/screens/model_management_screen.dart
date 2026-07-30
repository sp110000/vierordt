import 'package:flutter/material.dart';
import 'package:dropgguf/services/model_manager.dart';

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
        title: const Text('Gestión de Modelos'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: _modelManager.models.values
            .map((config) => _buildModelTile(config))
            .toList(),
      ),
    );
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
              'Tamaño estimado: ${config.estimatedSizeMb} MB',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (config.isRequired)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  'Este modelo es requerido para el funcionamiento principal.',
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
                'Error: $error',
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

  Widget _buildStateChip(ModelState state) {
    Color color;
    String label;
    switch (state) {
      case ModelState.notDownloaded:
        color = Colors.grey;
        label = 'No Descargado';
        break;
      case ModelState.downloading:
        color = Colors.blue;
        label = 'Descargando';
        break;
      case ModelState.downloaded:
        color = Colors.indigo;
        label = 'En Disco';
        break;
      case ModelState.loading:
        color = Colors.orange;
        label = 'Cargando';
        break;
      case ModelState.ready:
        color = Colors.green;
        label = 'Listo';
        break;
      case ModelState.unloading:
        color = Colors.orange.shade200;
        label = 'Descargando';
        break;
      case ModelState.error:
        color = Colors.red;
        label = 'Error';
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
            child: const Text('Descargar'),
          ),
        ];
      case ModelState.downloading:
        return [
          OutlinedButton(
            onPressed: () => _modelManager.cancelDownload(config.id),
            child: const Text('Cancelar'),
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
              child: const Text('Eliminar'),
            ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _modelManager.loadModel(config.id),
            child: const Text('Cargar en Memoria'),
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
              child: const Text('Eliminar'),
            ),
          const SizedBox(width: 8),
          if (!isRequired)
            OutlinedButton(
              onPressed: () => _modelManager.unloadModel(config.id),
              child: const Text('Descargar de Memoria'),
            ),
        ];
      case ModelState.error:
        return [
          ElevatedButton(
            onPressed: () => _modelManager.downloadModel(config.id),
            child: const Text('Reintentar Descarga'),
          ),
        ];
      case ModelState.loading:
      case ModelState.unloading:
        return [const CircularProgressIndicator()];
    }
  }
}
