import 'package:flutter/cupertino.dart';

import 'inicio_dashboard.dart';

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

enum TicketEstadoFilter {
  todos('todos', 'Todos'),
  pendientes('pendientes', 'Pendientes'),
  emergencia('emergencia', 'Emergencia'),
  prioridad('prioridad', 'Prioridad'),
  normal('normal', 'Normal'),
  resuelto('resuelto', 'Resuelto'),
  cancelado('cancelado', 'Cancelado');

  const TicketEstadoFilter(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class TicketPriorityStyle {
  final String label;
  final CupertinoDynamicColor color;
  final IconData icon;

  const TicketPriorityStyle({
    required this.label,
    required this.color,
    required this.icon,
  });

  static TicketPriorityStyle fromPrioridad(String prioridad) {
    switch (prioridad.toLowerCase().trim()) {
      case 'emergencia':
        return const TicketPriorityStyle(
          label: 'Emergencia',
          color: CupertinoColors.systemRed,
          icon: CupertinoIcons.exclamationmark_octagon_fill,
        );
      case 'prioridad':
        return const TicketPriorityStyle(
          label: 'Prioridad',
          color: CupertinoColors.systemOrange,
          icon: CupertinoIcons.flame_fill,
        );
      case 'normal':
        return const TicketPriorityStyle(
          label: 'Normal',
          color: CupertinoColors.systemBlue,
          icon: CupertinoIcons.wrench_fill,
        );
      case 'resuelto':
        return const TicketPriorityStyle(
          label: 'Resuelto',
          color: CupertinoColors.systemGreen,
          icon: CupertinoIcons.check_mark_circled_solid,
        );
      case 'cancelado':
        return const TicketPriorityStyle(
          label: 'Cancelado',
          color: CupertinoColors.systemGrey,
          icon: CupertinoIcons.xmark_circle_fill,
        );
      default:
        return TicketPriorityStyle(
          label: prioridad.isEmpty ? 'Sin estado' : prioridad,
          color: CupertinoColors.systemBlue,
          icon: CupertinoIcons.ticket_fill,
        );
    }
  }
}

class GeoCoordinates {
  final double latitude;
  final double longitude;

  const GeoCoordinates(this.latitude, this.longitude);

  String get formatted => '$latitude,$longitude';

  static GeoCoordinates? tryParse(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return null;

    final match = RegExp(
      r'(-?\d+\.\d+)\s*[,;\s]\s*(-?\d+\.\d+)',
    ).firstMatch(cleaned);
    if (match == null) return null;

    final lat = double.tryParse(match.group(1)!);
    final lng = double.tryParse(match.group(2)!);
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    if (lat == 0 && lng == 0) return null;

    return GeoCoordinates(lat, lng);
  }
}

class TicketEvidence {
  final String ruta;
  final String url;

  const TicketEvidence({
    required this.ruta,
    required this.url,
  });

  factory TicketEvidence.fromDynamic(Object? raw) {
    if (raw is String) {
      return TicketEvidence(ruta: raw, url: raw);
    }
    final map = _asMap(raw);
    return TicketEvidence(
      ruta: _asString(map['ruta']),
      url: _asString(map['url'], _asString(map['ruta'])),
    );
  }
}

class TicketClientInfo {
  final int id;
  final String nombreCompleto;
  final String telefono;
  final String direccion;
  final String coordenadas;
  final String ipCliente;
  final String tipoConexion;
  final String pppoeUsuario;
  final int estado;
  final String nombrePlan;
  final String nombreComunidad;
  final String nombreMikrotik;
  final String velocidadSubida;
  final String velocidadBajada;
  final String precioPlan;
  final String diaCorte;
  final String proximoPago;

  const TicketClientInfo({
    this.id = 0,
    this.nombreCompleto = 'Cliente',
    this.telefono = '',
    this.direccion = '',
    this.coordenadas = '',
    this.ipCliente = '',
    this.tipoConexion = '',
    this.pppoeUsuario = '',
    this.estado = 0,
    this.nombrePlan = '',
    this.nombreComunidad = '',
    this.nombreMikrotik = '',
    this.velocidadSubida = '',
    this.velocidadBajada = '',
    this.precioPlan = '',
    this.diaCorte = '',
    this.proximoPago = '',
  });

  GeoCoordinates? get parsedCoordinates =>
      GeoCoordinates.tryParse(coordenadas);

  factory TicketClientInfo.fromJson(Map<String, dynamic> json) {
    return TicketClientInfo(
      id: _asInt(json['id']),
      nombreCompleto: _asString(
        json['nombre_completo'],
        _asString(json['nombre_cliente'], 'Cliente'),
      ),
      telefono: _asString(json['telefono'], _asString(json['telefono_cliente'])),
      direccion:
          _asString(json['direccion'], _asString(json['direccion_cliente'])),
      coordenadas: _asString(
        json['coordenadas'],
        _asString(json['coordenadas_cliente']),
      ),
      ipCliente: _asString(json['ip_cliente']),
      tipoConexion: _asString(json['tipo_conexion']),
      pppoeUsuario: _asString(json['pppoe_usuario']),
      estado: _asInt(json['estado']),
      nombrePlan: _asString(json['nombre_plan']),
      nombreComunidad: _asString(json['nombre_comunidad']),
      nombreMikrotik: _asString(json['nombre_mikrotik']),
      velocidadSubida: _asString(json['velocidad_subida']),
      velocidadBajada: _asString(json['velocidad_bajada']),
      precioPlan: _asString(json['precio_plan']),
      diaCorte: _asString(json['dia_corte']),
      proximoPago: _asString(json['proximo_pago']),
    );
  }
}

class TicketItem {
  final int id;
  final String prioridad;
  final String estadoSimple;
  final String fechaInicio;
  final String? fechaFinal;
  final String descripcion;
  final List<TicketEvidence> evidencias;
  final TicketClientInfo cliente;

  const TicketItem({
    required this.id,
    required this.prioridad,
    required this.estadoSimple,
    required this.fechaInicio,
    this.fechaFinal,
    required this.descripcion,
    this.evidencias = const [],
    required this.cliente,
  });

  bool get isResuelto =>
      prioridad.toLowerCase() == 'resuelto' ||
      estadoSimple.toLowerCase() == 'resuelto';

  bool get isCancelado =>
      prioridad.toLowerCase() == 'cancelado' ||
      estadoSimple.toLowerCase() == 'cancelado';

  bool get canResolve => !isResuelto && !isCancelado;

  DateTime? get parsedFechaInicio => parseApiDateTime(fechaInicio);

  static DateTime? parseApiDateTime(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  }

  String? get dateKey {
    final dt = parsedFechaInicio;
    if (dt != null) {
      final y = dt.year.toString().padLeft(4, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    if (fechaInicio.length >= 10) {
      return fechaInicio.substring(0, 10);
    }
    return null;
  }

  factory TicketItem.fromJson(Map<String, dynamic> json) {
    final rawEvidencias = json['evidencias'];
    final clienteMap = _asMap(json['cliente']);

    return TicketItem(
      id: _asInt(json['id']),
      prioridad: _asString(json['prioridad'], 'normal').toLowerCase(),
      estadoSimple: _asString(json['estado_simple'], 'pendiente').toLowerCase(),
      fechaInicio: _asString(json['fecha_inicio']),
      fechaFinal: json['fecha_final']?.toString(),
      descripcion: _asString(json['descripcion']),
      evidencias: rawEvidencias is List
          ? rawEvidencias.map(TicketEvidence.fromDynamic).toList()
          : const [],
      cliente: clienteMap.isNotEmpty
          ? TicketClientInfo.fromJson(clienteMap)
          : TicketClientInfo.fromJson(json),
    );
  }

  factory TicketItem.fromUrgent(UrgentTicketItem urgent) {
    return TicketItem(
      id: urgent.id,
      prioridad: urgent.prioridad,
      estadoSimple: 'pendiente',
      fechaInicio: urgent.fechaInicio,
      descripcion: urgent.descripcion,
      cliente: TicketClientInfo(
        nombreCompleto: urgent.nombreCliente,
        telefono: urgent.telefonoCliente,
        direccion: urgent.direccionCliente,
        coordenadas: urgent.coordenadasCliente,
      ),
    );
  }
}

class TicketsListResponse {
  final String filtro;
  final int total;
  final TicketsCounts conteos;
  final List<TicketItem> tickets;

  const TicketsListResponse({
    required this.filtro,
    required this.total,
    required this.conteos,
    required this.tickets,
  });

  factory TicketsListResponse.fromJson(Map<String, dynamic> root) {
    final dataRaw = root['data'];
    final list = dataRaw is List
        ? dataRaw.map((item) => TicketItem.fromJson(_asMap(item))).toList()
        : <TicketItem>[];

    list.sort((a, b) {
      final dateA = a.parsedFechaInicio;
      final dateB = b.parsedFechaInicio;
      if (dateA != null && dateB != null) {
        final cmp = dateB.compareTo(dateA);
        if (cmp != 0) return cmp;
      } else if (dateB != null) {
        return 1;
      } else if (dateA != null) {
        return -1;
      }
      return b.id.compareTo(a.id);
    });

    return TicketsListResponse(
      filtro: _asString(root['filtro'], 'todos'),
      total: _asInt(root['total'], list.length),
      conteos: TicketsCounts.fromJson(_asMap(root['conteos'])),
      tickets: list,
    );
  }
}

class ResolveTicketResult {
  final int idTicket;
  final String mensaje;
  final String prioridad;
  final String fechaSolucion;
  final String descripcionActualizada;
  final int fotosSubidas;
  final List<TicketEvidence> evidencias;

  const ResolveTicketResult({
    required this.idTicket,
    required this.mensaje,
    required this.prioridad,
    required this.fechaSolucion,
    required this.descripcionActualizada,
    required this.fotosSubidas,
    required this.evidencias,
  });

  factory ResolveTicketResult.fromJson(Map<String, dynamic> root) {
    final data = _asMap(root['data']);
    final rawEvidencias = data['evidencias'];
    return ResolveTicketResult(
      idTicket: _asInt(data['id_ticket']),
      mensaje: _asString(root['mensaje'], 'Ticket resuelto correctamente.'),
      prioridad: _asString(data['prioridad'], 'resuelto'),
      fechaSolucion: _asString(data['fecha_solucion']),
      descripcionActualizada: _asString(data['descripcion_actualizada']),
      fotosSubidas: _asInt(data['fotos_subidas']),
      evidencias: rawEvidencias is List
          ? rawEvidencias.map(TicketEvidence.fromDynamic).toList()
          : const [],
    );
  }
}

