// lib/screens/tools/curb65_screen.dart
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../services/clinical_tools/curb65.dart';
import 'tool_ui.dart';

class Curb65Screen extends StatefulWidget {
  const Curb65Screen({super.key});

  @override
  State<Curb65Screen> createState() => _Curb65ScreenState();
}

class _Curb65ScreenState extends State<Curb65Screen> {
  bool _confusion = false;
  bool _ureaOver7 = false;
  final _respiratoryRate = TextEditingController();
  final _systolic = TextEditingController();
  final _diastolic = TextEditingController();
  final _age = TextEditingController();

  Curb65Result? _result;
  String? _error;

  @override
  void dispose() {
    _respiratoryRate.dispose();
    _systolic.dispose();
    _diastolic.dispose();
    _age.dispose();
    super.dispose();
  }

  Color _accentFor(Curb65Risk risk) => switch (risk) {
        Curb65Risk.bajo => AppColors.success,
        Curb65Risk.intermedio => AppColors.warning,
        Curb65Risk.alto => AppColors.danger,
      };

  void _calculate() {
    setState(() {
      _result = null;
      _error = null;

      final rr = int.tryParse(_respiratoryRate.text.trim());
      final sys = int.tryParse(_systolic.text.trim());
      final dia = int.tryParse(_diastolic.text.trim());
      final age = int.tryParse(_age.text.trim());

      if (rr == null || sys == null || dia == null || age == null) {
        _error = 'Completa FR, PAS, PAD y edad con números válidos.';
        return;
      }

      try {
        _result = Curb65.score(
          confusion: _confusion,
          ureaOver7mmolL: _ureaOver7,
          respiratoryRate: rr,
          systolicBp: sys,
          diastolicBp: dia,
          age: age,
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
      appBar: AppBar(title: const Text('CURB-65')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ToolSwitchRow(
            label: 'Confusión',
            value: _confusion,
            onChanged: (v) => setState(() => _confusion = v),
          ),
          ToolSwitchRow(
            label: 'Urea > 7 mmol/L (BUN > 19 mg/dL)',
            value: _ureaOver7,
            onChanged: (v) => setState(() => _ureaOver7 = v),
          ),
          const SizedBox(height: 8),
          ToolNumberField(
              controller: _respiratoryRate,
              label: 'Frecuencia respiratoria',
              suffix: '/min',
              allowDecimal: false),
          ToolNumberField(
              controller: _systolic,
              label: 'Presión sistólica',
              suffix: 'mmHg',
              allowDecimal: false),
          ToolNumberField(
              controller: _diastolic,
              label: 'Presión diastólica',
              suffix: 'mmHg',
              allowDecimal: false),
          ToolNumberField(
              controller: _age,
              label: 'Edad',
              suffix: 'años',
              allowDecimal: false),
          ToolCalcButton(onPressed: _calculate),
          if (_error != null) ToolErrorText(_error!),
          if (r != null)
            ToolResultCard(
              headline: 'CURB-65: ${r.points}/5',
              subline: r.metCriteria.isEmpty
                  ? r.riskLabel
                  : '${r.riskLabel}\nCriterios: ${r.metCriteria.join(', ')}',
              accent: _accentFor(r.risk),
            ),
          const ToolDisclaimer(),
        ],
      ),
    );
  }
}
