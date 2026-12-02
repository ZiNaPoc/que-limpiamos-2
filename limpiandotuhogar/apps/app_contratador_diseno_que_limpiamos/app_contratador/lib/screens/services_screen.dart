import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../navigation/app_routes.dart';
import '../services/validaciones_contenido.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/wave_background.dart';
import 'app_bottom_nav.dart';
import 'service_details_screen.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  List<CleaningService>? _services;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final lista = await ServiceCatalog.cargar();
      if (mounted) setState(() => _services = lista);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    }
  }

  void _abrirServicio(CleaningService service) {
    AppRoutes.push(context, ServiceDetailsScreen.fromService(service));
  }

  @override
  Widget build(BuildContext context) {
    final pad = AppSpacing.screen(context);
    final cargando = _services == null && _error == null;
    final lista = _services ??
        (_error != null ? ServiceCatalog.services : const <CleaningService>[]);

    return Scaffold(
      extendBody: true,
      body: WaveBackground(
        headerHeight: 210,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              pad,
              MediaQuery.paddingOf(context).top + 16,
              pad,
              AppBottomNav.reservedHeight(context)),
          children: [
            const TabHeader(
              title: 'Servicios',
              subtitle: 'Elige el tipo de limpieza que necesitas.',
            ),
            const SizedBox(height: 18),
            const _HowItWorks(),
            const SizedBox(height: 18),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: NoticeBox.error(
                  message: _error!,
                  action:
                      AppLinkButton(label: 'Reintentar', onPressed: _cargar),
                ),
              ),
            if (cargando)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_services != null && lista.isEmpty)
              const EmptyState(
                icon: Icons.cleaning_services_outlined,
                title: 'No hay servicios disponibles',
                message: 'Vuelve a intentarlo en unos minutos.',
              ),
            for (var i = 0; i < lista.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: FadeSlideIn(
                  delay: FadeSlideIn.stagger(i),
                  child: ServiceTile(
                    service: lista[i],
                    onTap: () => _abrirServicio(lista[i]),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.home_work_outlined, 'Tu espacio'),
      (Icons.event_outlined, 'Fecha y hora'),
      (Icons.person_search_outlined, 'Colaborador'),
      (Icons.receipt_long_outlined, 'Cotización'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.fade(Colors.white, 0.75),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        color: AppColors.ice, shape: BoxShape.circle),
                    child: Icon(steps[i].$1,
                        size: 18, color: AppColors.primaryStrong),
                  ),
                  const SizedBox(height: 4),
                  Text('${i + 1}. ${steps[i].$2}',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: AppText.caption
                          .copyWith(fontSize: 10.5, color: AppColors.inkSoft)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}