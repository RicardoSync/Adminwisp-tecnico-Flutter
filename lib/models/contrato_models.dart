import 'package:flutter/cupertino.dart';

import 'inicio_dashboard.dart';
import 'ticket_models.dart';

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool? _asNullableBool(Object? value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final s = value.toLowerCase().trim();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return null;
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

enum ContratoEstadoFilter {
  todos('todos', 'Todos'),
  pendiente('pendiente', 'Pendiente'),
  instalado('instalado', 'Instalado'),
  cancelado('cancelado', 'Cancelado');

  const ContratoEstadoFilter(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class ContratoStatusStyle {
  final String label;
  final CupertinoDynamicColor color;
  final IconData icon;

  const ContratoStatusStyle({
    required this.label,
    required this.color,
    required this.icon,
  });

  static ContratoStatusStyle fromEstado(String estado) {
    switch (estado.toLowerCase().trim()) {
      case 'pendiente':
        return const ContratoStatusStyle(
          label: 'Pendiente',
          color: CupertinoColors.systemOrange,
          icon: CupertinoIcons.clock_fill,
        );
      case 'instalado':
        return const ContratoStatusStyle(
          label: 'Instalado',
          color: CupertinoColors.systemGreen,
          icon: CupertinoIcons.check_mark_circled_solid,
        );
      case 'cancelado':
        return const ContratoStatusStyle(
          label: 'Cancelado',
          color: CupertinoColors.systemGrey,
          icon: CupertinoIcons.xmark_circle_fill,
        );
      default:
        return ContratoStatusStyle(
          label: estado.isEmpty ? 'Sin estado' : estado,
          color: CupertinoColors.systemBlue,
          icon: CupertinoIcons.doc_text_fill,
        );
    }
  }
}

class ClienteInstaladoResumen {
  final int id;
  final String numeroCliente;
  final String tipoConexion;
  final String ipCliente;
  final String pppoeUsuario;
  final String proximoPago;
  final String nombreMikrotik;

  const ClienteInstaladoResumen({
    required this.id,
    this.numeroCliente = '',
    this.tipoConexion = '',
    this.ipCliente = '',
    this.pppoeUsuario = '',
    this.proximoPago = '',
    this.nombreMikrotik = '',
  });

  factory ClienteInstaladoResumen.fromJson(Map<String, dynamic> json) {
    return ClienteInstaladoResumen(
      id: _asInt(json['id']),
      numeroCliente: _asString(json['numero_cliente']),
      tipoConexion: _asString(json['tipo_conexion']),
      ipCliente: _asString(json['ip_cliente']),
      pppoeUsuario: _asString(json['pppoe_usuario']),
      proximoPago: _asString(json['proximo_pago']),
      nombreMikrotik: _asString(json['nombre_mikrotik']),
    );
  }
}

class ContratoItem {
  final int id;
  final String folio;
  final String estado;
  final String nombreCompleto;
  final String dniRfc;
  final String codigoPais;
  final String telefono;
  final String telefonoSecundario;
  final String email;
  final String direccion;
  final String coordenadas;
  final int? idComunidad;
  final String nombreComunidad;
  final int? idPaquete;
  final String nombrePaquete;
  final String precioPaquete;
  final String velocidadSubida;
  final String velocidadBajada;
  final bool isPppoePaquete;
  final int? idRouterPaquete;
  final String tipoConexionSugerido;
  final String nombreServicioExtra;
  final String costoInstalacion;
  final int diaCorte;
  final String fechaContrato;
  final String fechaInstalacionProgramada;
  final String? fechaInstalacionReal;
  final String observaciones;
  final int? idClienteInstalado;
  final String nombreTecnico;
  final List<TicketEvidence> evidencias;
  final ClienteInstaladoResumen? clienteInstalado;

  const ContratoItem({
    required this.id,
    required this.folio,
    required this.estado,
    required this.nombreCompleto,
    this.dniRfc = '',
    this.codigoPais = '',
    this.telefono = '',
    this.telefonoSecundario = '',
    this.email = '',
    this.direccion = '',
    this.coordenadas = '',
    this.idComunidad,
    this.nombreComunidad = '',
    this.idPaquete,
    this.nombrePaquete = '',
    this.precioPaquete = '',
    this.velocidadSubida = '',
    this.velocidadBajada = '',
    this.isPppoePaquete = false,
    this.idRouterPaquete,
    this.tipoConexionSugerido = 'estatica',
    this.nombreServicioExtra = '',
    this.costoInstalacion = '',
    this.diaCorte = 1,
    this.fechaContrato = '',
    this.fechaInstalacionProgramada = '',
    this.fechaInstalacionReal,
    this.observaciones = '',
    this.idClienteInstalado,
    this.nombreTecnico = '',
    this.evidencias = const [],
    this.clienteInstalado,
  });

  bool get isPendiente => estado.toLowerCase().trim() == 'pendiente';
  bool get isInstalado => estado.toLowerCase().trim() == 'instalado';

  GeoCoordinates? get parsedCoordinates =>
      GeoCoordinates.tryParse(coordenadas);

  String get displayDateRaw => fechaInstalacionProgramada.isNotEmpty
      ? fechaInstalacionProgramada
      : fechaContrato;

  DateTime? get parsedSortDate =>
      TicketItem.parseApiDateTime(displayDateRaw) ??
      TicketItem.parseApiDateTime(fechaContrato);

  String? get dateKey {
    final dt = parsedSortDate;
    if (dt != null) {
      final y = dt.year.toString().padLeft(4, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    if (displayDateRaw.length >= 10) {
      return displayDateRaw.substring(0, 10);
    }
    return null;
  }

  factory ContratoItem.fromJson(Map<String, dynamic> json) {
    final rawEvidencias = json['evidencias'];
    final rawClienteInst = _asMap(json['cliente_instalado']);
    final isPppoe = _asInt(json['is_pppoe_paquete']) == 1;
    final rawTipo = _asString(json['tipo_conexion_sugerido']).toLowerCase();
    final tipoNormalizado = rawTipo == 'pppoe' || isPppoe ? 'pppoe' : 'estatica';

    return ContratoItem(
      id: _asInt(json['id']),
      folio: _asString(json['folio'], 'CNT-${_asInt(json['id'])}'),
      estado: _asString(json['estado'], 'pendiente').toLowerCase(),
      nombreCompleto: _asString(json['nombre_completo'], 'Cliente'),
      dniRfc: _asString(json['dni_rfc']),
      codigoPais: _asString(json['codigo_pais']),
      telefono: _asString(json['telefono']),
      telefonoSecundario: _asString(json['telefono_secundario']),
      email: _asString(json['email']),
      direccion: _asString(json['direccion']),
      coordenadas: _asString(json['coordenadas']),
      idComunidad: _asNullableInt(json['id_comunidad']),
      nombreComunidad: _asString(json['nombre_comunidad']),
      idPaquete: _asNullableInt(json['id_paquete']),
      nombrePaquete: _asString(json['nombre_paquete']),
      precioPaquete: _asString(json['precio_paquete']),
      velocidadSubida: _asString(json['velocidad_subida']),
      velocidadBajada: _asString(json['velocidad_bajada']),
      isPppoePaquete: isPppoe,
      idRouterPaquete: _asNullableInt(json['id_router_paquete']),
      tipoConexionSugerido: tipoNormalizado,
      nombreServicioExtra: _asString(json['nombre_servicio_extra']),
      costoInstalacion: _asString(json['costo_instalacion']),
      diaCorte: _asInt(json['dia_corte'], 1),
      fechaContrato: _asString(json['fecha_contrato']),
      fechaInstalacionProgramada:
          _asString(json['fecha_instalacion_programada']),
      fechaInstalacionReal: json['fecha_instalacion_real']?.toString(),
      observaciones: _asString(json['observaciones']),
      idClienteInstalado: _asNullableInt(json['id_cliente_instalado']),
      nombreTecnico: _asString(json['nombre_tecnico']),
      evidencias: rawEvidencias is List
          ? rawEvidencias.map(TicketEvidence.fromDynamic).toList()
          : const [],
      clienteInstalado: rawClienteInst.isNotEmpty
          ? ClienteInstaladoResumen.fromJson(rawClienteInst)
          : null,
    );
  }

  factory ContratoItem.fromUpcoming(UpcomingInstallationItem item) {
    return ContratoItem(
      id: item.id,
      folio: item.folio.isNotEmpty ? item.folio : 'CNT-${item.id}',
      estado: 'pendiente',
      nombreCompleto: item.nombreCompleto,
      telefono: item.telefono,
      direccion: item.direccion,
      coordenadas: item.coordenadas,
      nombreComunidad: item.nombreComunidad,
      nombrePaquete: item.nombrePaquete,
      fechaInstalacionProgramada: item.fechaInstalacionProgramada,
    );
  }
}

class ContratosListResponse {
  final String filtro;
  final int total;
  final ContratosCounts conteos;
  final List<ContratoItem> contratos;

  const ContratosListResponse({
    required this.filtro,
    required this.total,
    required this.conteos,
    required this.contratos,
  });

  int countForEstado(String estado) {
    switch (estado) {
      case 'todos':
        return conteos.total;
      case 'pendiente':
        return conteos.pendiente;
      case 'instalado':
        return conteos.instalado;
      case 'cancelado':
        return conteos.cancelado;
      default:
        return conteos.total;
    }
  }

  factory ContratosListResponse.fromJson(Map<String, dynamic> root) {
    final dataRaw = root['data'];
    final list = dataRaw is List
        ? dataRaw.map((item) => ContratoItem.fromJson(_asMap(item))).toList()
        : <ContratoItem>[];

    list.sort((a, b) {
      final dateA = a.parsedSortDate;
      final dateB = b.parsedSortDate;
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

    return ContratosListResponse(
      filtro: _asString(root['filtro'], 'todos'),
      total: _asInt(root['total'], list.length),
      conteos: ContratosCounts.fromJson(_asMap(root['conteos'])),
      contratos: list,
    );
  }
}

class PaqueteOption {
  final int id;
  final String nombrePlan;
  final String velocidadSubida;
  final String velocidadBajada;
  final String precio;
  final bool isPppoe;
  final String tipoConexion;
  final int? idRouter;
  final String nombreRouter;

  const PaqueteOption({
    required this.id,
    required this.nombrePlan,
    required this.velocidadSubida,
    required this.velocidadBajada,
    required this.precio,
    required this.isPppoe,
    required this.tipoConexion,
    this.idRouter,
    this.nombreRouter = '',
  });

  String get displayLabel {
    final speed = (velocidadBajada.isNotEmpty || velocidadSubida.isNotEmpty)
        ? ' ($velocidadBajada/$velocidadSubida)'
        : '';
    final price = precio.isNotEmpty ? ' · \$$precio' : '';
    return '$nombrePlan$speed$price';
  }

  factory PaqueteOption.fromJson(Map<String, dynamic> json) {
    return PaqueteOption(
      id: _asInt(json['id']),
      nombrePlan: _asString(json['nombre_plan'], 'Paquete'),
      velocidadSubida: _asString(json['velocidad_subida']),
      velocidadBajada: _asString(json['velocidad_bajada']),
      precio: _asString(json['precio']),
      isPppoe: _asInt(json['is_pppoe']) == 1,
      tipoConexion: _asString(json['tipo_conexion'], 'estatica'),
      idRouter: _asNullableInt(json['id_router']),
      nombreRouter: _asString(json['nombre_router']),
    );
  }
}

class MikrotikOption {
  final int id;
  final String nombre;
  final String ipAddress;
  final int puertoApi;
  final bool activo;
  final bool? isOnline;

  const MikrotikOption({
    required this.id,
    required this.nombre,
    required this.ipAddress,
    this.puertoApi = 8728,
    this.activo = true,
    this.isOnline,
  });

  String get displayLabel {
    final status = isOnline == null
        ? ''
        : (isOnline! ? ' · En línea' : ' · Sin respuesta');
    return '$nombre ($ipAddress)$status';
  }

  factory MikrotikOption.fromJson(Map<String, dynamic> json) {
    return MikrotikOption(
      id: _asInt(json['id']),
      nombre: _asString(json['nombre'], 'MikroTik'),
      ipAddress: _asString(json['ip_address']),
      puertoApi: _asInt(json['puerto_api'], 8728),
      activo: _asInt(json['activo'], 1) == 1,
      isOnline: _asNullableBool(json['is_online']),
    );
  }
}

class InfraOption {
  final int id;
  final String nombre;
  final String? extra;
  final int? totalPuertos;
  final int? puertosLibres;

  const InfraOption({
    required this.id,
    required this.nombre,
    this.extra,
    this.totalPuertos,
    this.puertosLibres,
  });

  String get displayLabel {
    if (puertosLibres != null && totalPuertos != null) {
      return '$nombre ($puertosLibres/$totalPuertos libres)';
    }
    return nombre;
  }

  factory InfraOption.fromJson(Map<String, dynamic> json) {
    return InfraOption(
      id: _asInt(json['id']),
      nombre: _asString(
        json['nombre'],
        _asString(json['nombre_ap'], _asString(json['codigo'], 'Elemento')),
      ),
      extra: json['ip_address']?.toString() ??
          json['ip']?.toString() ??
          json['ubicacion']?.toString(),
      totalPuertos: _asNullableInt(json['total_puertos']),
      puertosLibres: _asNullableInt(json['puertos_libres']),
    );
  }
}

class CatalogosInstalacion {
  final bool filtradoPorComunidad;
  final int? idComunidad;
  final String nombreComunidad;
  final int? idPaqueteContrato;
  final int? diaCorteContrato;
  final List<PaqueteOption> paquetesPppoe;
  final List<PaqueteOption> paquetesSimpleQueue;
  final List<MikrotikOption> mikrotiks;
  final List<MikrotikOption> mikrotiksPppoe;
  final List<InfraOption> antenas;
  final List<InfraOption> cajasNap;
  final List<int> puertosDisponibles;

  const CatalogosInstalacion({
    required this.filtradoPorComunidad,
    this.idComunidad,
    this.nombreComunidad = '',
    this.idPaqueteContrato,
    this.diaCorteContrato,
    this.paquetesPppoe = const [],
    this.paquetesSimpleQueue = const [],
    this.mikrotiks = const [],
    this.mikrotiksPppoe = const [],
    this.antenas = const [],
    this.cajasNap = const [],
    this.puertosDisponibles = const [],
  });

  factory CatalogosInstalacion.fromJson(Map<String, dynamic> root) {
    final data = _asMap(root['data']);
    final contrato = _asMap(data['contrato']);

    List<T> parseList<T>(Object? raw, T Function(Map<String, dynamic>) mapper) {
      if (raw is! List) return const [];
      return raw.map((item) => mapper(_asMap(item))).toList();
    }

    final puertosRaw = data['puertos_disponibles'];
    final puertos = <int>[];
    if (puertosRaw is List) {
      for (final p in puertosRaw) {
        if (p is Map) {
          final map = _asMap(p);
          final numPuerto = _asNullableInt(map['puerto']);
          final ocupado = _asNullableBool(map['ocupado']) ?? false;
          final disponible = _asNullableBool(map['disponible']) ?? !ocupado;
          if (numPuerto != null && disponible && !ocupado) {
            puertos.add(numPuerto);
          }
        } else {
          final parsed = _asNullableInt(p);
          if (parsed != null) puertos.add(parsed);
        }
      }
    }

    return CatalogosInstalacion(
      filtradoPorComunidad:
          _asNullableBool(data['filtrado_por_comunidad']) ?? false,
      idComunidad: _asNullableInt(data['id_comunidad']) ??
          _asNullableInt(contrato['id_comunidad']),
      nombreComunidad: _asString(contrato['nombre_comunidad']),
      idPaqueteContrato: _asNullableInt(contrato['id_paquete']),
      diaCorteContrato: _asNullableInt(contrato['dia_corte']),
      paquetesPppoe: parseList(data['paquetes_pppoe'], PaqueteOption.fromJson),
      paquetesSimpleQueue:
          parseList(data['paquetes_simple_queue'], PaqueteOption.fromJson),
      mikrotiks: parseList(data['mikrotiks'], MikrotikOption.fromJson),
      mikrotiksPppoe:
          parseList(data['mikrotiks_pppoe'], MikrotikOption.fromJson),
      antenas: parseList(data['antenas'], InfraOption.fromJson),
      cajasNap: parseList(data['cajas_nap'], InfraOption.fromJson),
      puertosDisponibles: puertos,
    );
  }
}

class InstalarContratoResult {
  final int idContrato;
  final String folio;
  final String mensaje;
  final String estadoContrato;
  final String fechaInstalacionReal;
  final String numeroCliente;
  final String proximoPago;
  final String nombreMikrotik;
  final bool mikrotikSincronizado;
  final String mikrotikMensaje;
  final bool whatsappSuccess;
  final String whatsappMsg;
  final int totalEvidencias;
  final List<TicketEvidence> evidencias;

  const InstalarContratoResult({
    required this.idContrato,
    required this.folio,
    required this.mensaje,
    required this.estadoContrato,
    required this.fechaInstalacionReal,
    required this.numeroCliente,
    required this.proximoPago,
    required this.nombreMikrotik,
    required this.mikrotikSincronizado,
    required this.mikrotikMensaje,
    required this.whatsappSuccess,
    required this.whatsappMsg,
    required this.totalEvidencias,
    this.evidencias = const [],
  });

  factory InstalarContratoResult.fromJson(Map<String, dynamic> root) {
    final data = _asMap(root['data']);
    final cliente = _asMap(data['cliente']);
    final mikrotik = _asMap(data['mikrotik']);
    final whatsapp = _asMap(data['whatsapp_bienvenida']);
    final rawEvidencias = data['evidencias'];

    return InstalarContratoResult(
      idContrato: _asInt(data['id_contrato']),
      folio: _asString(data['folio']),
      mensaje: _asString(
        root['mensaje'],
        'Instalación completada exitosamente.',
      ),
      estadoContrato: _asString(data['estado_contrato'], 'instalado'),
      fechaInstalacionReal: _asString(data['fecha_instalacion_real']),
      numeroCliente: _asString(
        cliente['numero_cliente'],
        _asString(cliente['id_cliente']),
      ),
      proximoPago: _asString(cliente['proximo_pago']),
      nombreMikrotik: _asString(cliente['nombre_mikrotik']),
      mikrotikSincronizado: _asNullableBool(mikrotik['sincronizado']) ?? false,
      mikrotikMensaje: _asString(mikrotik['mensaje']),
      whatsappSuccess: _asNullableBool(whatsapp['success']) ?? false,
      whatsappMsg: _asString(whatsapp['msg']),
      totalEvidencias: _asInt(data['total_evidencias']),
      evidencias: rawEvidencias is List
          ? rawEvidencias.map(TicketEvidence.fromDynamic).toList()
          : const [],
    );
  }
}

