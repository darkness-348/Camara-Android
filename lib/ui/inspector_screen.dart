import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../mvi/inspector_controller.dart';
import '../mvi/inspector_intent.dart';
import '../mvi/inspector_state.dart';

class InspectorScreen extends StatefulWidget {
  final InspectorController? controller;

  const InspectorScreen({super.key, this.controller});

  @override
  State<InspectorScreen> createState() => _InspectorScreenState();
}

class _InspectorScreenState extends State<InspectorScreen>
    with WidgetsBindingObserver {
  late final InspectorController _controller;
  late final bool _esPropietarioController;
  late final TextEditingController _loteCtrl;
  late final TextEditingController _observacionCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _esPropietarioController = widget.controller == null;
    _controller = widget.controller ?? InspectorController();
    _loteCtrl = TextEditingController(text: _controller.value.loteCampo);
    _observacionCtrl = TextEditingController(
      text: _controller.value.observacionCampo,
    );
    _controller.dispatch(const VerificarEstadoPermisosIntent());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.dispatch(const VerificarEstadoPermisosIntent());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loteCtrl.dispose();
    _observacionCtrl.dispose();
    if (_esPropietarioController) {
      _controller.dispose();
    }
    super.dispose();
  }

  String _formatearDuracion(int segundos) {
    final min = (segundos ~/ 60).toString().padLeft(2, '0');
    final seg = (segundos % 60).toString().padLeft(2, '0');
    return '$min:$seg';
  }

  String _extraerNombreArchivo(String ruta) {
    final partes = ruta.split(RegExp(r'[/\\]'));
    return partes.isEmpty ? ruta : partes.last;
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return ValueListenableBuilder<InspectorState>(
      valueListenable: _controller,
      builder: (context, state, _) {
        if (_observacionCtrl.text != state.observacionCampo) {
          _observacionCtrl.value = TextEditingValue(
            text: state.observacionCampo,
            selection: TextSelection.collapsed(
              offset: state.observacionCampo.length,
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AgroCampo Inspector',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                Text(
                  'Bitácora AgroTech • Tarija (MVI)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                ),
              ],
            ),
            backgroundColor: esquema.primary,
            foregroundColor: esquema.onPrimary,
            actions: [
              IconButton(
                key: const Key('btn_limpiar_reporte'),
                tooltip: 'Limpiar reporte de campo',
                icon: const Icon(Icons.cleaning_services_outlined),
                onPressed: () =>
                    _controller.dispatch(const LimpiarReporteIntent()),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _PanelPermisos(
                  state: state,
                  onSolicitarPermisos: () => _controller.dispatch(
                    const VerificarYSolicitarPermisosIntent(),
                  ),
                  onAbrirAjustes: () => _controller.dispatch(
                    const AbrirAjustesSistemaIntent(),
                  ),
                ),
                if (state.mensajeError != null) ...[
                  const SizedBox(height: 12),
                  _BannerErrorMvi(
                    mensaje: state.mensajeError!,
                    onCerrar: () => _controller.dispatch(
                      const DescartarMensajeErrorIntent(),
                    ),
                  ),
                ] else if (state.mensajeInfo != null) ...[
                  const SizedBox(height: 12),
                  _BannerInfoMvi(mensaje: state.mensajeInfo!),
                ],
                const SizedBox(height: 14),
                _TarjetaContextoAgroTech(
                  state: state,
                  loteCtrl: _loteCtrl,
                  observacionCtrl: _observacionCtrl,
                  onCambioLote: (valor) =>
                      _controller.dispatch(ActualizarLoteIntent(valor)),
                  onSeleccionHallazgo: (hallazgo) => _controller.dispatch(
                    ActualizarTipoHallazgoIntent(hallazgo),
                  ),
                  onCambioObservacion: (texto) =>
                      _controller.dispatch(ActualizarObservacionIntent(texto)),
                ),
                const SizedBox(height: 14),
                _ModuloCamara(
                  rutaFoto: state.rutaFoto,
                  permisoCamara: state.permisoCamara,
                  nombreArchivo: state.rutaFoto == null
                      ? null
                      : _extraerNombreArchivo(state.rutaFoto!),
                  onCapturarFoto: () =>
                      _controller.dispatch(const CapturarFotoCampoIntent()),
                ),
                const SizedBox(height: 14),
                _ModuloMicrofono(
                  state: state,
                  duracionFormateada: _formatearDuracion(
                    state.segundosGrabacion,
                  ),
                  nombreAudio: state.rutaAudio == null
                      ? null
                      : _extraerNombreArchivo(state.rutaAudio!),
                  onIniciarGrabacion: () =>
                      _controller.dispatch(const IniciarGrabacionVozIntent()),
                  onDetenerGrabacion: () =>
                      _controller.dispatch(const DetenerGrabacionVozIntent()),
                  onReproducirAudio: () =>
                      _controller.dispatch(const ReproducirAudioIntent()),
                  onDetenerReproduccion: () => _controller.dispatch(
                    const DetenerReproduccionAudioIntent(),
                  ),
                ),
                const SizedBox(height: 16),
                _ResumenBitacoraCard(state: state),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PanelPermisos extends StatelessWidget {
  final InspectorState state;
  final VoidCallback onSolicitarPermisos;
  final VoidCallback onAbrirAjustes;

  const _PanelPermisos({
    required this.state,
    required this.onSolicitarPermisos,
    required this.onAbrirAjustes,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      key: const Key('panel_estado_permisos'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.verified_user_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Estado de Permisos Android',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SemaforoPermisoChip(
                    key: const Key('chip_permiso_camara'),
                    etiqueta: 'Cámara',
                    icono: Icons.photo_camera_outlined,
                    estado: state.permisoCamara,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SemaforoPermisoChip(
                    key: const Key('chip_permiso_microfono'),
                    etiqueta: 'Micrófono',
                    icono: Icons.mic_none_rounded,
                    estado: state.permisoMicrofono,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('btn_solicitar_permisos'),
                  onPressed: onSolicitarPermisos,
                  icon: const Icon(Icons.security_rounded),
                  label: const Text('Solicitar Permisos'),
                ),
                if (state.tienePermisoDenegadoPermanente)
                  OutlinedButton.icon(
                    key: const Key('btn_ir_ajustes_sistema'),
                    onPressed: onAbrirAjustes,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFB91C1C)),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Ir a Ajustes del Teléfono'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SemaforoPermisoChip extends StatelessWidget {
  final String etiqueta;
  final IconData icono;
  final EstadoPermiso estado;

  const _SemaforoPermisoChip({
    super.key,
    required this.etiqueta,
    required this.icono,
    required this.estado,
  });

  @override
  Widget build(BuildContext context) {
    final (Color fondo, Color borde, Color texto, String descripcion) =
        switch (estado) {
          EstadoPermiso.concedido => (
            const Color(0xFFECFDF5),
            const Color(0xFF16A34A),
            const Color(0xFF166534),
            'Concedido',
          ),
          EstadoPermiso.denegado => (
            const Color(0xFFFFFBEB),
            const Color(0xFFD97706),
            const Color(0xFF92400E),
            'Denegado',
          ),
          EstadoPermiso.denegadoPermanente => (
            const Color(0xFFFEF2F2),
            const Color(0xFFDC2626),
            const Color(0xFF991B1B),
            'Bloqueado',
          ),
          EstadoPermiso.desconocido => (
            const Color(0xFFF3F4F6),
            const Color(0xFF9CA3AF),
            const Color(0xFF374151),
            'Sin verificar',
          ),
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borde),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: borde, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Icon(icono, size: 18, color: texto),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: texto,
                  ),
                ),
                Text(
                  descripcion,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: texto,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerErrorMvi extends StatelessWidget {
  final String mensaje;
  final VoidCallback onCerrar;

  const _BannerErrorMvi({required this.mensaje, required this.onCerrar});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('banner_error_mvi'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDC2626)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFB91C1C)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(
                color: Color(0xFF7F1D1D),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onCerrar,
            icon: const Icon(Icons.close, size: 18, color: Color(0xFF7F1D1D)),
          ),
        ],
      ),
    );
  }
}

class _BannerInfoMvi extends StatelessWidget {
  final String mensaje;

  const _BannerInfoMvi({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('banner_info_mvi'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF22C55E)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF15803D)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensaje,
              style: const TextStyle(
                color: Color(0xFF166534),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaContextoAgroTech extends StatelessWidget {
  final InspectorState state;
  final TextEditingController loteCtrl;
  final TextEditingController observacionCtrl;
  final ValueChanged<String> onCambioLote;
  final ValueChanged<String> onSeleccionHallazgo;
  final ValueChanged<String> onCambioObservacion;

  const _TarjetaContextoAgroTech({
    required this.state,
    required this.loteCtrl,
    required this.observacionCtrl,
    required this.onCambioLote,
    required this.onSeleccionHallazgo,
    required this.onCambioObservacion,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.eco_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Contexto de Inspección AgroTech',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('campo_lote_agrotech'),
              controller: loteCtrl,
              decoration: const InputDecoration(
                labelText: 'Cultivo / Lote en Tarija',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: onCambioLote,
            ),
            const SizedBox(height: 12),
            Text(
              'Tipo de hallazgo en campo:',
              style: tema.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: InspectorState.tiposHallazgoDisponibles
                  .map(
                    (tipo) => ChoiceChip(
                      label: Text(tipo),
                      selected: state.tipoHallazgo == tipo,
                      onSelected: (_) => onSeleccionHallazgo(tipo),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('campo_observacion_campo'),
              controller: observacionCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observación breve (opcional)',
                hintText:
                    'Ej. Uva Moscatel con indicios de oídio en sector norte...',
                prefixIcon: Icon(Icons.edit_note_rounded),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: onCambioObservacion,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuloCamara extends StatelessWidget {
  final String? rutaFoto;
  final EstadoPermiso permisoCamara;
  final String? nombreArchivo;
  final VoidCallback onCapturarFoto;

  const _ModuloCamara({
    required this.rutaFoto,
    required this.permisoCamara,
    required this.nombreArchivo,
    required this.onCapturarFoto,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.camera_alt_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Evidencia Fotográfica (Cámara Nativa)',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('btn_tomar_foto'),
              onPressed: onCapturarFoto,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(
                rutaFoto == null
                    ? 'Tomar Foto de Evidencia'
                    : 'Tomar Nueva Foto de Evidencia',
              ),
            ),
            const SizedBox(height: 12),
            if (rutaFoto != null) ...[
              ClipRRect(
                key: const Key('vista_previa_foto'),
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.file(
                    File(rutaFoto!),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFE5E7EB),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.image_outlined, size: 36),
                          const SizedBox(height: 6),
                          Text(
                            'Archivo registrado: ${nombreArchivo ?? rutaFoto}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Archivo: ${nombreArchivo ?? rutaFoto}',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 22,
                ),
                decoration: BoxDecoration(
                  color: tema.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tema.colorScheme.outlineVariant),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.photo_camera_back_outlined,
                      size: 34,
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      permisoCamara == EstadoPermiso.concedido
                          ? 'Aún no capturaste fotografía del hallazgo.'
                          : 'Se solicitará permiso de cámara antes de abrir el sensor.',
                      textAlign: TextAlign.center,
                      style: tema.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModuloMicrofono extends StatelessWidget {
  final InspectorState state;
  final String duracionFormateada;
  final String? nombreAudio;
  final VoidCallback onIniciarGrabacion;
  final VoidCallback onDetenerGrabacion;
  final VoidCallback onReproducirAudio;
  final VoidCallback onDetenerReproduccion;

  const _ModuloMicrofono({
    required this.state,
    required this.duracionFormateada,
    required this.nombreAudio,
    required this.onIniciarGrabacion,
    required this.onDetenerGrabacion,
    required this.onReproducirAudio,
    required this.onDetenerReproduccion,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.mic_rounded, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nota de Voz Técnica (Micrófono)',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.grabandoAudio) ...[
              Container(
                key: const Key('indicador_grabando_activo'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFEF4444)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.fiber_manual_record,
                      color: Color(0xFFDC2626),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'GRABANDO AUDIO EN CAMPO • $duracionFormateada',
                        style: const TextStyle(
                          color: Color(0xFF991B1B),
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              key: const Key('btn_grabar_detener_audio'),
              style: state.grabandoAudio
                  ? FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB91C1C),
                      foregroundColor: Colors.white,
                    )
                  : null,
              onPressed: state.grabandoAudio
                  ? onDetenerGrabacion
                  : onIniciarGrabacion,
              icon: Icon(
                state.grabandoAudio ? Icons.stop_rounded : Icons.mic_rounded,
              ),
              label: Text(
                state.grabandoAudio
                    ? 'Detener Grabación'
                    : 'Grabar Nota de Voz',
              ),
            ),
            if (state.rutaAudio != null) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('tarjeta_audio_guardado'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.audio_file_outlined,
                          color: Color(0xFF15803D),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            nombreAudio ?? state.rutaAudio!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('btn_reproducir_audio'),
                      onPressed: state.reproduciendoAudio
                          ? onDetenerReproduccion
                          : onReproducirAudio,
                      icon: Icon(
                        state.reproduciendoAudio
                            ? Icons.stop_circle_outlined
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        state.reproduciendoAudio
                            ? 'Detener Reproducción'
                            : 'Reproducir Nota',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResumenBitacoraCard extends StatelessWidget {
  final InspectorState state;

  const _ResumenBitacoraCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumen de Bitácora Local',
              style: tema.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text('Lote: ${state.loteCampo}', style: tema.textTheme.bodySmall),
            Text(
              'Hallazgo: ${state.tipoHallazgo}',
              style: tema.textTheme.bodySmall,
            ),
            Text(
              'Evidencia foto: ${state.rutaFoto != null ? "Capturada" : "Pendiente"} • '
              'Nota de voz: ${state.rutaAudio != null ? "Guardada (.m4a)" : "Pendiente"}',
              style: tema.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: state.tieneEvidenciaCompleta
                    ? const Color(0xFF166534)
                    : tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
