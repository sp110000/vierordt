// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../app_colors.dart';
import '../models/knowledge_chunk.dart';

/// Pantalla de gestión de las fuentes documentales.
/// Permite visualizar, buscar, añadir y eliminar los PDFs importados.
class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Fuentes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => state.loadDocuments(),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBody(state),
          // Overlay de importación: feedback claro mientras se sube/indexa.
          if (state.isImportingDocument) _buildImportOverlay(state),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            state.isImportingDocument ? null : () => _elegirImportacion(state),
        backgroundColor:
            state.isImportingDocument ? AppColors.textMuted : AppColors.teal,
        icon: state.isImportingDocument
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          state.isImportingDocument ? 'Procesando…' : 'Añadir',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// PDF, ficheros de código o (escritorio) una carpeta de código.
  Future<void> _elegirImportacion(AppState state) async {
    void error(String msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }

    final opcion = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.bg,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: const Text('Documento PDF'),
              subtitle: const Text('Guías, libros, apuntes… (con OCR en web)'),
              onTap: () => Navigator.pop(ctx, 'pdf'),
            ),
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: const Text('Ficheros de código'),
              subtitle:
                  const Text('Elige uno o varios para preguntar sobre ellos'),
              onTap: () => Navigator.pop(ctx, 'codigo'),
            ),
            if (state.supportsCodeFolders)
              ListTile(
                leading: const Icon(Icons.folder_open_rounded),
                title: const Text('Carpeta de un proyecto'),
                subtitle: const Text(
                    'Todo su código (sin dependencias ni compilados)'),
                onTap: () => Navigator.pop(ctx, 'carpeta'),
              ),
          ],
        ),
      ),
    );
    switch (opcion) {
      case 'pdf':
        await state.pickAndProcessDocument(onError: error);
      case 'codigo':
        await state.pickAndProcessCode(onError: error);
      case 'carpeta':
        await state.pickAndProcessCode(folder: true, onError: error);
    }
  }

  Widget _buildBody(AppState state) {
    if (state.isLoading && state.documents.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.teal));
    }

    if (state.documents.isEmpty) {
      return const Center(
        child: Text(
          'Aún no has añadido documentos.\nImporta un PDF o tu código para que '
          'el modelo lo use como contexto.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    final q = _query.trim().toLowerCase();
    final docs = q.isEmpty
        ? state.documents
        : state.documents
            .where((d) => d.name.toLowerCase().contains(q))
            .toList();

    return Column(
      children: [
        _buildSearchField(),
        Expanded(
          child: docs.isEmpty
              ? const Center(
                  child: Text('Sin resultados',
                      style: TextStyle(color: AppColors.textMuted)),
                )
              : ListView.builder(
                  itemCount: docs.length,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemBuilder: (context, index) => _buildDocTile(docs[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        style: const TextStyle(color: AppColors.text, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Buscar documentos…',
          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppColors.textMuted, size: 20),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildDocTile(KnowledgeDocument doc) {
    // Los documentos `internal://` eran la guía médica semilla, que ya no se
    // siembra. En una instalación que venga de la versión clínica todavía
    // existe, y el usuario DEBE poder borrarla: antes estaba protegida con un
    // candado "para no romper el RAG mínimo". `deleteDocument` ya omite el
    // borrado del fichero físico para estas rutas sintéticas.

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading:
            const Icon(Icons.picture_as_pdf_rounded, color: AppColors.teal),
        title: Text(
          doc.name,
          style: const TextStyle(
              color: AppColors.text, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${doc.chunkCount} fragmentos • ${doc.sizeKb} KB',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.danger),
          onPressed: () => _confirmDelete(context, doc),
        ),
      ),
    );
  }

  /// Overlay modal con el progreso de importación del documento.
  Widget _buildImportOverlay(AppState state) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.55),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_upload_rounded,
                    color: AppColors.teal, size: 40),
                const SizedBox(height: 14),
                const Text('Subiendo documento',
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  state.importStatus,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: state.importProgress, // null = indeterminado
                    minHeight: 6,
                    backgroundColor: AppColors.surface2,
                    valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                  ),
                ),
                if (state.importProgress != null) ...[
                  const SizedBox(height: 8),
                  Text('${(state.importProgress! * 100).round()}%',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
                const SizedBox(height: 6),
                const Text('No cierres la app mientras se procesa.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, KnowledgeDocument doc) {
    // Obtenemos el state y el messenger ANTES de mostrar el diálogo
    // para evitar problemas de contexto inválido después de `Navigator.pop`.
    final state = Provider.of<AppState>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface2,
        title: const Text('¿Eliminar documento?',
            style: TextStyle(color: AppColors.text)),
        content: Text(
          'Se borrarán todos los fragmentos de "${doc.name}" del motor de búsqueda. Esta acción no se puede deshacer.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              state.deleteDocument(doc.id);
              Navigator.pop(dialogContext);
              messenger.showSnackBar(
                SnackBar(
                    content: Text('"${doc.name}" eliminado correctamente')),
              );
            },
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
