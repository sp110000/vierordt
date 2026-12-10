// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/screens/settings_screen.dart
// Pantalla de ajustes refactorizada para usar ListenableBuilder

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../app_colors.dart';
import '../widgets/marca_autor.dart';
import '../app_state.dart';
import '../app_version.dart';
import 'model_management_screen.dart';
import '../services/gpu/gpu_settings.dart';
import '../services/idioma/idioma.dart';
import '../services/server/local_api_server.dart';
import '../services/diagnostico/diagnostico_navegador.dart';
import 'aviso_legal_screen.dart';
import 'memoria_screen.dart';
import 'hardware_screen.dart';
import 'diagnostico_navegador_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(t.ajustes,
            style: const TextStyle(
                color: AppColors.text, fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(label: t.ajMotorActivo),
            // Usamos ListenableBuilder para reconstruir solo este widget
            // cuando cambie `nativeModelAvailable` en AppState.
            ListenableBuilder(
              listenable: context.watch<AppState>(),
              builder: (context, child) =>
                  _buildEngineStatus(context.read<AppState>()),
            ),
            const SizedBox(height: 20),

            _buildNativeSection(context),
            const SizedBox(height: 20),

            _SectionHeader(label: t.hwTitulo.toUpperCase()),
            const _HardwareSection(),
            const SizedBox(height: 20),

            if (GpuSettings.instance.supported) ...[
              _SectionHeader(label: t.ajGpu),
              const _GpuSection(),
              const SizedBox(height: 20),
            ],

            if (LocalApiServer.instance.supported) ...[
              _SectionHeader(label: t.ajServidor),
              const _ApiSection(),
              const SizedBox(height: 20),
            ],

            _SectionHeader(label: t.idiomaSeccion),
            const _IdiomaSection(),
            const SizedBox(height: 20),

            _SectionHeader(label: t.ajMemoriaLegal),
            const _LegalSection(),
            const SizedBox(height: 16),
            const MarcaAutor(color: AppColors.muted),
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
      label = t.ajMotorLocal;
      color = AppColors.success;
      icon = Icons.memory_rounded;
    } else {
      label = t.ajModoBasico;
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
                Text(t.ajMotorActivoTitulo,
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
          Text(
            t.ajGestionarExplicacion,
            style: const TextStyle(
                color: AppColors.textMuted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.data_object_rounded),
              label: Text(t.ajGestionarModelos),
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
}

/// Servidor local compatible con OpenAI: para usar el modelo de Vierordt
/// desde VS Code (Continue, Cline…) u otras herramientas del propio equipo.
class _ApiSection extends StatefulWidget {
  const _ApiSection();

  @override
  State<_ApiSection> createState() => _ApiSectionState();
}

class _ApiSectionState extends State<_ApiSection> {
  final _api = LocalApiServer.instance;
  bool _ocupado = false;

  Future<void> _cambiar(bool v) async {
    setState(() => _ocupado = true);
    await _api.setEnabled(v);
    if (mounted) setState(() => _ocupado = false);
  }

  void _copiar(String texto, String que) {
    Clipboard.setData(ClipboardData(text: texto));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.ajCopiado(que))));
  }

  @override
  Widget build(BuildContext context) {
    Widget fila(String etiqueta, String valor) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(etiqueta,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ),
              Expanded(
                child: SelectableText(valor,
                    style: const TextStyle(
                        fontFamily: 'JetBrainsMono', fontSize: 12)),
              ),
              IconButton(
                tooltip: t.copiar,
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => _copiar(valor, etiqueta),
              ),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: _api.running,
            onChanged: _ocupado ? null : _cambiar,
            title: Text(t.ajApiTitulo, style: const TextStyle(fontSize: 14)),
            subtitle: Text(
              t.ajApiExplicacion,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          if (_api.ultimoError != null)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(_api.ultimoError!,
                  style:
                      const TextStyle(color: AppColors.danger, fontSize: 12)),
            ),
          if (_api.running)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  fila(t.ajUrlBase, _api.baseUrl),
                  fila(t.ajToken, _api.token),
                  fila(t.ajModelo, 'vierordt'),
                  TextButton(
                    onPressed: () async {
                      await _api.regenerarToken();
                      if (mounted) setState(() {});
                    },
                    child: Text(t.ajCambiarToken),
                  ),
                ],
              ),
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
          fila(Icons.psychology_outlined, t.memoria, t.ajMemoriaSub, () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const MemoriaScreen()));
          }),
          fila(Icons.gavel_outlined, t.ajAvisoLegal,
              'Software propietario · © 2026 Santiago Polo Ballesteros', () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AvisoLegalScreen()));
          }),
          fila(Icons.description_outlined, t.ajLicenciasTerceros,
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
            fila(Icons.troubleshoot_outlined, t.ajDiagnostico,
                t.ajDiagnosticoSub, () {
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

/// Acceso a «Hardware y parámetros» (B3).
class _HardwareSection extends StatelessWidget {
  const _HardwareSection();

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: const Icon(Icons.tune, color: AppColors.text),
          title: Text(t.hwTitulo,
              style: const TextStyle(color: AppColors.text, fontSize: 14)),
          subtitle: Text(t.hwSub,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const HardwareScreen())),
        ),
      );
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
          estado = t.ajGpuCerrada;
        } else if (gpu.activeThisRun && gpu.devices.isNotEmpty) {
          estado = t.ajGpuEnUso(gpu.devices);
        } else if (gpu.activeThisRun) {
          estado = t.ajGpuNinguna;
        } else if (gpu.enabled) {
          estado = t.ajGpuReinicio;
        } else {
          estado = t.ajGpuProcesador;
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
                title: Text(t.ajGpuUsar,
                    style: const TextStyle(color: AppColors.text)),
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
                '${t.ajGpuExplicacion}${pendiente ? t.ajGpuReabrir : ''}',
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

/// Selector del idioma de la interfaz (B2 · A1).
class _IdiomaSection extends StatelessWidget {
  const _IdiomaSection();

  @override
  Widget build(BuildContext context) {
    final idioma = Idioma.instance;
    final opciones = <String?, String>{
      null: t.idiomaSistema,
      for (final e in Idioma.nombres.entries) e.key: e.value,
    };
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: const Icon(Icons.translate, color: AppColors.text),
        title: Text(t.idiomaTitulo,
            style: const TextStyle(color: AppColors.text, fontSize: 14)),
        subtitle: Text(t.idiomaAviso,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        trailing: DropdownButton<String?>(
          value: idioma.elegido,
          underline: const SizedBox.shrink(),
          dropdownColor: AppColors.surface,
          // Del tema: `style` sustituye al estilo por defecto y, con un
          // TextStyle suelto, se perdían la familia y su respaldo; en web el
          // motor iba a buscar una fuente a fonts.gstatic.com.
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.text, fontSize: 14),
          items: [
            for (final e in opciones.entries)
              DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
          ],
          onChanged: idioma.elegir,
        ),
      ),
    );
  }
}
