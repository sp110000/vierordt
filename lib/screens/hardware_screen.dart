// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// lib/screens/hardware_screen.dart
//
// «Hardware y parámetros» (B3): contexto, caché KV, flash attention, hilos,
// lotes, GPU, mlock/mmap y muestreo, con un perfil GENERAL y otro por modelo
// (como LM Studio). Lo básico arriba; el resto en «Avanzado», plegado.
//
// Todo vacío = automático: un perfil sin tocar reproduce el comportamiento
// anterior a B3. Los ajustes de carga exigen recargar el modelo; el muestreo
// se aplica en la siguiente respuesta.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_colors.dart';
import '../services/hardware/ajustes_inferencia.dart';
import '../services/hardware/ajustes_store.dart';
import '../services/hardware/contexto_auto.dart';
import '../services/idioma/idioma.dart';
import '../services/model_manager.dart';

class HardwareScreen extends StatefulWidget {
  const HardwareScreen({super.key});

  @override
  State<HardwareScreen> createState() => _HardwareScreenState();
}

class _HardwareScreenState extends State<HardwareScreen> {
  final _store = AjustesStore.instance;
  final _manager = ModelManager.instance;

  /// Copia de trabajo del perfil, en su forma JSON (clave ausente = auto).
  Map<String, Object?> _j = {};
  final Map<String, TextEditingController> _campos = {};

  /// `true` = perfil del modelo cargado; `false` = general.
  bool _delModelo = false;
  bool _recargando = false;

  String? get _modelo => _manager.claveAjustes;

  static const _contextos = [2048, 4096, 8192, 16384, 32768];

  @override
  void initState() {
    super.initState();
    _delModelo = _modelo != null;
    _cargarPerfil();
  }

  @override
  void dispose() {
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _cargarPerfil() {
    final a = _delModelo && _modelo != null
        ? _store.delModelo(_modelo!)
        : _store.general;
    _j = Map.of(a.toJson());
    for (final e in _campos.entries) {
      e.value.text = _j[e.key]?.toString() ?? '';
    }
  }

  void _poner(String clave, Object? valor) => setState(() {
        if (valor == null) {
          _j.remove(clave);
        } else {
          _j[clave] = valor;
        }
      });

  AjustesInferencia get _ajustes =>
      AjustesInferencia.fromJson(Map<String, dynamic>.of(_j));

  Future<void> _guardar() async {
    final a = _ajustes;
    if (_delModelo && _modelo != null) {
      await _store.guardarModelo(_modelo!, a);
    } else {
      await _store.guardarGeneral(a);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.hwGuardado)));
    setState(() {});
  }

  Future<void> _restaurar() async {
    await _store.restaurar(_delModelo ? _modelo : null);
    setState(_cargarPerfil);
  }

  Future<void> _recargar() async {
    setState(() => _recargando = true);
    bool ok;
    try {
      ok = await _manager.recargarModelo();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _recargando = false);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? t.hwRecargado : t.hwNoRecargable)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.text,
        elevation: 0,
        title: Text(t.hwTitulo),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_modelo != null) _selectorPerfil(),
            if (_manager.recargaPendiente) _avisoRecarga(),
            _tarjeta(t.hwBasico, _basico()),
            const SizedBox(height: 12),
            _tarjeta(
              null,
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(t.hwAvanzado,
                      style: const TextStyle(
                          color: AppColors.text, fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: _avanzado(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _restaurar,
                    child: Text(t.hwRestaurar),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: AppColors.onOrange),
                    onPressed: _guardar,
                    child: Text(t.hwGuardar),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Secciones ──────────────────────────────────────────────────────────

  Widget _selectorPerfil() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SegmentedButton<bool>(
          segments: [
            ButtonSegment(
                value: true,
                label: Text(t.hwDelModelo(_modelo!),
                    overflow: TextOverflow.ellipsis)),
            ButtonSegment(value: false, label: Text(t.hwGeneral)),
          ],
          selected: {_delModelo},
          onSelectionChanged: (s) => setState(() {
            _delModelo = s.first;
            _cargarPerfil();
          }),
        ),
      );

  Widget _avisoRecarga() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warning),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(t.hwRecargaPendiente,
                  style: const TextStyle(color: AppColors.text, fontSize: 13)),
            ),
            const SizedBox(width: 8),
            _recargando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: _recargar, child: Text(t.hwRecargar)),
          ],
        ),
      );

  List<Widget> _basico() {
    final tipo = TipoKv.deNombre(_j['tipoK'] as String?);
    return [
      Text(t.hwContextoActual(_manager.contextSize),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      _desplegable<int>(
        t.hwContexto,
        _j['contexto'] as int?,
        [for (final c in _contextos) (c, '$c')],
        (v) => _poner('contexto', v),
        ayuda: t.hwContextoAyuda,
      ),
      _desplegable<TipoKv>(
        t.hwCacheKv,
        tipo,
        [for (final k in TipoKv.values) (k, k.name)],
        (v) => setState(() {
          // Lo básico fija K y V a la vez (lo habitual).
          if (v == null) {
            _j.remove('tipoK');
            _j.remove('tipoV');
          } else {
            _j['tipoK'] = v.name;
            _j['tipoV'] = v.name;
          }
        }),
        ayuda: t.hwCacheKvAyuda,
      ),
      _memoria(),
      const SizedBox(height: 8),
      _temperatura(),
      _numero(t.hwMaxTokens, 'maxTokens', entero: true),
      Text(t.hwMuestreoAyuda,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
    ];
  }

  List<Widget> _avanzado() => [
        _desplegable<bool>(t.hwFlash, _j['flashAttn'] as bool?,
            [(true, t.hwSi), (false, t.hwNo)], (v) => _poner('flashAttn', v)),
        _numero(t.hwHilos, 'hilos', entero: true),
        if (!kIsWeb) _numero(t.hwHilosPrefill, 'hilosPrefill', entero: true),
        _numero(t.hwLote, 'lote', entero: true),
        if (!kIsWeb) _numero(t.hwLoteFisico, 'loteFisico', entero: true),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t.hwNoWeb,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          )
        else ...[
          _numero(t.hwCapasGpu, 'capasGpu', entero: true, negativo: true),
          _numero(t.hwDispositivoGpu, 'dispositivoGpu', entero: true),
          _desplegable<bool>(t.hwMlock, _j['mlock'] as bool?,
              [(true, t.hwSi), (false, t.hwNo)], (v) => _poner('mlock', v)),
          _desplegable<bool>(t.hwMmap, _j['mmap'] as bool?,
              [(true, t.hwSi), (false, t.hwNo)], (v) => _poner('mmap', v)),
        ],
        const Divider(),
        _numero(t.hwTopK, 'topK', entero: true),
        _numero(t.hwTopP, 'topP'),
        _numero(t.hwMinP, 'minP'),
        _numero(t.hwRepeticion, 'repeticion'),
        _numero(t.hwPresencia, 'presencia', negativo: true),
        _numero(t.hwFrecuencia, 'frecuencia', negativo: true),
        _numero(t.hwSemilla, 'semilla', entero: true),
      ];

  /// Memoria estimada de la caché KV y aviso si no cabe (solo si el motor
  /// sabe leer la cabecera del modelo).
  Widget _memoria() {
    final perfil = _manager.perfilActivo;
    if (perfil == null || !perfil.valido) return const SizedBox.shrink();
    final ctx = (_j['contexto'] as int?) ?? _manager.contextSize;
    final tipo = TipoKv.deNombre(_j['tipoK'] as String?) ?? TipoKv.f16;
    final mb = memoriaKvMb(perfil, ctx, tipo, tipo);
    final dispositivo = _manager.deviceProfile;
    final cabe = dispositivo?.totalRamMb == null
        ? null
        : contextoQueCabe(
            plataforma: dispositivo!.platform,
            ramMb: dispositivo.totalRamMb!,
            perfil: perfil,
            tipoK: tipo,
            tipoV: tipo);
    final aviso = cabe != null && ctx > cabe;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        aviso ? '${t.hwMemoria(mb)} · ${t.hwMemoriaAviso}' : t.hwMemoria(mb),
        style: TextStyle(
            color: aviso ? AppColors.warning : AppColors.textMuted,
            fontSize: 12),
      ),
    );
  }

  Widget _temperatura() {
    final v = (_j['temperatura'] as num?)?.toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                  '${t.hwTemperatura}: '
                  '${v == null ? t.hwAuto : v.toStringAsFixed(2)}',
                  style: const TextStyle(color: AppColors.text, fontSize: 14)),
            ),
            if (v != null)
              TextButton(
                  onPressed: () => _poner('temperatura', null),
                  child: Text(t.hwAuto)),
          ],
        ),
        Slider(
          value: v ?? 0.3,
          min: 0,
          max: 2,
          divisions: 40,
          activeColor: v == null ? AppColors.muted : AppColors.teal,
          onChanged: (x) =>
              _poner('temperatura', double.parse(x.toStringAsFixed(2))),
        ),
        Text(t.hwTemperaturaAyuda,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }

  // ── Piezas ─────────────────────────────────────────────────────────────

  Widget _tarjeta(String? titulo, Object hijos) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (titulo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(titulo,
                    style: const TextStyle(
                        color: AppColors.text, fontWeight: FontWeight.w600)),
              ),
            if (hijos is List<Widget>) ...hijos else hijos as Widget,
          ],
        ),
      );

  /// Desplegable con «Automático» (null) como primera opción.
  Widget _desplegable<T>(String etiqueta, T? valor, List<(T, String)> opciones,
      ValueChanged<T?> alCambiar,
      {String? ayuda}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(etiqueta,
                    style:
                        const TextStyle(color: AppColors.text, fontSize: 14)),
              ),
              DropdownButton<T?>(
                value: valor,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem<T?>(value: null, child: Text(t.hwAuto)),
                  for (final (v, texto) in opciones)
                    DropdownMenuItem<T?>(value: v, child: Text(texto)),
                ],
                onChanged: alCambiar,
              ),
            ],
          ),
          if (ayuda != null)
            Text(ayuda,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }

  /// Campo numérico; vacío = automático.
  Widget _numero(String etiqueta, String clave,
      {bool entero = false, bool negativo = false}) {
    final c = _campos.putIfAbsent(
        clave, () => TextEditingController(text: _j[clave]?.toString() ?? ''));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TextField(
        controller: c,
        keyboardType:
            TextInputType.numberWithOptions(decimal: !entero, signed: negativo),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(
              '${negativo ? '-?' : ''}[0-9]*${entero ? '' : r'[.,]?[0-9]*'}')),
        ],
        decoration: InputDecoration(
          labelText: etiqueta,
          hintText: t.hwVacioAuto,
          isDense: true,
        ),
        onChanged: (texto) {
          final limpio = texto.trim().replaceAll(',', '.');
          if (limpio.isEmpty || limpio == '-') {
            _poner(clave, null);
            return;
          }
          final num? n =
              entero ? int.tryParse(limpio) : double.tryParse(limpio);
          _poner(clave, n);
        },
      ),
    );
  }
}
