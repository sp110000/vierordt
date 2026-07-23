// lib/screens/tools/tools_screen.dart
//
// Pantalla índice de herramientas clínicas. El registro `_tools` es el único
// punto de extensión: añadir una herramienta futura = crear su módulo puro en
// services/clinical_tools, su pantalla, y una entrada aquí.
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import 'curb65_screen.dart';
import 'dose_calculator_screen.dart';
import 'glasgow_screen.dart';
import 'iv_drip_screen.dart';

class _ToolEntry {
  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder builder;

  const _ToolEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });
}

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  static const List<_ToolEntry> _tools = [
    _ToolEntry(
      title: 'Calculadora de dosis',
      subtitle: 'Dosis por peso (mg/kg) y volumen',
      icon: Icons.medication_rounded,
      builder: _buildDose,
    ),
    _ToolEntry(
      title: 'Escala de Glasgow',
      subtitle: 'Nivel de consciencia (GCS 3–15)',
      icon: Icons.psychology_rounded,
      builder: _buildGlasgow,
    ),
    _ToolEntry(
      title: 'CURB-65',
      subtitle: 'Gravedad de neumonía adquirida en comunidad',
      icon: Icons.monitor_heart_rounded,
      builder: _buildCurb65,
    ),
    _ToolEntry(
      title: 'Goteo IV',
      subtitle: 'Gotas/min y mL/h',
      icon: Icons.water_drop_rounded,
      builder: _buildIvDrip,
    ),
  ];

  static Widget _buildDose(BuildContext _) => const DoseCalculatorScreen();
  static Widget _buildGlasgow(BuildContext _) => const GlasgowScreen();
  static Widget _buildCurb65(BuildContext _) => const Curb65Screen();
  static Widget _buildIvDrip(BuildContext _) => const IvDripScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Herramientas clínicas')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _tools.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final tool = _tools[i];
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: tool.builder)),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(tool.icon, color: AppColors.teal, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tool.title,
                            style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(tool.subtitle,
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textMuted),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
