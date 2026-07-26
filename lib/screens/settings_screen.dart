// lib/screens/settings_screen.dart
// Pantalla de ajustes refactorizada para usar ListenableBuilder

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_colors.dart';
import '../app_state.dart';
import '../app_version.dart';
import 'model_management_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Ajustes',
            style:
                TextStyle(color: AppColors.text, fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(label: 'MOTOR IA ACTIVO'),
            // Usamos ListenableBuilder para reconstruir solo este widget
            // cuando cambie `nativeModelAvailable` en AppState.
            ListenableBuilder(
              listenable: context.watch<AppState>(),
              builder: (context, child) =>
                  _buildEngineStatus(context.read<AppState>()),
            ),
            const SizedBox(height: 20),

            const _SectionHeader(label: 'MODELO NATIVO (GGUF — LLAMA.CPP)'),
            _buildNativeSection(context),
            const SizedBox(height: 20),

            const _SectionHeader(label: 'ARQUITECTURA'),
            _buildArchSection(),
            const SizedBox(height: 20),

            const _SectionHeader(label: 'INFORMACIÓN'),
            _buildInfoSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildEngineStatus(AppState state) {
    String label;
    Color color;
    IconData icon;

    if (state.nativeModelAvailable) {
      label = 'Motor IA Local (GGUF) — Offline 100%';
      color = AppColors.success;
      icon = Icons.memory_rounded;
    } else {
      label = 'Modo Offline Básico (sin motor IA)';
      color = AppColors.danger;
      icon = Icons.key_off_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Motor activo',
                    style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                Text(label,
                    style:
                        const TextStyle(color: AppColors.text, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNativeSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            'Gestiona los modelos de IA especializados. Puedes descargar nuevos motores para diagnóstico, tratamiento o protocolos, o liberar espacio eliminando los que no uses.',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.data_object_rounded),
              label: const Text('Gestionar Modelos de IA'),
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (context) => const ModelManagementScreen(),
                ));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArchSection() {
    final items = [
      ('SQLite (sqflite)', 'Base vectorial local'),
      ('Embeddings TF-IDF', 'Búsqueda semántica offline'),
      ('Cosine Similarity', 'Ranking de relevancia'),
      ('RAG Pipeline', 'Recuperación + Generación'),
      ('file_picker', 'Importación de PDFs y TXTs'),
      ('fllama (llama.cpp)', 'Motor GGUF on-device'),
      ('ONNX Runtime', 'Embeddings neurales offline'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: items
            .map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                            color: AppColors.teal, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Text(item.$1,
                          style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                      const Spacer(),
                      Text(item.$2,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11)),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vierordt v$kAppVersion (Offline)',
            style:
                TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'Arquitectura: Flutter + SQLite + RAG local\n'
            'Motor IA: Multi-motor (llama.cpp) con modelos GGUF\n'
            'PDF Pipeline: Extracción propia + chunking + TF-IDF\n'
            'Datos: 100% locales, sin telemetría, sin conexión a internet\n\n'
            'Roadmap (Objetivos Estratégicos):\n'
            '**Obj. 1:** Sistema de soporte 100% offline (TRL 7).\n'
            '**Obj. 2:** Motor de búsqueda RAG híbrido (TRL 6).\n'
            '**Obj. 3:** Plataforma para el desarrollo y fine-tuning de modelos médicos especializados sobre corpus de datos latinoamericanos (TRL 4-5).',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 12, height: 1.6),
          ),
          SizedBox(height: 10),
          Text(
            'Este asistente es una herramienta de apoyo clínico. '
            'La decisión médica final es siempre responsabilidad del profesional de salud.',
            style:
                TextStyle(color: AppColors.warning, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label,
          style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1)),
    );
  }
}
