enum EstadoPermiso { desconocido, concedido, denegado, denegadoPermanente }

class InspectorState {
  static const List<String> tiposHallazgoDisponibles = [
    'Plaga / Oídio en hoja',
    'Daño por Helada / Granizada',
    'Avance de Cosecha',
    'Estrés Hídrico / Riego',
  ];

  final EstadoPermiso permisoCamara;
  final EstadoPermiso permisoMicrofono;
  final bool grabandoAudio;
  final bool reproduciendoAudio;
  final int segundosGrabacion;
  final String? rutaFoto;
  final String? rutaAudio;
  final String loteCampo;
  final String tipoHallazgo;
  final String observacionCampo;
  final String? mensajeError;
  final String? mensajeInfo;

  const InspectorState({
    this.permisoCamara = EstadoPermiso.desconocido,
    this.permisoMicrofono = EstadoPermiso.desconocido,
    this.grabandoAudio = false,
    this.reproduciendoAudio = false,
    this.segundosGrabacion = 0,
    this.rutaFoto,
    this.rutaAudio,
    this.loteCampo = 'Lote 4 - Viñedo Moscatel (Valle Central, Tarija)',
    this.tipoHallazgo = 'Plaga / Oídio en hoja',
    this.observacionCampo = '',
    this.mensajeError,
    this.mensajeInfo,
  });

  bool get tienePermisoDenegadoPermanente =>
      permisoCamara == EstadoPermiso.denegadoPermanente ||
      permisoMicrofono == EstadoPermiso.denegadoPermanente;

  bool get tieneTodosLosPermisos =>
      permisoCamara == EstadoPermiso.concedido &&
      permisoMicrofono == EstadoPermiso.concedido;

  bool get tieneEvidenciaCompleta =>
      rutaFoto != null && rutaAudio != null && !grabandoAudio;

  InspectorState copyWith({
    EstadoPermiso? permisoCamara,
    EstadoPermiso? permisoMicrofono,
    bool? grabandoAudio,
    bool? reproduciendoAudio,
    int? segundosGrabacion,
    String? rutaFoto,
    String? rutaAudio,
    String? loteCampo,
    String? tipoHallazgo,
    String? observacionCampo,
    String? mensajeError,
    String? mensajeInfo,
    bool limpiarError = false,
    bool limpiarInfo = false,
    bool limpiarFoto = false,
    bool limpiarAudio = false,
  }) {
    return InspectorState(
      permisoCamara: permisoCamara ?? this.permisoCamara,
      permisoMicrofono: permisoMicrofono ?? this.permisoMicrofono,
      grabandoAudio: grabandoAudio ?? this.grabandoAudio,
      reproduciendoAudio: reproduciendoAudio ?? this.reproduciendoAudio,
      segundosGrabacion: segundosGrabacion ?? this.segundosGrabacion,
      rutaFoto: limpiarFoto ? null : (rutaFoto ?? this.rutaFoto),
      rutaAudio: limpiarAudio ? null : (rutaAudio ?? this.rutaAudio),
      loteCampo: loteCampo ?? this.loteCampo,
      tipoHallazgo: tipoHallazgo ?? this.tipoHallazgo,
      observacionCampo: observacionCampo ?? this.observacionCampo,
      mensajeError: limpiarError ? null : (mensajeError ?? this.mensajeError),
      mensajeInfo: limpiarInfo ? null : (mensajeInfo ?? this.mensajeInfo),
    );
  }
}
