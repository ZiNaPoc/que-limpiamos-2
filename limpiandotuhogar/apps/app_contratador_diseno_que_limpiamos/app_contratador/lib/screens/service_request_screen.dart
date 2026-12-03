import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/service_catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/app_modals.dart';
import '../widgets/flow_widgets.dart';
import '../widgets/wave_background.dart';
import '../widgets/schedule_dialog.dart';
import 'service_request_data.dart';

/// Paso 2: áreas, servicios extra, fotografías y notas.
class ServiceRequestScreen extends StatefulWidget {
  const ServiceRequestScreen({
    super.key,
    required this.serviceTitle,
    required this.price,
    required this.image,
    required this.basePrice,
    this.property = const PropertyData(),
  });

  final String serviceTitle;
  final String price;
  final String image;
  final int basePrice;

  /// Datos del inmueble y dirección capturados anteriormente.
  final PropertyData property;

  @override
  State<ServiceRequestScreen> createState() => _ServiceRequestScreenState();
}

class _ServiceRequestScreenState extends State<ServiceRequestScreen> {
  static const List<String> areas = [
    'Cocina',
    'Sala',
    'Recámaras',
    'Baños',
    'Patio',
    'Áreas comunes',
  ];

  static const Map<String, int> extras = {
    'Limpieza de ventanas': 300,
    'Limpieza de estufa': 300,
    'Limpieza de refrigerador': 200,
    'Limpieza de alacena': 180,
    'Limpieza de cajonera': 150,
  };

  static const int _maxPhotos = 5;

  final Set<String> areasSel = {};
  final Set<String> extrasSel = {};

  final TextEditingController notasController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  final List<XFile> _photos = [];

  bool _pickingPhotos = false;

  @override
  void dispose() {
    notasController.dispose();
    super.dispose();
  }

  bool get _todaLaCasa => areasSel.length == areas.length;

  // ─────────────────────────────────────────────
  // ÁREAS
  // ─────────────────────────────────────────────

  void _toggleArea(String area) {
    setState(() {
      if (areasSel.contains(area)) {
        areasSel.remove(area);
      } else {
        areasSel.add(area);
      }
    });
  }

  void _toggleTodaLaCasa() {
    setState(() {
      if (_todaLaCasa) {
        areasSel.clear();
      } else {
        areasSel.addAll(areas);
      }
    });
  }

  // ─────────────────────────────────────────────
  // SERVICIOS EXTRA
  // ─────────────────────────────────────────────

  void _toggleExtra(String extra) {
    setState(() {
      if (extrasSel.contains(extra)) {
        extrasSel.remove(extra);
      } else {
        extrasSel.add(extra);
      }
    });
  }

  // ─────────────────────────────────────────────
  // FOTOGRAFÍAS DEL DOMICILIO
  // ─────────────────────────────────────────────

  Future<void> _pickPhotos() async {
    if (_pickingPhotos) return;

    final remaining = _maxPhotos - _photos.length;

    if (remaining <= 0) {
      showToast(
        context,
        'Puedes adjuntar máximo $_maxPhotos fotografías.',
        error: true,
      );
      return;
    }

    setState(() => _pickingPhotos = true);

    try {
      final images = await _imagePicker.pickMultiImage(
        imageQuality: 82,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (!mounted || images.isEmpty) return;

      final disponibles = images
          .where(
            (image) => !_photos.any((photo) => photo.path == image.path),
          )
          .toList();

      final nuevas = disponibles.take(remaining).toList();

      setState(() {
        _photos.addAll(nuevas);
      });

      if (disponibles.length > remaining) {
        showToast(
          context,
          'Solo puedes adjuntar $_maxPhotos fotografías.',
        );
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          'No se pudieron seleccionar las fotografías.',
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _pickingPhotos = false);
      }
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });

    showToast(context, 'Fotografía eliminada.');
  }

  Widget _photoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fotografías de tu domicilio',
          style: AppText.heading,
        ),
        const SizedBox(height: 5),
        Text(
          'Comparte imágenes de los espacios que deseas limpiar '
          'para que el colaborador conozca mejor el trabajo.',
          style: AppText.caption,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            // Fotografías seleccionadas.
            for (int i = 0; i < _photos.length; i++)
              SizedBox(
                width: 92,
                height: 92,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(_photos[i].path),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              size: 30,
                            ),
                          );
                        },
                      ),

                      // Botón para eliminar.
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _removePhoto(i),
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Botón para agregar fotografías.
            if (_photos.length < _maxPhotos)
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _pickingPhotos ? null : _pickPhotos,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.grey.shade400,
                        width: 1.2,
                      ),
                    ),
                    child: Center(
                      child: _pickingPhotos
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 27,
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Agregar',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 16,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                '${_photos.length}/$_maxPhotos fotografías seleccionadas',
                style: AppText.caption,
              ),
            ),
            if (_photos.isNotEmpty)
              GestureDetector(
                onTap: () {
                  setState(() => _photos.clear());
                  showToast(context, 'Fotografías eliminadas.');
                },
                child: Text(
                  'Quitar todas',
                  style: AppText.caption.copyWith(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // PRECIO ESTIMADO
  // ─────────────────────────────────────────────

  /// Precio base del servicio + servicios extra.
  /// Las áreas no modifican el precio.
  /// El precio definitivo lo establece el servidor.

  int get _extrasTotal => extrasSel.fold<int>(
        0,
        (suma, e) => suma + (extras[e] ?? 0),
      );

  int get _precioMin => widget.basePrice + _extrasTotal;

  int get _precioMax => _precioMin;

  // ─────────────────────────────────────────────
  // ENVIAR SOLICITUD
  // ─────────────────────────────────────────────

  void _enviar() {
    if (areasSel.isEmpty) {
      showToast(
        context,
        'Elige al menos un área para limpiar.',
        error: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();

    final request = ServiceRequestData(
      serviceTitle: widget.serviceTitle,
      areas: areas.where(areasSel.contains).toList(),
      extras: extras.keys.where(extrasSel.contains).toList(),
      notes: notasController.text.trim(),
      priceMin: _precioMin,
      priceMax: _precioMax,
      extrasTotal: _extrasTotal,
      property: widget.property,

      // Se conservan las rutas de las fotografías.
      photoPaths: _photos.map((photo) => photo.path).toList(),
    );

    showAppDialog<void>(
      context,
      builder: (_) => ScheduleDialog(
        serviceTitle: widget.serviceTitle,
        price: widget.price,
        image: widget.image,
        request: request,
      ),
    );
  }

  // ─────────────────────────────────────────────
  // INTERFAZ
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final pad = AppSpacing.screen(context);

    return Scaffold(
      body: WaveBackground(
        headerHeight: 190,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  0,
                  pad,
                  24,
                ),
                children: [
                  StepHeader(
                    title: widget.serviceTitle,
                    step: 2,
                    subtitle: 'Áreas y servicios extra',
                  ),

                  const SizedBox(height: 22),

                  // ÁREAS.
                  Text(
                    '¿Qué áreas deseas limpiar?',
                    style: AppText.heading,
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final area in areas)
                        SelectChip(
                          label: area,
                          selected: areasSel.contains(area),
                          onTap: () => _toggleArea(area),
                        ),
                      SelectChip(
                        label: 'Toda la casa',
                        selected: _todaLaCasa,
                        icon: Icons.home_rounded,
                        onTap: _toggleTodaLaCasa,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // SERVICIOS EXTRA.
                  Text(
                    '¿Desea un servicio extra?',
                    style: AppText.heading,
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final extra in extras.keys)
                        SelectChip(
                          label: '$extra ${money(extras[extra]!)}',
                          selected: extrasSel.contains(extra),
                          accent: true,
                          onTap: () => _toggleExtra(extra),
                        ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // FOTOGRAFÍAS DEL DOMICILIO.
                  _photoSection(),

                  const SizedBox(height: 24),

                  // NOTAS.
                  Text(
                    '¿Hay algo que debemos saber?',
                    style: AppText.heading,
                  ),

                  const SizedBox(height: 10),

                  FlowTextArea(
                    controller: notasController,
                    hint: 'Mascotas, acceso al domicilio, productos '
                        'de limpieza que prefieres...',
                    minLines: 4,
                    maxLines: 6,
                  ),
                ],
              ),
            ),

            // BARRA DE PRECIO.
            PriceBar(
              min: _precioMin,
              max: _precioMax,
              actionLabel: 'Enviar solicitud',
              onAction: _enviar,
            ),
          ],
        ),
      ),
    );
  }
}
