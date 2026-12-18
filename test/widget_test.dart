import 'package:agrotech_inspector/mvi/hardware_gateway.dart';
import 'package:agrotech_inspector/mvi/inspector_controller.dart';
import 'package:agrotech_inspector/mvi/inspector_intent.dart';
import 'package:agrotech_inspector/mvi/inspector_state.dart';
import 'package:agrotech_inspector/ui/inspector_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeHardwareGateway implements InspectorHardwareGateway {
  EstadoPermiso estadoCamara = EstadoPermiso.desconocido;
  EstadoPermiso estadoMicrofono = EstadoPermiso.desconocido;
  EstadoPermiso respuestaSolicitudCamara = EstadoPermiso.concedido;
  EstadoPermiso respuestaSolicitudMicrofono = EstadoPermiso.concedido;

  bool ajustesAbiertos = false;
  String? fotoSimulada = '/data/user/0/agrotech/cache/hallazgo_lote4.jpg';
  String rutaPrivadaSimulada =
      '/data/user/0/agrotech/app_flutter/nota_campo_1797500000000.m4a';
  bool grabando = false;
  bool reproduciendo = false;
  void Function()? _alFinalizarReproduccion;

  @override
  Future<EstadosPermisosHardware> consultarEstadosPermisos() async =>
      EstadosPermisosHardware(
        camara: estadoCamara,
        microfono: estadoMicrofono,
      );

  @override
  Future<EstadosPermisosHardware> solicitarPermisosCamaraYMicrofono() async {
    estadoCamara = respuestaSolicitudCamara;
    estadoMicrofono = respuestaSolicitudMicrofono;
    return EstadosPermisosHardware(
      camara: estadoCamara,
      microfono: estadoMicrofono,
    );
  }

  @override
  Future<EstadoPermiso> solicitarPermisoCamara() async {
    estadoCamara = respuestaSolicitudCamara;
    return estadoCamara;
  }

  @override
  Future<EstadoPermiso> solicitarPermisoMicrofono() async {
    estadoMicrofono = respuestaSolicitudMicrofono;
    return estadoMicrofono;
  }

  @override
  Future<bool> abrirAjustesAplicacion() async {
    ajustesAbiertos = true;
    return true;
  }

  @override
  Future<String?> capturarFotografiaCamara() async => fotoSimulada;

  @override
  Future<String> crearRutaAudioPrivada() async => rutaPrivadaSimulada;

  @override
  Future<void> iniciarGrabacionAudio(String rutaDestino) async {
    grabando = true;
  }

  @override
  Future<String?> detenerGrabacionAudio() async {
    grabando = false;
    return rutaPrivadaSimulada;
  }

  @override
  Future<void> reproducirAudioArchivo(
    String rutaArchivo, {
    required void Function() alFinalizar,
  }) async {
    reproduciendo = true;
    _alFinalizarReproduccion = alFinalizar;
  }

  void simularFinReproduccion() {
    reproduciendo = false;
    _alFinalizarReproduccion?.call();
  }

  @override
  Future<void> detenerReproduccionAudio() async {
    reproduciendo = false;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Arquitectura MVI - AgroCampo Inspector', () {
    test('Prueba A: Permiso denegado temporalmente informa estado sin colapsar', () async {
      final fake = _FakeHardwareGateway()
        ..respuestaSolicitudCamara = EstadoPermiso.denegado
        ..respuestaSolicitudMicrofono = EstadoPermiso.denegado;
      final controller = InspectorController(hardware: fake);

      await controller.dispatch(const VerificarYSolicitarPermisosIntent());

      expect(controller.value.permisoCamara, EstadoPermiso.denegado);
      expect(controller.value.permisoMicrofono, EstadoPermiso.denegado);
      expect(controller.value.tienePermisoDenegadoPermanente, isFalse);
      expect(controller.value.mensajeError, contains('denegado temporalmente'));

      controller.dispose();
    });

    test('Prueba B: Denegacion permanente habilita Ajustes del sistema y re-verifica', () async {
      final fake = _FakeHardwareGateway()
        ..respuestaSolicitudCamara = EstadoPermiso.denegadoPermanente
        ..respuestaSolicitudMicrofono = EstadoPermiso.concedido;
      final controller = InspectorController(hardware: fake);

      await controller.dispatch(const VerificarYSolicitarPermisosIntent());
      expect(controller.value.tienePermisoDenegadoPermanente, isTrue);

      await controller.dispatch(const AbrirAjustesSistemaIntent());
      expect(fake.ajustesAbiertos, isTrue);

      fake.estadoCamara = EstadoPermiso.concedido;
      await controller.dispatch(const VerificarEstadoPermisosIntent());
      expect(controller.value.permisoCamara, EstadoPermiso.concedido);
      expect(controller.value.tieneTodosLosPermisos, isTrue);

      controller.dispose();
    });

    test('Prueba C: Captura de foto con permiso concedido guarda rutaFoto', () async {
      final fake = _FakeHardwareGateway()
        ..estadoCamara = EstadoPermiso.concedido
        ..estadoMicrofono = EstadoPermiso.concedido;
      final controller = InspectorController(hardware: fake);

      await controller.dispatch(const VerificarEstadoPermisosIntent());
      await controller.dispatch(const CapturarFotoCampoIntent());

      expect(controller.value.rutaFoto, fake.fotoSimulada);
      expect(controller.value.mensajeError, isNull);

      controller.dispose();
    });

    test('Prueba D: Grabacion, almacenamiento privado, reproduccion y limpieza', () async {
      final fake = _FakeHardwareGateway()
        ..estadoCamara = EstadoPermiso.concedido
        ..estadoMicrofono = EstadoPermiso.concedido;
      final controller = InspectorController(hardware: fake);

      await controller.dispatch(const VerificarEstadoPermisosIntent());
      await controller.dispatch(const IniciarGrabacionVozIntent());
      expect(controller.value.grabandoAudio, isTrue);
      expect(fake.grabando, isTrue);

      await controller.dispatch(const DetenerGrabacionVozIntent());
      expect(controller.value.grabandoAudio, isFalse);
      expect(controller.value.rutaAudio, endsWith('.m4a'));

      await controller.dispatch(const ReproducirAudioIntent());
      expect(controller.value.reproduciendoAudio, isTrue);

      fake.simularFinReproduccion();
      expect(controller.value.reproduciendoAudio, isFalse);

      await controller.dispatch(const LimpiarReporteIntent());
      expect(controller.value.rutaFoto, isNull);
      expect(controller.value.rutaAudio, isNull);

      controller.dispose();
    });

    testWidgets('View pasiva renderiza semaforo, boton Ajustes solo en denegacion permanente y modulos', (tester) async {
      final fake = _FakeHardwareGateway()
        ..estadoCamara = EstadoPermiso.denegadoPermanente
        ..estadoMicrofono = EstadoPermiso.concedido;
      final controller = InspectorController(hardware: fake);

      await tester.pumpWidget(
        MaterialApp(home: InspectorScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('AgroCampo Inspector'), findsOneWidget);
      expect(find.byKey(const Key('panel_estado_permisos')), findsOneWidget);
      expect(find.byKey(const Key('btn_ir_ajustes_sistema')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_ir_ajustes_sistema')));
      await tester.pumpAndSettle();
      expect(fake.ajustesAbiertos, isTrue);

      fake.estadoCamara = EstadoPermiso.concedido;
      await controller.dispatch(const VerificarEstadoPermisosIntent());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('btn_ir_ajustes_sistema')), findsNothing);

      controller.dispose();
    });
  });
}
