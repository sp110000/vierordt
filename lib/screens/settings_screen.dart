// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/screens/settings_screen.dart
// Pantalla de ajustes refactorizada para usar ListenableBuilder

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_colors.dart';
import '../app_state.dart';
import '../app_version.dart';
import 'model_management_screen.dart';
import '../services/gpu/gpu_settings.dart';
import '../services/diagnostico/diagnostico_navegador.dart';
import 'aviso_legal_screen.dart';
import 'diagnostico_navegador_screen.dart';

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

            if (GpuSettings.instance.supported) ...[
              const _SectionHeader(label: 'ACELERACIÓN POR GPU'),
              const _GpuSection(),
              const SizedBox(height: 20),
            ],

            const _SectionHeader(label: 'ARQUITECTURA'),
            _buildArchSection(),
            const SizedBox(height: 20),

            const _SectionHeader(label: 'INFORMACIÓN'),
            _buildInfoSection(),
            const SizedBox(height: 20),

            const _SectionHeader(label: 'LEGAL Y SOPORTE'),
            const _LegalSection(),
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
            'Elige el modelo de IA del catálogo según la memoria de tu equipo, '
            'activa la búsqueda por significado en tus documentos o libera '
            'espacio.',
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
                foregroundColor: AppColors.onOrange,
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
      ('llama.cpp', 'Motor GGUF en el dispositivo (wllama en web)'),
      ('SQLite + FTS5', 'Documentos y búsqueda por palabras (BM25)'),
      ('multilingual-e5-small', 'Búsqueda por significado (opcional)'),
      ('RRF', 'Fusión de ambas búsquedas'),
      ('RAG', 'Recuperación + generación'),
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
            'Vierordt v$kAppVersion',
            style:
                TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'Motor de inferencia: llama.cpp con modelos GGUF\n'
            '  · Android, Windows, Linux: llama.cpp (nativo)\n'
            '  · navegador: wllama (WebAssembly)\n'
            'Documentos: extracción de texto + fragmentación + recuperación\n'
            'híbrida (BM25 sobre SQLite FTS5 + embeddings e5 si están activados)\n'
            'Datos: 100% locales, sin telemetría, sin conexión a internet',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 12, height: 1.6),
          ),
          SizedBox(height: 10),
          Text(
            'Toda la inferencia ocurre en tu dispositivo: ni los modelos ni tus '
            'documentos ni tus conversaciones salen de él.',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// Aviso legal, licencias de terceros y (solo web) diagnóstico del navegador.
class _LegalSection extends StatelessWidget {
  const _LegalSection();

  @override
  Widget build(BuildContext context) {
    Widget fila(
            IconData icono, String titulo, String sub, VoidCallback onTap) =>
        ListTile(
          leading: Icon(icono, color: AppColors.text),
          title: Text(titulo,
              style: const TextStyle(color: AppColors.text, fontSize: 14)),
          subtitle: Text(sub,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
          onTap: onTap,
        );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          fila(Icons.gavel_outlined, 'Aviso legal y licencia',
              'Software propietario · © 2026 Santiago Polo Ballesteros', () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AvisoLegalScreen()));
          }),
          fila(Icons.description_outlined, 'Licencias de terceros',
              'llama.cpp, wllama, pdf.js, tesseract.js, Flutter…', () {
            showLicensePage(
              context: context,
              applicationName: 'Vierordt',
              applicationVersion: 'v$kAppVersion',
              applicationLegalese:
                  '© 2026 Santiago Polo Ballesteros. Todos los derechos reservados.',
            );
          }),
          if (diagnosticoDisponible)
            fila(Icons.troubleshoot_outlined, 'Diagnóstico del navegador',
                'Espacio, modelos guardados y últimos errores', () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DiagnosticoNavegadorScreen()));
            }),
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

/// «Usar GPU (experimental)». Se aplica al reiniciar la app (ver GpuSettings).
class _GpuSection extends StatelessWidget {
  const _GpuSection();

  @override
  Widget build(BuildContext context) {
    final gpu = GpuSettings.instance;
    return ListenableBuilder(
      listenable: gpu,
      builder: (context, _) {
        final String estado;
        if (gpu.crashedLastTime) {
          estado = 'La app se cerró la última vez que usó la GPU, así que se '
              'ha desactivado. Vierordt usa el procesador.';
        } else if (gpu.activeThisRun && gpu.devices.isNotEmpty) {
          estado = 'En uso: ${gpu.devices}.';
        } else if (gpu.activeThisRun) {
          estado = 'No se detectó ninguna GPU compatible (Vulkan). Vierordt '
              'usa el procesador.';
        } else if (gpu.enabled) {
          estado = 'Se aplicará al reiniciar la app.';
        } else {
          estado = 'Vierordt usa el procesador.';
        }
        final pendiente = gpu.enabled != gpu.activeThisRun;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Usar GPU (experimental)',
                    style: TextStyle(color: AppColors.text)),
                subtitle: Text(estado,
                    style: TextStyle(
                        color: gpu.crashedLastTime
                            ? AppColors.warning
                            : AppColors.textMuted,
                        fontSize: 12)),
                value: gpu.enabled,
                onChanged: (v) => gpu.setEnabled(v),
              ),
              Text(
                'Con una tarjeta gráfica compatible con Vulkan las respuestas '
                'pueden ser varias veces más rápidas. Aún no se ha probado en '
                'muchos equipos: si la app se cierra, se desactiva sola.'
                '${pendiente ? ' Cierra y vuelve a abrir Vierordt para aplicar el cambio.' : ''}',
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 12, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }
}
