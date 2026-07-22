import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../app_colors.dart';
import '../models/knowledge_chunk.dart';

/// Pantalla de gestión de la base de conocimiento.
/// Permite visualizar y eliminar los PDFs cargados.
class KnowledgeScreen extends StatelessWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Biblioteca Médica'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => state.loadDocuments(),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (state.isLoading && state.documents.isEmpty) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.teal));
          }

          if (state.documents.isEmpty) {
            return const Center(
              child: Text(
                'No hay PDFs adicionales cargados.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            );
          }

          return ListView.builder(
            itemCount: state.documents.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final doc = state.documents[index];
              // Impedimos borrar la guía base interna para no romper el RAG mínimo
              final isInternal = doc.path.startsWith('internal://');

              return Card(
                color: AppColors.surface,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf_rounded,
                      color: isInternal ? AppColors.textMuted : AppColors.teal),
                  title: Text(
                    doc.name,
                    style: const TextStyle(
                        color: AppColors.text, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${doc.chunkCount} fragmentos • ${doc.sizeKb} KB',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: isInternal
                      ? const Icon(Icons.lock_outline_rounded,
                          color: AppColors.textMuted, size: 18)
                      : IconButton(
                          icon: const Icon(Icons.delete_sweep_rounded,
                              color: AppColors.danger),
                          onPressed: () => _confirmDelete(context, doc),
                        ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return FloatingActionButton.extended(
            onPressed:
                state.isLoading ? null : () => state.pickAndProcessDocument(),
            backgroundColor:
                state.isLoading ? AppColors.textMuted : AppColors.teal,
            icon: state.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.add_rounded, color: Colors.white),
            label: Text(
              state.isLoading ? 'Procesando...' : 'Añadir PDF',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          );
        },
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
