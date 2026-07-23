// lib/screens/tools/glasgow_screen.dart
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../services/clinical_tools/glasgow.dart';
import 'tool_ui.dart';

class GlasgowScreen extends StatefulWidget {
  const GlasgowScreen({super.key});

  @override
  State<GlasgowScreen> createState() => _GlasgowScreenState();
}

class _GlasgowScreenState extends State<GlasgowScreen> {
  // Descriptores estándar de cada componente (valor → descripción).
  static const _eyeOptions = {
    4: 'Espontánea',
    3: 'A la voz',
    2: 'Al dolor',
    1: 'Ninguna',
  };
  static const _verbalOptions = {
    5: 'Orientada',
    4: 'Confusa',
    3: 'Palabras inapropiadas',
    2: 'Sonidos incomprensibles',
    1: 'Ninguna',
  };
  static const _motorOptions = {
    6: 'Obedece órdenes',
    5: 'Localiza el dolor',
    4: 'Retirada al dolor',
    3: 'Flexión anormal',
    2: 'Extensión anormal',
    1: 'Ninguna',
  };

  int _eye = 4;
  int _verbal = 5;
  int _motor = 6;

  Color _accentFor(GlasgowSeverity s) => switch (s) {
        GlasgowSeverity.leve => AppColors.success,
        GlasgowSeverity.moderado => AppColors.warning,
        GlasgowSeverity.grave => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    // Los rangos del desplegable garantizan valores válidos (no lanza).
    final r = GlasgowScale.score(eye: _eye, verbal: _verbal, motor: _motor);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Escala de Glasgow')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ToolIntDropdown(
            label: 'Apertura ocular (O)',
            value: _eye,
            options: _eyeOptions,
            onChanged: (v) => setState(() => _eye = v),
          ),
          ToolIntDropdown(
            label: 'Respuesta verbal (V)',
            value: _verbal,
            options: _verbalOptions,
            onChanged: (v) => setState(() => _verbal = v),
          ),
          ToolIntDropdown(
            label: 'Respuesta motora (M)',
            value: _motor,
            options: _motorOptions,
            onChanged: (v) => setState(() => _motor = v),
          ),
          ToolResultCard(
            headline: 'GCS ${r.total}/15',
            subline: '${r.severityLabel} '
                '(O$_eye V$_verbal M$_motor)',
            accent: _accentFor(r.severity),
          ),
          const ToolDisclaimer(),
        ],
      ),
    );
  }
}
