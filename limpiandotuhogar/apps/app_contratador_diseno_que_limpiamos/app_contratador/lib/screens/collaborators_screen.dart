import 'package:flutter/material.dart';

import '../navigation/app_routes.dart';
import '../services/ciclo_api.dart';
import '../services/historial_api.dart';
import '../services/validaciones_contenido.dart';
import '../widgets/buttons.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/organic.dart';
import '../widgets/wave_background.dart';
import 'app_bottom_nav.dart';
import 'collaborator_profile_screen.dart';
import 'service_request_data.dart';

class Collaborator {
  const Collaborator({
    this.id,
    required this.nombre,
    this.fotoUrl,
    this.inicio,
    this.fin,
    this.dias,
    required this.especialidades,
    this.promedio,
    this.cantidadResenas = 0,
  });

  factory Collaborator.desdeApi(TrabajadorSeleccionable t) => Collaborator(
        id: t.id,
        nombre: t.nombre,
        fotoUrl: t.fotoCompleta,
        especialidades: t.especialidades,
        promedio: t.reputacion.promedio,
        cantidadResenas: t.reputacion.cantidad,
      );

  final int? id;
  final String nombre;
  final String? fotoUrl;
  final int? inicio;
  final int? fin;
  final String? dias;
  final List<String> especialidades;

  final double? promedio;
  final int cantidadResenas;

  bool get tieneHorario => inicio != null && fin != null;

  static String _hora(int h) {
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final periodo = h < 12 ? 'am' : 'pm';
    return '$h12:00$periodo';
  }

  String get horario => tieneHorario
      ? '${_hora(inicio!)}-${_hora(fin!)}'
      : 'Se confirma al solicitar';

  String get iniciales {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return partes.take(2).map((p) => p[0].toUpperCase()).join();
  }

  int get seed => nombre.codeUnits.fold<int>(0, (a, b) => a + b);
}

class CollaboratorsScreen extends StatefulWidget {
  const CollaboratorsScreen({super.key, required this.request});

  final ServiceRequestData request;

  @override
  State<CollaboratorsScreen> createState() => _CollaboratorsScreenState();
}

class _CollaboratorsScreenState extends State<CollaboratorsScreen> {
  static const List<String> filtros = ['Cualquier horario', 'Mañana', 'Tarde'];

  List<Collaborator>? colaboradores;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final cat = await Catalogo.obtener();
      final sid = cat.servicioId(widget.request.serviceTitle);
      debugPrint(
          'COLAB -> titulo="${widget.request.serviceTitle}" servicioId=$sid fecha=${widget.request.scheduledAt}');

      final lista = await HistorialApi.trabajadores(
          servicioId: sid, fecha: widget.request.scheduledAt);
      debugPrint(
          'COLAB -> llegaron ${lista.length}: ${lista.map((t) => '${t.id}:${t.nombre}').join(', ')}');

      if (mounted) {
        setState(
            () => colaboradores = lista.map(Collaborator.desdeApi).toList());
      }
    } catch (e) {
      debugPrint('COLAB -> ERROR $e');
      if (mounted) setState(() => _error = mensajeDeError(e));
    }
  }

  String filtro = filtros.first;

  bool get _hayHorarios =>
      (colaboradores ?? const []).any((c) => c.tieneHorario);

  List<Collaborator> get _visibles {
    final todos = colaboradores ?? const <Collaborator>[];
    switch (filtro) {
      case 'Mañana':
        return todos.where((c) => !c.tieneHorario || c.inicio! < 12).toList();
      case 'Tarde':
        return todos.where((c) => !c.tieneHorario || c.fin! > 12).toList();
      default:
        return todos;
    }
  }

  void _abrirPerfil(Collaborator c) {
    AppRoutes.push(
      context,
      CollaboratorProfileScreen(request: widget.request, collaborator: c),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _visibles;
    final pad = AppSpacing.screen(context);
    final req = widget.request;

    return Scaffold(
      extendBody: true,
      body: WaveBackground(
        headerHeight: 200,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              pad, 0, pad, AppBottomNav.reservedHeight(context)),
          children: [
            const StepHeader(
              title: 'Colaboradores',
              step: 3,
              subtitle: 'Elige a tu colaborador',
            ),
            if (req.date != null && req.time != null) ...[
              const SizedBox(height: 6),
              Text(
                'Para el ${req.dateText} a las ${req.timeText}',
                style: AppText.caption.copyWith(color: AppColors.ink),
              ),
            ],
            const SizedBox(height: 14),
            if (_hayHorarios) ...[
              ChoiceChips<String>(
                options: filtros,
                selected: filtro,
                labelOf: (f) => f,
                onSelected: (f) => setState(() => filtro = f),
              ),
              const SizedBox(height: 16),
            ],
            if (_error != null)
              NoticeBox.error(
                  message: _error!,
                  action:
                      AppLinkButton(label: 'Reintentar', onPressed: _cargar)),
            if (colaboradores == null && _error == null)
              const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator())),
            AnimatedSwitcher(
              duration: AppDurations.medium,
              child: Column(
                key: ValueKey(filtro),
                children: [
                  if (colaboradores != null && visibles.isEmpty)
                    const EmptyState(
                      icon: Icons.person_search_outlined,
                      title: 'No hay colaboradores disponibles',
                      message:
                          'Por ahora no hay colaboradores verificados. Puedes elegir la asignación automática.',
                    ),
                  for (var i = 0; i < visibles.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: FadeSlideIn(
                        delay: FadeSlideIn.stagger(i),
                        child: _CollaboratorCard(
                          collaborator: visibles[i],
                          onTap: () => _abrirPerfil(visibles[i]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }
}

class _CollaboratorCard extends StatelessWidget {
  const _CollaboratorCard({required this.collaborator, required this.onTap});

  final Collaborator collaborator;
  final VoidCallback onTap;

//FOTO DE PERFIL, SI NO HAY O FALLA SE MUESTRAN LAS INICIALES
  Widget _avatar(Collaborator c) {
    final iniciales = BlobAvatar(seed: c.seed, initials: c.iniciales, size: 60);
    final url = c.fotoUrl;
    if (url == null) return iniciales;
    return ClipOval(
      child: Image.network(
        url,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => iniciales,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = collaborator;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      child: Row(
        children: [
          _avatar(c),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading),
                const SizedBox(height: 4),
                EstrellasDeColaborador(
                    promedio: c.promedio, cantidad: c.cantidadResenas),
                if (c.tieneHorario) ...[
                  const SizedBox(height: 2),
                  Text('Horario: ${c.horario}',
                      style:
                          AppText.caption.copyWith(color: AppColors.inkSoft)),
                ],
                if (c.dias != null) ...[
                  const SizedBox(height: 6),
                  Pill(
                      label: c.dias!,
                      icon: Icons.event_available_outlined,
                      background: AppColors.mint,
                      foreground: AppColors.successFg,
                      dense: true),
                ] else if (c.especialidades.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(c.especialidades.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.primaryStrong, size: 28),
        ],
      ),
    );
  }
}

class EstrellasDeColaborador extends StatelessWidget {
  const EstrellasDeColaborador(
      {super.key,
      required this.promedio,
      required this.cantidad,
      this.size = 16});

  final double? promedio;
  final int cantidad;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = promedio;
    if (p == null) return Text('Sin calificaciones', style: AppText.caption);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BroomRating(value: p.round(), size: size),
        const SizedBox(width: 6),
        Text('${p.toStringAsFixed(1)} ($cantidad)',
            style: AppText.caption.copyWith(color: AppColors.ink)),
      ],
    );
  }
}
