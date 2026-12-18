import 'dart:async';

import 'package:flutter/foundation.dart';

import 'hardware_gateway.dart';
import 'inspector_intent.dart';
import 'inspector_state.dart';

class InspectorController extends ValueNotifier<InspectorState> {
  final InspectorHardwareGateway _hardware;
  Timer? _temporizadorGrabacion;
  String? _rutaAudioEnCurso;
  bool _desechado = false;

  InspectorController({InspectorHardwareGateway? hardware})
    : _hardware = hardware ?? AndroidInspectorHardwareGateway(),
      super(const InspectorState());

  void _emitir(InspectorState nuevoEstado) {
    if (_desechado) return;
    value = nuevoEstado;
  }

  Future<void> dispatch(InspectorIntent intent) async {
    switch (intent) {
      case VerificarEstadoPermisosIntent():
        await _verificarEstadoPermisos();
      case VerificarYSolicitarPermisosIntent():
        await _verificarYSolicitarPermisos();
      case AbrirAjustesSistemaIntent():
        await _abrirAjustesSistema();
      case CapturarFotoCampoIntent():
        await _capturarFotoCampo();
      case IniciarGrabacionVozIntent():
        await _iniciarGrabacionVoz();
      case DetenerGrabacionVozIntent():
        await _detenerGrabacionVoz();
      case ReproducirAudioIntent():
        await _reproducirAudio();
      case DetenerReproduccionAudioIntent():
        await _detenerReproduccionAudio();
      case ActualizarLoteIntent(:final lote):
        _emitir(value.copyWith(loteCampo: lote, limpiarError: true));
      case ActualizarTipoHallazgoIntent(:final tipoHallazgo):
        _emitir(value.copyWith(tipoHallazgo: tipoHallazgo, limpiarError: true));
      case ActualizarObservacionIntent(:final texto):
        _emitir(value.copyWith(observacionCampo: texto, limpiarError: true));
      case DescartarMensajeErrorIntent():
        _emitir(value.copyWith(limpiarError: true, limpiarInfo: true));
      case LimpiarReporteIntent():
        await _limpiarReporte();
    }
  }

  Future<void> _verificarEstadoPermisos() async {
    try {
      final estados = await _hardware.consultarEstadosPermisos();
      _emitir(
        value.copyWith(
          permisoCamara: estados.camara,
          permisoMicrofono: estados.microfono,
          limpiarError: true,
        ),
      );
    } catch (e) {
      _emitir(
        value.copyWith(
          mensajeError: 'No se pudo consultar el estado de permisos: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _verificarYSolicitarPermisos() async {
    try {
      final actuales = await _hardware.consultarEstadosPermisos();
      if (actuales.camara == EstadoPermiso.concedido &&
          actuales.microfono == EstadoPermiso.concedido) {
        _emitir(
          value.copyWith(
            permisoCamara: actuales.camara,
            permisoMicrofono: actuales.microfono,
            limpiarError: true,
            mensajeInfo:
                'Permisos de Cámara y Micrófono concedidos. Listo para inspección en campo.',
          ),
        );
        return;
      }

      final resultado = await _hardware.solicitarPermisosCamaraYMicrofono();
      final hayPermanente =
          resultado.camara == EstadoPermiso.denegadoPermanente ||
          resultado.microfono == EstadoPermiso.denegadoPermanente;
      final hayDenegado =
          resultado.camara == EstadoPermiso.denegado ||
          resultado.microfono == EstadoPermiso.denegado;

      if (hayPermanente) {
        _emitir(
          value.copyWith(
            permisoCamara: resultado.camara,
            permisoMicrofono: resultado.microfono,
            mensajeError:
                'Uno o más permisos fueron bloqueados permanentemente. Usa "Ir a Ajustes del Teléfono" para habilitarlos.',
            limpiarInfo: true,
          ),
        );
      } else if (hayDenegado) {
        _emitir(
          value.copyWith(
            permisoCamara: resultado.camara,
            permisoMicrofono: resultado.microfono,
            mensajeError:
                'Permiso denegado temporalmente. Puedes volver a solicitarlo sin perder tu reporte.',
            limpiarInfo: true,
          ),
        );
      } else {
        _emitir(
          value.copyWith(
            permisoCamara: resultado.camara,
            permisoMicrofono: resultado.microfono,
            limpiarError: true,
            mensajeInfo:
                'Permisos concedidos correctamente. Cámara y micrófono habilitados.',
          ),
        );
      }
    } catch (e) {
      _emitir(
        value.copyWith(
          mensajeError: 'Error al solicitar permisos nativos: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _abrirAjustesSistema() async {
    try {
      final abierto = await _hardware.abrirAjustesAplicacion();
      if (!abierto) {
        _emitir(
          value.copyWith(
            mensajeError:
                'No se pudieron abrir los Ajustes del sistema en este dispositivo.',
            limpiarInfo: true,
          ),
        );
        return;
      }
      _emitir(
        value.copyWith(
          limpiarError: true,
          mensajeInfo:
              'Habilita Cámara y Micrófono en Ajustes y regresa a AgroCampo Inspector.',
        ),
      );
      await _verificarEstadoPermisos();
    } catch (e) {
      _emitir(
        value.copyWith(
          mensajeError: 'Error al redirigir a Ajustes del teléfono: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _capturarFotoCampo() async {
    try {
      var estadoCamara = value.permisoCamara;
      if (estadoCamara != EstadoPermiso.concedido) {
        estadoCamara = await _hardware.solicitarPermisoCamara();
        _emitir(value.copyWith(permisoCamara: estadoCamara));
      }

      if (estadoCamara == EstadoPermiso.denegadoPermanente) {
        _emitir(
          value.copyWith(
            mensajeError:
                'Permiso de cámara denegado permanentemente. Habilítalo desde "Ir a Ajustes del Teléfono".',
            limpiarInfo: true,
          ),
        );
        return;
      }

      if (estadoCamara != EstadoPermiso.concedido) {
        _emitir(
          value.copyWith(
            mensajeError:
                'Se requiere permiso de cámara para capturar la evidencia fotográfica del cultivo.',
            limpiarInfo: true,
          ),
        );
        return;
      }

      final rutaFoto = await _hardware.capturarFotografiaCamara();
      if (rutaFoto == null || rutaFoto.isEmpty) {
        _emitir(
          value.copyWith(
            limpiarError: true,
            mensajeInfo: 'Captura fotográfica cancelada por el inspector.',
          ),
        );
        return;
      }

      _emitir(
        value.copyWith(
          rutaFoto: rutaFoto,
          limpiarError: true,
          mensajeInfo: 'Fotografía de evidencia capturada correctamente.',
        ),
      );
    } catch (e) {
      _emitir(
        value.copyWith(
          mensajeError: 'Error al abrir la cámara nativa: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _iniciarGrabacionVoz() async {
    if (value.grabandoAudio) return;

    try {
      if (value.reproduciendoAudio) {
        await _detenerReproduccionAudio();
      }

      var estadoMicrofono = value.permisoMicrofono;
      if (estadoMicrofono != EstadoPermiso.concedido) {
        estadoMicrofono = await _hardware.solicitarPermisoMicrofono();
        _emitir(value.copyWith(permisoMicrofono: estadoMicrofono));
      }

      if (estadoMicrofono == EstadoPermiso.denegadoPermanente) {
        _emitir(
          value.copyWith(
            mensajeError:
                'Permiso de micrófono denegado permanentemente. Habilítalo desde "Ir a Ajustes del Teléfono".',
            limpiarInfo: true,
          ),
        );
        return;
      }

      if (estadoMicrofono != EstadoPermiso.concedido) {
        _emitir(
          value.copyWith(
            mensajeError:
                'Se requiere permiso de micrófono para grabar la nota de voz técnica.',
            limpiarInfo: true,
          ),
        );
        return;
      }

      final rutaPrivada = await _hardware.crearRutaAudioPrivada();
      await _hardware.iniciarGrabacionAudio(rutaPrivada);
      _rutaAudioEnCurso = rutaPrivada;

      _temporizadorGrabacion?.cancel();
      _temporizadorGrabacion = Timer.periodic(const Duration(seconds: 1), (_) {
        if (value.grabandoAudio) {
          _emitir(value.copyWith(segundosGrabacion: value.segundosGrabacion + 1));
        }
      });

      _emitir(
        value.copyWith(
          grabandoAudio: true,
          reproduciendoAudio: false,
          segundosGrabacion: 0,
          limpiarError: true,
          mensajeInfo: 'Grabando nota de voz técnica en campo...',
        ),
      );
    } catch (e) {
      _temporizadorGrabacion?.cancel();
      _temporizadorGrabacion = null;
      _rutaAudioEnCurso = null;
      _emitir(
        value.copyWith(
          grabandoAudio: false,
          mensajeError: 'No se pudo iniciar la grabación de audio: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _detenerGrabacionVoz() async {
    if (!value.grabandoAudio) return;

    try {
      _temporizadorGrabacion?.cancel();
      _temporizadorGrabacion = null;

      final rutaConfirmada = await _hardware.detenerGrabacionAudio();
      final rutaFinal = (rutaConfirmada != null && rutaConfirmada.isNotEmpty)
          ? rutaConfirmada
          : _rutaAudioEnCurso;
      _rutaAudioEnCurso = null;

      _emitir(
        value.copyWith(
          grabandoAudio: false,
          rutaAudio: rutaFinal,
          limpiarError: true,
          mensajeInfo:
              'Nota de voz guardada en almacenamiento privado (${value.segundosGrabacion}s).',
        ),
      );
    } catch (e) {
      _temporizadorGrabacion?.cancel();
      _temporizadorGrabacion = null;
      _rutaAudioEnCurso = null;
      _emitir(
        value.copyWith(
          grabandoAudio: false,
          mensajeError: 'Error al detener la grabación de audio: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _reproducirAudio() async {
    final ruta = value.rutaAudio;
    if (ruta == null || ruta.isEmpty) {
      _emitir(
        value.copyWith(
          mensajeError: 'Primero graba una nota de voz para poder reproducirla.',
          limpiarInfo: true,
        ),
      );
      return;
    }

    if (value.grabandoAudio) {
      await _detenerGrabacionVoz();
    }

    if (value.reproduciendoAudio) {
      await _detenerReproduccionAudio();
      return;
    }

    try {
      _emitir(
        value.copyWith(
          reproduciendoAudio: true,
          limpiarError: true,
          mensajeInfo: 'Reproduciendo nota de voz técnica...',
        ),
      );
      await _hardware.reproducirAudioArchivo(
        ruta,
        alFinalizar: () {
          _emitir(
            value.copyWith(
              reproduciendoAudio: false,
              mensajeInfo: 'Reproducción finalizada correctamente.',
            ),
          );
        },
      );
    } catch (e) {
      _emitir(
        value.copyWith(
          reproduciendoAudio: false,
          mensajeError: 'No se pudo reproducir el archivo de audio: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _detenerReproduccionAudio() async {
    try {
      await _hardware.detenerReproduccionAudio();
      _emitir(
        value.copyWith(
          reproduciendoAudio: false,
          limpiarError: true,
          mensajeInfo: 'Reproducción detenida.',
        ),
      );
    } catch (e) {
      _emitir(
        value.copyWith(
          reproduciendoAudio: false,
          mensajeError: 'Error al detener la reproducción: $e',
          limpiarInfo: true,
        ),
      );
    }
  }

  Future<void> _limpiarReporte() async {
    _temporizadorGrabacion?.cancel();
    _temporizadorGrabacion = null;
    if (value.grabandoAudio) {
      try {
        await _hardware.detenerGrabacionAudio();
      } catch (_) {}
    }
    if (value.reproduciendoAudio) {
      try {
        await _hardware.detenerReproduccionAudio();
      } catch (_) {}
    }
    _rutaAudioEnCurso = null;

    _emitir(
      value.copyWith(
        grabandoAudio: false,
        reproduciendoAudio: false,
        segundosGrabacion: 0,
        observacionCampo: '',
        limpiarFoto: true,
        limpiarAudio: true,
        limpiarError: true,
        mensajeInfo: 'Bitácora de campo limpiada. Listo para nuevo hallazgo.',
      ),
    );
  }

  @override
  void dispose() {
    _desechado = true;
    _temporizadorGrabacion?.cancel();
    unawaited(_hardware.dispose());
    super.dispose();
  }
}
