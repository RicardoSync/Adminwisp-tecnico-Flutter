import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../helpers/app_logger.dart';
import '../models/app_settings.dart';
import '../models/contrato_models.dart';
import '../models/inicio_dashboard.dart';
import '../models/ticket_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class TecnicoApiService {
  TecnicoApiService._();

  static const Duration _timeout = Duration(seconds: 25);

  static Uri _buildUri(
    AppSettings settings,
    String endpointPath, [
    Map<String, String>? queryParameters,
  ]) {
    var base = settings.baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final normalizedPath =
        endpointPath.startsWith('/') ? endpointPath : '/$endpointPath';
    final uri = Uri.parse('$base$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        ...queryParameters,
      },
    );
  }

  static Map<String, String> _authHeaders(AppSettings settings) {
    return {
      'Accept': 'application/json',
      'X-Subdomain': settings.subdomain.trim(),
      'X-Token': settings.securityToken.trim(),
    };
  }

  static Map<String, String> _authParams(AppSettings settings) {
    return {
      'subdominio': settings.subdomain.trim(),
      'token': settings.securityToken.trim(),
      'id_tecnico': settings.technicianUserId.toString(),
    };
  }

  static Map<String, dynamic> _parseAndValidateResponse({
    required int statusCode,
    required String body,
    required String endpointName,
  }) {
    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        json = decoded;
      } else {
        throw const FormatException('La respuesta JSON no es un objeto.');
      }
    } catch (_) {
      throw ApiException(
        'Respuesta inválida del servidor ($endpointName, HTTP $statusCode).',
        statusCode: statusCode,
      );
    }

    final apiError =
        (json['error'] ?? json['mensaje'] ?? json['message'])?.toString();

    if (statusCode == 401) {
      throw ApiException(
        apiError ?? 'Token o credenciales inválidas. Verifica tus Ajustes.',
        statusCode: statusCode,
      );
    }
    if (statusCode == 403) {
      throw ApiException(
        apiError ?? 'Acceso denegado para este técnico.',
        statusCode: statusCode,
      );
    }
    if (statusCode == 404) {
      throw ApiException(
        apiError ?? 'Recurso o subdominio no encontrado.',
        statusCode: statusCode,
      );
    }
    if (statusCode < 200 || statusCode >= 300 || json['success'] == false) {
      throw ApiException(
        apiError ?? 'El servidor respondió con error (HTTP $statusCode).',
        statusCode: statusCode,
      );
    }

    return json;
  }

  static Future<InicioDashboard> fetchInicio(AppSettings settings) async {
    const endpoint = '/api/api_tecnico_inicio_v2.php';
    final uri = _buildUri(settings, endpoint, _authParams(settings));

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'inicio',
      );
      final dashboard = InicioDashboard.fromJson(json);

      await AppLogger.success(
        category: 'api',
        action: 'Cargar inicio',
        message:
            'Inicio cargado (${dashboard.resumenGeneral.ticketsPendientes} tickets pendientes, ${dashboard.resumenGeneral.contratosPendientes} contratos pendientes).',
      );
      return dashboard;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error en inicio',
        message: err.message,
        details: 'Endpoint: $endpoint\nHTTP: ${err.statusCode}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera en inicio',
        message: 'La conexión tardó demasiado al cargar Inicio.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'Tiempo de espera agotado. Verifica tu conexión a internet.',
      );
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión en inicio',
        message: 'No se pudo conectar con el servidor.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica la URL base y tu red.',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Fallo inesperado en inicio',
        message: 'Ocurrió un error inesperado al consultar Inicio.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<TicketsListResponse> fetchTickets(
    AppSettings settings, {
    TicketEstadoFilter estado = TicketEstadoFilter.todos,
    String? buscar,
  }) async {
    const endpoint = '/api/api_tecnico_tickets_v2.php';
    final params = <String, String>{
      ..._authParams(settings),
      'estado': estado.apiValue,
    };
    if (buscar != null && buscar.trim().isNotEmpty) {
      params['buscar'] = buscar.trim();
    }

    final uri = _buildUri(settings, endpoint, params);

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'tickets',
      );
      final result = TicketsListResponse.fromJson(json);

      await AppLogger.success(
        category: 'api',
        action: 'Cargar tickets',
        message:
            'Se cargaron ${result.tickets.length} tickets (estado: ${estado.apiValue}).',
      );
      return result;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error en tickets',
        message: err.message,
        details: 'Endpoint: $endpoint\nEstado: ${estado.apiValue}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera en tickets',
        message: 'La consulta de tickets tardó demasiado.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'Tiempo de espera agotado al cargar los tickets.',
      );
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión en tickets',
        message: 'No se pudo conectar con el servidor para cargar tickets.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Fallo inesperado en tickets',
        message: 'Error inesperado al cargar los tickets.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<TicketItem> fetchTicketDetail(
    AppSettings settings, {
    required int ticketId,
  }) async {
    const endpoint = '/api/api_tecnico_ticket_detalle_v2.php';
    final uri = _buildUri(settings, endpoint, {
      ..._authParams(settings),
      'id_ticket': ticketId.toString(),
    });

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'detalle_ticket',
      );

      final data = json['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException('No se recibieron los detalles del ticket.');
      }

      final detail = TicketItem.fromJson(data);
      await AppLogger.success(
        category: 'api',
        action: 'Detalle de ticket',
        message: 'Detalle cargado para el ticket #$ticketId.',
      );
      return detail;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error detalle ticket',
        message: err.message,
        details: 'Ticket #$ticketId\nHTTP: ${err.statusCode}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera detalle ticket',
        message: 'Tiempo de espera agotado al consultar el ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('Tiempo de espera agotado al cargar el detalle.');
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión detalle ticket',
        message: 'Sin conexión al consultar el ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('No se pudo conectar con el servidor.');
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Error inesperado detalle ticket',
        message: 'Fallo inesperado al consultar el ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<ResolveTicketResult> resolveTicket(
    AppSettings settings, {
    required int ticketId,
    required String solucion,
    required List<String> imagePaths,
  }) async {
    if (imagePaths.isEmpty) {
      await AppLogger.warning(
        category: 'tickets',
        action: 'Validación al resolver ticket',
        message:
            'Intento de resolver ticket #$ticketId sin adjuntar imagen de evidencia.',
      );
      throw const ApiException(
        'Debes adjuntar al menos 1 fotografía de evidencia para resolver el ticket.',
      );
    }

    const endpoint = '/api/api_tecnico_ticket_resolver_v2.php';
    final uri = _buildUri(settings, endpoint);

    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(_authHeaders(settings))
        ..fields.addAll({
          ..._authParams(settings),
          'id_ticket': ticketId.toString(),
          if (solucion.trim().isNotEmpty) 'solucion': solucion.trim(),
        });

      for (final path in imagePaths) {
        request.files.add(await http.MultipartFile.fromPath('evidencias[]', path));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'resolver_ticket',
      );
      final result = ResolveTicketResult.fromJson(json);

      await AppLogger.success(
        category: 'tickets',
        action: 'Resolver ticket',
        message:
            'Ticket #$ticketId marcado como resuelto (${result.fotosSubidas} foto(s) subida(s)).',
        details: solucion.trim().isEmpty ? null : 'Solución: ${solucion.trim()}',
      );
      return result;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Error al resolver ticket',
        message: err.message,
        details: 'Ticket #$ticketId\nFotos: ${imagePaths.length}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Tiempo de espera al resolver ticket',
        message: 'Tiempo de espera agotado al subir evidencias del ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'La subida tardó demasiado. Verifica tu señal e intenta nuevamente.',
      );
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Sin conexión al resolver ticket',
        message: 'No se pudo conectar al servidor al resolver ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('Sin conexión con el servidor.');
    } catch (err, stack) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Error inesperado al resolver ticket',
        message: 'Error inesperado al resolver ticket #$ticketId.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<ContratosListResponse> fetchContratos(
    AppSettings settings, {
    ContratoEstadoFilter estado = ContratoEstadoFilter.todos,
    String? buscar,
  }) async {
    const endpoint = '/api/api_tecnico_contratos_v2.php';
    final params = <String, String>{
      ..._authParams(settings),
      'estado': estado.apiValue,
    };
    if (buscar != null && buscar.trim().isNotEmpty) {
      params['buscar'] = buscar.trim();
    }

    final uri = _buildUri(settings, endpoint, params);

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'contratos',
      );
      final result = ContratosListResponse.fromJson(json);

      await AppLogger.success(
        category: 'api',
        action: 'Cargar contratos',
        message:
            'Se cargaron ${result.contratos.length} contratos (estado: ${estado.apiValue}).',
      );
      return result;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error en contratos',
        message: err.message,
        details: 'Endpoint: $endpoint\nEstado: ${estado.apiValue}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera en contratos',
        message: 'La consulta de contratos tardó demasiado.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'Tiempo de espera agotado al cargar los contratos.',
      );
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión en contratos',
        message: 'No se pudo conectar con el servidor para cargar contratos.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Fallo inesperado en contratos',
        message: 'Error inesperado al cargar los contratos.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<ContratoItem> fetchContratoDetail(
    AppSettings settings, {
    required int contratoId,
  }) async {
    const endpoint = '/api/api_tecnico_contratos_v2.php';
    final uri = _buildUri(settings, endpoint, {
      ..._authParams(settings),
      'id_contrato': contratoId.toString(),
    });

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'detalle_contrato',
      );

      final data = json['data'];
      Map<String, dynamic>? itemMap;
      if (data is Map<String, dynamic>) {
        itemMap = data;
      } else if (data is List && data.isNotEmpty && data.first is Map) {
        itemMap = (data.first as Map).map((k, v) => MapEntry(k.toString(), v));
      }

      if (itemMap == null) {
        throw const ApiException('No se recibieron los detalles del contrato.');
      }

      final detail = ContratoItem.fromJson(itemMap);
      await AppLogger.success(
        category: 'api',
        action: 'Detalle de contrato',
        message: 'Detalle cargado para el contrato #$contratoId.',
      );
      return detail;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error detalle contrato',
        message: err.message,
        details: 'Contrato #$contratoId\nHTTP: ${err.statusCode}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera detalle contrato',
        message: 'Tiempo de espera agotado al consultar contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('Tiempo de espera agotado al cargar el detalle.');
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión detalle contrato',
        message: 'Sin conexión al consultar contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('No se pudo conectar con el servidor.');
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Error inesperado detalle contrato',
        message: 'Fallo inesperado al consultar contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<CatalogosInstalacion> fetchCatalogosInstalacion(
    AppSettings settings, {
    required int contratoId,
    bool verificarEstado = true,
    int? idCajaNap,
  }) async {
    const endpoint = '/api/api_tecnico_catalogos_instalacion_v2.php';
    final params = <String, String>{
      ..._authParams(settings),
      'id_contrato': contratoId.toString(),
      'verificar_estado': verificarEstado ? '1' : '0',
      if (idCajaNap != null) 'id_caja_nap': idCajaNap.toString(),
    };
    final uri = _buildUri(settings, endpoint, params);

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'catalogos_instalacion',
      );
      final catalogos = CatalogosInstalacion.fromJson(json);

      await AppLogger.success(
        category: 'api',
        action: 'Catálogos de instalación',
        message:
            'Catálogos cargados para contrato #$contratoId (PPPoE: ${catalogos.paquetesPppoe.length}, SimpleQueue: ${catalogos.paquetesSimpleQueue.length}, MikroTiks: ${catalogos.mikrotiks.length}).',
      );
      return catalogos;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'api',
        action: 'Error catálogos instalación',
        message: err.message,
        details: 'Contrato #$contratoId\nHTTP: ${err.statusCode}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Tiempo de espera catálogos',
        message: 'Tiempo de espera agotado al consultar catálogos.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('Tiempo de espera agotado al cargar catálogos.');
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Sin conexión catálogos',
        message: 'Sin conexión al consultar catálogos de instalación.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('No se pudo conectar con el servidor.');
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Error inesperado catálogos',
        message: 'Fallo inesperado al cargar catálogos de instalación.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }

  static Future<String> fetchSiguienteIp(
    AppSettings settings, {
    int? idMikrotik,
    int? idPaquete,
  }) async {
    const endpoint = '/api/api_tecnico_catalogos_instalacion_v2.php';
    final params = <String, String>{
      ..._authParams(settings),
      'action': 'siguiente_ip',
      if (idMikrotik != null) 'id_mikrotik': idMikrotik.toString(),
      if (idPaquete != null) 'id_paquete': idPaquete.toString(),
    };
    final uri = _buildUri(settings, endpoint, params);

    try {
      final response = await http
          .get(uri, headers: _authHeaders(settings))
          .timeout(_timeout);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'siguiente_ip',
      );

      final data = json['data'];
      String? ip;
      if (data is Map) {
        ip = (data['ip_sugerida'] ??
                data['siguiente_ip'] ??
                data['ip'] ??
                data['ip_cliente'])
            ?.toString();
      }
      ip ??= (json['ip_sugerida'] ?? json['siguiente_ip'] ?? json['ip'])
          ?.toString();

      if (ip == null || ip.trim().isEmpty) {
        throw const ApiException('No hay una IP libre sugerida disponible.');
      }

      await AppLogger.success(
        category: 'api',
        action: 'Sugerir IP libre',
        message: 'IP libre sugerida: ${ip.trim()}.',
      );
      return ip.trim();
    } on ApiException catch (err) {
      await AppLogger.warning(
        category: 'api',
        action: 'Sin IP sugerida',
        message: err.message,
      );
      rethrow;
    } catch (err, stack) {
      await AppLogger.error(
        category: 'api',
        action: 'Error al sugerir IP',
        message: 'Error al consultar siguiente IP disponible.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('No se pudo obtener una IP sugerida: $err');
    }
  }

  static Future<InstalarContratoResult> instalarContrato(
    AppSettings settings, {
    required int contratoId,
    required String tipoConexion,
    required int idPaquete,
    int? idMikrotik,
    String? pppoeUsuario,
    String? pppoePassword,
    String? ipCliente,
    String? coordenadas,
    int? idAp,
    int? idCajaNap,
    int? puertoNap,
    String? observacionesInstalacion,
    required List<String> imagePaths,
  }) async {
    if (imagePaths.length < 3) {
      await AppLogger.warning(
        category: 'contratos',
        action: 'Validación al instalar contrato',
        message:
            'Intento de instalar contrato #$contratoId con solo ${imagePaths.length} foto(s) (mínimo 3).',
      );
      throw const ApiException(
        'Debes adjuntar mínimo 3 fotografías de instalación.',
      );
    }

    const endpoint = '/api/api_tecnico_contrato_instalar_v2.php';
    final uri = _buildUri(settings, endpoint);

    try {
      final fields = <String, String>{
        ..._authParams(settings),
        'id_contrato': contratoId.toString(),
        'tipo_conexion': tipoConexion,
        'id_paquete': idPaquete.toString(),
      };

      if (idMikrotik != null) {
        fields['id_mikrotik'] = idMikrotik.toString();
      }
      if (tipoConexion == 'pppoe') {
        if (pppoeUsuario != null && pppoeUsuario.trim().isNotEmpty) {
          fields['pppoe_usuario'] = pppoeUsuario.trim();
        }
        if (pppoePassword != null && pppoePassword.trim().isNotEmpty) {
          fields['pppoe_password'] = pppoePassword.trim();
        }
        // En PPPoE, si ip_cliente viene vacío NO se envía para que MikroTik asigne del pool.
        if (ipCliente != null && ipCliente.trim().isNotEmpty) {
          fields['ip_cliente'] = ipCliente.trim();
        }
      } else {
        if (ipCliente != null && ipCliente.trim().isNotEmpty) {
          fields['ip_cliente'] = ipCliente.trim();
        }
      }

      if (coordenadas != null && coordenadas.trim().isNotEmpty) {
        fields['coordenadas'] = coordenadas.trim();
      }
      if (idAp != null) {
        fields['id_ap'] = idAp.toString();
      }
      if (idCajaNap != null) {
        fields['id_caja_nap'] = idCajaNap.toString();
      }
      if (puertoNap != null) {
        fields['puerto_nap'] = puertoNap.toString();
      }
      if (observacionesInstalacion != null &&
          observacionesInstalacion.trim().isNotEmpty) {
        fields['observaciones_instalacion'] = observacionesInstalacion.trim();
      }

      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(_authHeaders(settings))
        ..fields.addAll(fields);

      for (final path in imagePaths) {
        request.files.add(
          await http.MultipartFile.fromPath('evidencias[]', path),
        );
      }

      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);

      final json = _parseAndValidateResponse(
        statusCode: response.statusCode,
        body: response.body,
        endpointName: 'instalar_contrato',
      );
      final result = InstalarContratoResult.fromJson(json);

      await AppLogger.success(
        category: 'contratos',
        action: 'Instalar contrato',
        message:
            'Contrato #$contratoId instalado. Cliente #${result.numeroCliente}, próximo pago ${result.proximoPago}.',
        details:
            'MikroTik: ${result.mikrotikSincronizado ? 'OK' : 'Pendiente'} (${result.mikrotikMensaje})\nWhatsApp: ${result.whatsappSuccess ? 'OK' : 'No enviado'} (${result.whatsappMsg})',
      );
      return result;
    } on ApiException catch (err) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Error al instalar contrato',
        message: err.message,
        details:
            'Contrato #$contratoId\nTipo: $tipoConexion\nHTTP: ${err.statusCode}',
      );
      rethrow;
    } on TimeoutException catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Tiempo de espera al instalar',
        message:
            'Tiempo de espera agotado al instalar el contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException(
        'La instalación tardó demasiado en responder. Verifica tu conexión.',
      );
    } on SocketException catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Sin conexión al instalar',
        message: 'Sin conexión al instalar contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw const ApiException('Sin conexión con el servidor.');
    } catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Error inesperado al instalar',
        message: 'Error inesperado al instalar contrato #$contratoId.',
        error: err,
        stackTrace: stack,
      );
      throw ApiException('Error inesperado: $err');
    }
  }
}

