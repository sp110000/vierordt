// lib/screens/tools/dose_calculator_screen.dart
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../services/clinical_tools/dose_calculator.dart';
import 'tool_ui.dart';

class DoseCalculatorScreen extends StatefulWidget {
  const DoseCalculatorScreen({super.key});

  @override
  State<DoseCalculatorScreen> createState() => _DoseCalculatorScreenState();
}

class _DoseCalculatorScreenState extends State<DoseCalculatorScreen> {
  final _weight = TextEditingController();
  final _mgPerKg = TextEditingController();
  final _timesPerDay = TextEditingController(text: '1');
  final _concentration = TextEditingController();

  DoseResult? _result;
  String? _error;

  @override
  void dispose() {
    _weight.dispose();
    _mgPerKg.dispose();
    _timesPerDay.dispose();
    _concentration.dispose();
    super.dispose();
  }

  void _calculate() {
    setState(() {
      _result = null;
      _error = null;

      final weight = double.tryParse(_weight.text.trim());
      final mgPerKg = double.tryParse(_mgPerKg.text.trim());
      final times = int.tryParse(_timesPerDay.text.trim());
      final concText = _concentration.text.trim();
      final conc = concText.isEmpty ? null : double.tryParse(concText);

      if (weight == null || mgPerKg == null || times == null) {
        _error =
            'Completa peso, dosis por kg y tomas por día con números válidos.';
        return;
      }
      if (concText.isNotEmpty && conc == null) {
        _error = 'La concentración no es un número válido.';
        return;
      }

      try {
        _result = DoseCalculator.calculate(
          weightKg: weight,
          mgPerKg: mgPerKg,
          timesPerDay: times,
          concentrationMgPerMl: conc,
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
      appBar: AppBar(title: const Text('Calculadora de dosis')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ToolNumberField(controller: _weight, label: 'Peso', suffix: 'kg'),
          ToolNumberField(
              controller: _mgPerKg, label: 'Dosis por kg', suffix: 'mg/kg'),
          ToolNumberField(
              controller: _timesPerDay,
              label: 'Tomas por día',
              suffix: '/día',
              allowDecimal: false),
          ToolNumberField(
              controller: _concentration,
              label: 'Concentración (opcional)',
              suffix: 'mg/mL'),
          ToolCalcButton(onPressed: _calculate),
          if (_error != null) ToolErrorText(_error!),
          if (r != null)
            ToolResultCard(
              headline: '${r.dosePerAdministrationMg.toStringAsFixed(1)} mg '
                  'por toma',
              subline: 'Dosis diaria: '
                  '${r.dailyDoseMg.toStringAsFixed(1)} mg/día'
                  '${r.volumePerAdministrationMl != null ? '\nVolumen: ${r.volumePerAdministrationMl!.toStringAsFixed(1)} mL por toma' : ''}',
              breakdown: r.breakdown,
            ),
          const ToolDisclaimer(),
        ],
      ),
    );
  }
}
