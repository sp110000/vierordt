// lib/screens/tools/tool_ui.dart
//
// Piezas de UI compartidas por las pantallas de herramientas clínicas. Solo
// presentación: no contienen fórmulas (que viven en services/clinical_tools).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app_colors.dart';

/// Campo numérico estilizado.
class ToolNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final bool allowDecimal;

  const ToolNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.allowDecimal = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
              allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]')),
        ],
        style: const TextStyle(color: AppColors.text),
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          labelStyle: const TextStyle(color: AppColors.textMuted),
          suffixStyle: const TextStyle(color: AppColors.textMuted),
          filled: true,
          fillColor: AppColors.surface2,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Desplegable de valores enteros con descripción (p. ej. componentes GCS).
class ToolIntDropdown extends StatelessWidget {
  final String label;
  final int value;
  final Map<int, String> options;
  final ValueChanged<int> onChanged;

  const ToolIntDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textMuted),
          filled: true,
          fillColor: AppColors.surface2,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            isExpanded: true,
            dropdownColor: AppColors.surface2,
            style: const TextStyle(color: AppColors.text, fontSize: 14),
            items: options.entries
                .map((e) => DropdownMenuItem<int>(
                      value: e.key,
                      child: Text('${e.key} · ${e.value}',
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}

/// Fila con interruptor booleano.
class ToolSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const ToolSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(label,
          style: const TextStyle(color: AppColors.text, fontSize: 14)),
      value: value,
      onChanged: onChanged,
      // Sin color explícito: usa el `primary` (teal) del tema. Evita el API
      // `activeColor`/`activeThumbColor` y cualquier riesgo de compatibilidad.
      contentPadding: EdgeInsets.zero,
    );
  }
}

/// Botón "Calcular" a ancho completo.
class ToolCalcButton extends StatelessWidget {
  final VoidCallback onPressed;
  const ToolCalcButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
        child: const Text('Calcular',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

/// Texto de error de validación.
class ToolErrorText extends StatelessWidget {
  final String message;
  const ToolErrorText(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(message,
          style: const TextStyle(color: AppColors.danger, fontSize: 12)),
    );
  }
}

/// Tarjeta de resultado con desglose del cálculo.
class ToolResultCard extends StatelessWidget {
  final String headline;
  final String? subline;
  final List<String> breakdown;
  final Color? accent;

  const ToolResultCard({
    super.key,
    required this.headline,
    this.subline,
    this.breakdown = const [],
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.teal;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline,
              style: TextStyle(
                  color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          if (subline != null) ...[
            const SizedBox(height: 4),
            Text(subline!,
                style: const TextStyle(color: AppColors.text, fontSize: 14)),
          ],
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...breakdown.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $b',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                )),
          ],
        ],
      ),
    );
  }
}

/// Aviso clínico común (la responsabilidad final es del profesional).
class ToolDisclaimer extends StatelessWidget {
  const ToolDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textMuted),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Herramienta de apoyo. Verifique siempre con su criterio clínico y '
              'las guías locales. La responsabilidad final es del profesional.',
              style: TextStyle(
                  color: AppColors.textMuted, fontSize: 11, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
