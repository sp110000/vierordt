// lib/screens/tools/iv_drip_screen.dart
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../services/clinical_tools/iv_drip.dart';
import 'tool_ui.dart';

class IvDripScreen extends StatefulWidget {
  const IvDripScreen({super.key});

  @override
  State<IvDripScreen> createState() => _IvDripScreenState();
}

class _IvDripScreenState extends State<IvDripScreen> {
  final _volume = TextEditingController();
  final _time = TextEditingController();
  int _dropFactor = 20;

  IvDripResult? _result;
  String? _error;

  @override
  void dispose() {
    _volume.dispose();
    _time.dispose();
    super.dispose();
  }

  void _calculate() {
    setState(() {
      _result = null;
      _error = null;

      final volume = double.tryParse(_volume.text.trim());
      final time = double.tryParse(_time.text.trim());

      if (volume == null || time == null) {
        _error = 'Completa volumen y tiempo con números válidos.';
        return;
      }

      try {
        _result = IvDripCalculator.calculate(
          volumeMl: volume,
          timeMinutes: time,
          dropFactor: _dropFactor,
        );
      } on ArgumentError catch (e) {
        _error = '${e.message}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Goteo IV')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ToolNumberField(
              controller: _volume, label: 'Volumen a infundir', suffix: 'mL'),
          ToolNumberField(
              controller: _time, label: 'Tiempo de infusión', suffix: 'min'),
          ToolIntDropdown(
            label: 'Factor de goteo (equipo)',
            value: _dropFactor,
            options: {
              for (final f in IvDripCalculator.commonDropFactors)
                f: f == 60 ? 'gotas/mL (microgotero)' : 'gotas/mL (macrogotero)',
            },
            onChanged: (v) => setState(() => _dropFactor = v),
          ),
          ToolCalcButton(onPressed: _calculate),
          if (_error != null) ToolErrorText(_error!),
          if (r != null)
            ToolResultCard(
              headline: '${r.dropsPerMinute.toStringAsFixed(0)} gotas/min',
              subline: 'Equivale a ${r.mlPerHour.toStringAsFixed(1)} mL/h',
              breakdown: r.breakdown,
            ),
          const ToolDisclaimer(),
        ],
      ),
    );
  }
}
