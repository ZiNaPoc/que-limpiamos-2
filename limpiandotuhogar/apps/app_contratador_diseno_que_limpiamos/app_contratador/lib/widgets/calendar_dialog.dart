import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
/// Calendario con tarjeta oscura, flechas para cambiar de mes y día elegido en círculo.
class CalendarioDialog extends StatefulWidget {
  const CalendarioDialog({
    required this.inicial,
    required this.primero,
    required this.ultimo,
  });

  final DateTime? inicial;
  final DateTime primero;
  final DateTime ultimo;

  @override
  State<CalendarioDialog> createState() => _CalendarioDialogState();
}

class _CalendarioDialogState extends State<CalendarioDialog> {
  static const List<String> _meses = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];
  static const List<String> _semana = ['Do', 'Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sa'];

  late DateTime _mes; // siempre el día 1 del mes que se muestra
  DateTime? _sel;

  DateTime get _primero =>
      DateTime(widget.primero.year, widget.primero.month, widget.primero.day);
  DateTime get _ultimo =>
      DateTime(widget.ultimo.year, widget.ultimo.month, widget.ultimo.day);

  @override
  void initState() {
    super.initState();
    _sel = widget.inicial;
    final base = widget.inicial ?? _primero;
    _mes = DateTime(base.year, base.month);
  }

  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _habilitado(DateTime d) => !d.isBefore(_primero) && !d.isAfter(_ultimo);

  bool get _hayAnterior =>
      _mes.isAfter(DateTime(_primero.year, _primero.month));
  bool get _haySiguiente =>
      _mes.isBefore(DateTime(_ultimo.year, _ultimo.month));

  void _cambiarMes(int delta) =>
      setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  Widget _flecha(IconData icon, bool activa, VoidCallback onTap) {
    return IconButton(
      onPressed: activa ? onTap : null,
      icon: Icon(icon, color: activa ? Colors.white : Colors.white24),
    );
  }

  Widget _celda(DateTime? d) {
    if (d == null) return const Expanded(child: SizedBox(height: 42));

    final seleccionado = _sel != null && _mismoDia(d, _sel!);
    final esHoy = _mismoDia(d, DateTime.now());
    final activo = _habilitado(d);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: activo ? () => setState(() => _sel = d) : null,
        child: SizedBox(
          height: 42,
          child: Center(
            child: AnimatedContainer(
              duration: AppDurations.fast,
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: seleccionado ? AppColors.mint : Colors.transparent,
                border: (!seleccionado && esHoy)
                    ? Border.all(color: AppColors.mint, width: 1.2)
                    : null,
              ),
              child: Text(
                '${d.day}',
                style: AppText.label.copyWith(
                  color: seleccionado
                      ? AppColors.ink
                      : activo
                          ? Colors.white
                          : Colors.white30,
                  fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cuadricula() {
    final offset = DateTime(_mes.year, _mes.month, 1).weekday % 7; // domingo = 0
    final dias = DateTime(_mes.year, _mes.month + 1, 0).day;

    final celdas = <DateTime?>[
      for (var i = 0; i < offset; i++) null,
      for (var d = 1; d <= dias; d++) DateTime(_mes.year, _mes.month, d),
    ];
    while (celdas.length % 7 != 0) {
      celdas.add(null);
    }

    return Column(
      key: ValueKey('${_mes.year}-${_mes.month}'),
      children: [
        for (var r = 0; r < celdas.length; r += 7)
          Row(children: [for (final c in celdas.sublist(r, r + 7)) _celda(c)]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
        decoration: BoxDecoration(
          color: AppColors.primaryStrong,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mes y flechas
            Row(
              children: [
                _flecha(Icons.chevron_left_rounded, _hayAnterior,
                    () => _cambiarMes(-1)),
                Expanded(
                  child: Text(
                    '${_meses[_mes.month - 1]} ${_mes.year}',
                    textAlign: TextAlign.center,
                    style: AppText.heading.copyWith(color: Colors.white),
                  ),
                ),
                _flecha(Icons.chevron_right_rounded, _haySiguiente,
                    () => _cambiarMes(1)),
              ],
            ),
            const SizedBox(height: 6),

            // Días de la semana
            Row(
              children: [
                for (final s in _semana)
                  Expanded(
                    child: Center(
                      child: Text(
                        s,
                        style: AppText.label.copyWith(color: AppColors.frost),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),

            // Días
            AnimatedSize(
              duration: AppDurations.medium,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: AppDurations.fast,
                child: _cuadricula(),
              ),
            ),
            const SizedBox(height: 14),

            // Botón
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed:
                    _sel == null ? null : () => Navigator.of(context).pop(_sel),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mint,
                  disabledBackgroundColor: Colors.white24,
                  foregroundColor: AppColors.ink,
                  shape: const StadiumBorder(),
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text('Confirmar',
                    style: AppText.label.copyWith(color: AppColors.ink)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<DateTime?> showCalendarDialog(
  BuildContext context, {
  DateTime? inicial,
  DateTime? primero,
  DateTime? ultimo,
}) {
  final hoy = DateTime.now();
  return showDialog<DateTime>(
    context: context,
    builder: (_) => CalendarioDialog(
      inicial: inicial,
      primero: primero ?? hoy,
      ultimo: ultimo ?? hoy.add(const Duration(days: 365)),
    ),
  );
}