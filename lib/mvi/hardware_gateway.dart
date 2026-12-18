import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'inspector_state.dart';

class EstadosPermisosHardware {
  final EstadoPermiso camara;
  final EstadoPermiso microfono;

  const EstadosPermisosHardware({
    required this.camara,
    required this.microfono,
  });
}

abstract class InspectorHardwareGateway {
  Future<EstadosPermisosHardware> consultarEstadosPermisos();
  Future<EstadosPermisosHardware> solicitarPermisosCamaraYMicrofono();
  Future<EstadoPermiso> solicitarPermisoCamara();
  Future<EstadoPermiso> solicitarPermisoMicrofono();
  Future<bool> abrirAjustesAplicacion();

  Future<String?> capturarFotografiaCamara();

  Future<String> crearRutaAudioPrivada();
  Future<void> iniciarGrabacionAudio(String rutaDestino);
  Future<String?> detenerGrabacionAudio();

  Future<void> reproducirAudioArchivo(
    String rutaArchivo, {
    required void Function() alFinalizar,
  });
  Future<void> detenerReproduccionAudio();

  Future<void> dispose();
}

class AndroidInspectorHardwareGateway implements InspectorHardwareGateway {
  final ImagePicker _imagePicker;
  final AudioRecorder _audioRecorder;
  final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;

  AndroidInspectorHardwareGateway({
    ImagePicker? imagePicker,
    AudioRecorder? audioRecorder,
    AudioPlayer? audioPlayer,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _audioRecorder = audioRecorder ?? AudioRecorder(),
       _audioPlayer = audioPlayer ?? AudioPlayer();

  EstadoPermiso _mapearPermiso(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return EstadoPermiso.concedido;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return EstadoPermiso.denegadoPermanente;
    }
    return EstadoPermiso.denegado;
  }

  @override
  Future<EstadosPermisosHardware> consultarEstadosPermisos() async {
    final camara = await Permission.camera.status;
    final microfono = await Permission.microphone.status;
    return EstadosPermisosHardware(
      camara: _mapearPermiso(camara),
      microfono: _mapearPermiso(microfono),
    );
  }

  @override
  Future<EstadosPermisosHardware> solicitarPermisosCamaraYMicrofono() async {
    final estados = await [Permission.camera, Permission.microphone].request();
    final camara = estados[Permission.camera] ?? await Permission.camera.status;
    final microfono =
        estados[Permission.microphone] ?? await Permission.microphone.status;
    return EstadosPermisosHardware(
      camara: _mapearPermiso(camara),
      microfono: _mapearPermiso(microfono),
    );
  }

  @override
  Future<EstadoPermiso> solicitarPermisoCamara() async {
    final status = await Permission.camera.request();
    return _mapearPermiso(status);
  }

  @override
  Future<EstadoPermiso> solicitarPermisoMicrofono() async {
    final status = await Permission.microphone.request();
    return _mapearPermiso(status);
  }

  @override
  Future<bool> abrirAjustesAplicacion() => openAppSettings();

  @override
  Future<String?> capturarFotografiaCamara() async {
    final archivo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
    );
    return archivo?.path;
  }

  @override
  Future<String> crearRutaAudioPrivada() async {
    final directorio = await getApplicationDocumentsDirectory();
    final marcaTiempo = DateTime.now().millisecondsSinceEpoch;
    return '${directorio.path}/nota_campo_$marcaTiempo.m4a';
  }

  @override
  Future<void> iniciarGrabacionAudio(String rutaDestino) async {
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: rutaDestino,
    );
  }

  @override
  Future<String?> detenerGrabacionAudio() => _audioRecorder.stop();

  @override
  Future<void> reproducirAudioArchivo(
    String rutaArchivo, {
    required void Function() alFinalizar,
  }) async {
    await _playerStateSub?.cancel();
    await _audioPlayer.stop();
    await _audioPlayer.setFilePath(rutaArchivo);
    _playerStateSub = _audioPlayer.playerStateStream.listen((estado) {
      if (estado.processingState == ProcessingState.completed) {
        alFinalizar();
      }
    });
    unawaited(_audioPlayer.play());
  }

  @override
  Future<void> detenerReproduccionAudio() async {
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    await _audioPlayer.stop();
  }

  @override
  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _audioRecorder.dispose();
    await _audioPlayer.dispose();
  }
}
