int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

String _asString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return const {};
}

class TecnicoProfile {
  final int id;
  final String nombreUsuario;
  final String rol;

  const TecnicoProfile({
    required this.id,
    required this.nombreUsuario,
    required this.rol,
  });

  factory TecnicoProfile.fromJson(Map<String, dynamic> json) {
    return TecnicoProfile(
      id: _asInt(json['id']),
      nombreUsuario: _asString(json['nombre_usuario']),
      rol: _asString(json['rol'], 'tecnico'),
    );
  }
}

class ResumenGeneral {
  final int totalOrdenesPendientes;
  final int ticketsPendientes;
  final int ticketsEmergencia;
  final int contratosPendientes;
  final int totalCompletados;

  const ResumenGeneral({
    required this.totalOrdenesPendientes,
    required this.ticketsPendientes,
    required this.ticketsEmergencia,
    required this.contratosPendientes,
    required this.totalCompletados,
  });

  factory ResumenGeneral.fromJson(Map<String, dynamic> json) {
    return ResumenGeneral(
      totalOrdenesPendientes: _asInt(json['total_ordenes_pendientes']),
      ticketsPendientes: _asInt(json['tickets_pendientes']),
      ticketsEmergencia: _asInt(json['tickets_emergencia']),
      contratosPendientes: _asInt(json['contratos_pendientes']),
      totalCompletados: _asInt(json['total_completados']),
    );
  }
}

class TicketsCounts {
  final int pendientes;
  final int emergencia;
  final int prioridad;
  final int normal;
  final int resuelto;
  final int cancelado;
  final int total;

  const TicketsCounts({
    this.pendientes = 0,
    this.emergencia = 0,
    this.prioridad = 0,
    this.normal = 0,
    this.resuelto = 0,
    this.cancelado = 0,
    this.total = 0,
  });

  factory TicketsCounts.fromJson(Map<String, dynamic> json) {
    return TicketsCounts(
      pendientes: _asInt(json['pendientes']),
      emergencia: _asInt(json['emergencia']),
      prioridad: _asInt(json['prioridad']),
      normal: _asInt(json['normal']),
      resuelto: _asInt(json['resuelto']),
      cancelado: _asInt(json['cancelado']),
      total: _asInt(json['total']),
    );
  }

  int countForEstado(String estado) {
    switch (estado) {
      case 'todos':
        return total;
      case 'pendientes':
        return pendientes;
      case 'emergencia':
        return emergencia;
      case 'prioridad':
        return prioridad;
      case 'normal':
        return normal;
      case 'resuelto':
        return resuelto;
      case 'cancelado':
        return cancelado;
      default:
        return total;
    }
  }
}

class ContratosCounts {
  final int pendiente;
  final int instalado;
  final int cancelado;
  final int total;

  const ContratosCounts({
    this.pendiente = 0,
    this.instalado = 0,
    this.cancelado = 0,
    this.total = 0,
  });

  factory ContratosCounts.fromJson(Map<String, dynamic> json) {
    return ContratosCounts(
      pendiente: _asInt(json['pendiente']),
      instalado: _asInt(json['instalado']),
      cancelado: _asInt(json['cancelado']),
      total: _asInt(json['total']),
    );
  }
}

class UrgentTicketItem {
  final int id;
  final String prioridad;
  final String fechaInicio;
  final String descripcion;
  final String nombreCliente;
  final String telefonoCliente;
  final String direccionCliente;
  final String coordenadasCliente;

  const UrgentTicketItem({
    required this.id,
    required this.prioridad,
    required this.fechaInicio,
    required this.descripcion,
    required this.nombreCliente,
    required this.telefonoCliente,
    required this.direccionCliente,
    required this.coordenadasCliente,
  });

  factory UrgentTicketItem.fromJson(Map<String, dynamic> json) {
    return UrgentTicketItem(
      id: _asInt(json['id']),
      prioridad: _asString(json['prioridad'], 'normal').toLowerCase(),
      fechaInicio: _asString(json['fecha_inicio']),
      descripcion: _asString(json['descripcion']),
      nombreCliente: _asString(json['nombre_cliente'], 'Cliente'),
      telefonoCliente: _asString(json['telefono_cliente']),
      direccionCliente: _asString(json['direccion_cliente']),
      coordenadasCliente: _asString(json['coordenadas_cliente']),
    );
  }
}

class UpcomingInstallationItem {
  final int id;
  final String folio;
  final String nombreCompleto;
  final String telefono;
  final String direccion;
  final String coordenadas;
  final String nombreComunidad;
  final String nombrePaquete;
  final String fechaInstalacionProgramada;

  const UpcomingInstallationItem({
    required this.id,
    required this.folio,
    required this.nombreCompleto,
    required this.telefono,
    required this.direccion,
    required this.coordenadas,
    required this.nombreComunidad,
    required this.nombrePaquete,
    required this.fechaInstalacionProgramada,
  });

  factory UpcomingInstallationItem.fromJson(Map<String, dynamic> json) {
    return UpcomingInstallationItem(
      id: _asInt(json['id']),
      folio: _asString(json['folio']),
      nombreCompleto: _asString(json['nombre_completo'], 'Cliente'),
      telefono: _asString(json['telefono']),
      direccion: _asString(json['direccion']),
      coordenadas: _asString(json['coordenadas']),
      nombreComunidad: _asString(json['nombre_comunidad']),
      nombrePaquete: _asString(json['nombre_paquete']),
      fechaInstalacionProgramada:
          _asString(json['fecha_instalacion_programada']),
    );
  }
}

class InicioDashboard {
  final String subdominio;
  final TecnicoProfile tecnico;
  final ResumenGeneral resumenGeneral;
  final TicketsCounts tickets;
  final ContratosCounts contratos;
  final List<UrgentTicketItem> ticketsUrgentes;
  final List<UpcomingInstallationItem> proximasInstalaciones;

  const InicioDashboard({
    required this.subdominio,
    required this.tecnico,
    required this.resumenGeneral,
    required this.tickets,
    required this.contratos,
    required this.ticketsUrgentes,
    required this.proximasInstalaciones,
  });

  factory InicioDashboard.fromJson(Map<String, dynamic> root) {
    final data = _asMap(root['data']);
    final urgentesRaw = data['tickets_urgentes'];
    final instalacionesRaw = data['proximas_instalaciones'];

    return InicioDashboard(
      subdominio: _asString(root['subdominio']),
      tecnico: TecnicoProfile.fromJson(_asMap(data['tecnico'])),
      resumenGeneral: ResumenGeneral.fromJson(_asMap(data['resumen_general'])),
      tickets: TicketsCounts.fromJson(_asMap(data['tickets'])),
      contratos: ContratosCounts.fromJson(_asMap(data['contratos'])),
      ticketsUrgentes: urgentesRaw is List
          ? urgentesRaw
              .map((item) => UrgentTicketItem.fromJson(_asMap(item)))
              .toList()
          : const [],
      proximasInstalaciones: instalacionesRaw is List
          ? instalacionesRaw
              .map((item) => UpcomingInstallationItem.fromJson(_asMap(item)))
              .toList()
          : const [],
    );
  }
}

