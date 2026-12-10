// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../app_colors.dart';
import '../models/knowledge_chunk.dart';
import '../services/idioma/idioma.dart';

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
        title: Text(t.fuentes),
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
          state.isImportingDocument ? t.procesando : t.anadir,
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
              title: Text(t.fuentesPdf),
              subtitle: Text(t.fuentesPdfSub),
              onTap: () => Navigator.pop(ctx, 'pdf'),
            ),
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: Text(t.fuentesCodigo),
              subtitle: Text(t.fuentesCodigoSub),
              onTap: () => Navigator.pop(ctx, 'codigo'),
            ),
            if (state.supportsCodeFolders)
              ListTile(
                leading: const Icon(Icons.folder_open_rounded),
                title: Text(t.fuentesCarpeta),
                subtitle: Text(t.fuentesCarpetaSub),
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
      return Center(
        child: Text(
          t.fuentesVacio,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted),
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
              ? Center(
                  child: Text(t.sinResultados,
                      style: const TextStyle(color: AppColors.textMuted)),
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
          hintText: t.fuentesBuscar,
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
          t.fuentesDetalle(doc.chunkCount, doc.sizeKb),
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
                Text(t.fuentesSubiendo,
                    style: const TextStyle(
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
                Text(t.fuentesNoCierres,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11)),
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
        title: Text(t.fuentesEliminarTitulo,
            style: const TextStyle(color: AppColors.text)),
        content: Text(
          t.fuentesEliminarTexto(doc.name),
          style: const TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t.cancelar,
                style: const TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              state.deleteDocument(doc.id);
              Navigator.pop(dialogContext);
              messenger.showSnackBar(
                SnackBar(content: Text(t.fuentesEliminado(doc.name))),
              );
            },
            child:
                Text(t.eliminar, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
