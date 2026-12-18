sealed class InspectorIntent {
  const InspectorIntent();
}

class VerificarEstadoPermisosIntent extends InspectorIntent {
  const VerificarEstadoPermisosIntent();
}

class VerificarYSolicitarPermisosIntent extends InspectorIntent {
  const VerificarYSolicitarPermisosIntent();
}

class AbrirAjustesSistemaIntent extends InspectorIntent {
  const AbrirAjustesSistemaIntent();
}

class CapturarFotoCampoIntent extends InspectorIntent {
  const CapturarFotoCampoIntent();
}

class IniciarGrabacionVozIntent extends InspectorIntent {
  const IniciarGrabacionVozIntent();
}

class DetenerGrabacionVozIntent extends InspectorIntent {
  const DetenerGrabacionVozIntent();
}

class ReproducirAudioIntent extends InspectorIntent {
  const ReproducirAudioIntent();
}

class DetenerReproduccionAudioIntent extends InspectorIntent {
  const DetenerReproduccionAudioIntent();
}

class ActualizarLoteIntent extends InspectorIntent {
  final String lote;
  const ActualizarLoteIntent(this.lote);
}

class ActualizarTipoHallazgoIntent extends InspectorIntent {
  final String tipoHallazgo;
  const ActualizarTipoHallazgoIntent(this.tipoHallazgo);
}

class ActualizarObservacionIntent extends InspectorIntent {
  final String texto;
  const ActualizarObservacionIntent(this.texto);
}

class DescartarMensajeErrorIntent extends InspectorIntent {
  const DescartarMensajeErrorIntent();
}

class LimpiarReporteIntent extends InspectorIntent {
  const LimpiarReporteIntent();
}
