import 'package:adminwisp_tecnico/main.dart';
import 'package:adminwisp_tecnico/models/app_log.dart';
import 'package:adminwisp_tecnico/models/app_settings.dart';
import 'package:adminwisp_tecnico/models/contrato_models.dart';
import 'package:adminwisp_tecnico/models/inicio_dashboard.dart';
import 'package:adminwisp_tecnico/models/ticket_models.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('AppSettings siempre conserva el id singleton 1', () {
    final settings = AppSettings(
      baseUrl: ' https://miwispro.net/ ',
      securityToken: ' abc123 ',
      subdomain: ' demo ',
      technicianUserId: 5,
      updatedAt: DateTime(2026, 11, 27, 12, 0),
    );
    final map = settings.toMap();
    expect(map['id'], 1);
    expect(map['base_url'], 'https://miwispro.net/');
    expect(map['security_token'], 'abc123');
    expect(map['subdomain'], 'demo');
    expect(map['technician_user_id'], 5);
  });

  test('AppLog formatea la clave de fecha YYYY-MM-DD correctamente', () {
    final key = AppLog.formatDateKey(DateTime(2026, 3, 7, 15, 45));
    expect(key, '2026-03-07');
  });

  test('GeoCoordinates acepta solo lat,lng válidos y rechaza direcciones', () {
    final valid = GeoCoordinates.tryParse(' 23.8611 , -103.3922 ');
    expect(valid, isNotNull);
    expect(valid!.latitude, 23.8611);
    expect(valid.longitude, -103.3922);

    expect(GeoCoordinates.tryParse('Calle Hidalgo #45'), isNull);
    expect(GeoCoordinates.tryParse('0,0'), isNull);
    expect(GeoCoordinates.tryParse(''), isNull);
  });

  test('TicketsListResponse ordena del más reciente al más viejo', () {
    final response = TicketsListResponse.fromJson({
      'success': true,
      'filtro': 'todos',
      'total': 3,
      'conteos': {'total': 3, 'pendientes': 3},
      'data': [
        {
          'id': 10,
          'prioridad': 'normal',
          'estado_simple': 'pendiente',
          'fecha_inicio': '2026-11-25 08:00:00',
          'descripcion': 'Viejo',
          'cliente': {'nombre_completo': 'Cliente A'},
        },
        {
          'id': 42,
          'prioridad': 'emergencia',
          'estado_simple': 'pendiente',
          'fecha_inicio': '2026-11-27 09:15:00',
          'descripcion': 'Más reciente',
          'cliente': {'nombre_completo': 'Cliente C'},
        },
        {
          'id': 25,
          'prioridad': 'prioridad',
          'estado_simple': 'pendiente',
          'fecha_inicio': '2026-11-26 14:30:00',
          'descripcion': 'Intermedio',
          'cliente': {'nombre_completo': 'Cliente B'},
        },
      ],
    });

    expect(response.tickets.map((t) => t.id).toList(), [42, 25, 10]);
  });

  test('InicioDashboard parsea correctamente la respuesta del endpoint', () {
    final dashboard = InicioDashboard.fromJson({
      'success': true,
      'subdominio': 'demo',
      'data': {
        'tecnico': {'id': 5, 'nombre_usuario': 'tecnico_juan', 'rol': 'tecnico'},
        'resumen_general': {
          'total_ordenes_pendientes': 6,
          'tickets_pendientes': 4,
          'tickets_emergencia': 1,
          'contratos_pendientes': 2,
          'total_completados': 18,
        },
        'tickets': {'pendientes': 4, 'emergencia': 1, 'resuelto': 12, 'total': 16},
        'contratos': {'pendiente': 2, 'instalado': 6, 'total': 8},
        'tickets_urgentes': [],
        'proximas_instalaciones': [],
      },
    });

    expect(dashboard.tecnico.nombreUsuario, 'tecnico_juan');
    expect(dashboard.resumenGeneral.totalOrdenesPendientes, 6);
    expect(dashboard.tickets.emergencia, 1);
    expect(dashboard.contratos.pendiente, 2);
  });

  test('ContratosListResponse ordena del más reciente al más viejo', () {
    final response = ContratosListResponse.fromJson({
      'success': true,
      'filtro': 'todos',
      'total': 2,
      'conteos': {'pendiente': 2, 'instalado': 0, 'cancelado': 0, 'total': 2},
      'data': [
        {
          'id': 15,
          'folio': 'CNT-0015',
          'estado': 'pendiente',
          'nombre_completo': 'Cliente Viejo',
          'fecha_instalacion_programada': '2026-11-20',
        },
        {
          'id': 19,
          'folio': 'CNT-0019',
          'estado': 'pendiente',
          'nombre_completo': 'Carlos Méndez',
          'fecha_instalacion_programada': '2026-11-27',
          'is_pppoe_paquete': 1,
          'tipo_conexion_sugerido': 'pppoe',
        },
      ],
    });

    expect(response.contratos.map((c) => c.id).toList(), [19, 15]);
    expect(response.contratos.first.tipoConexionSugerido, 'pppoe');
  });

  test('CatalogosInstalacion parsea paquetes PPPoE, Simple Queue y MikroTiks', () {
    final catalogos = CatalogosInstalacion.fromJson({
      'success': true,
      'data': {
        'filtrado_por_comunidad': true,
        'id_comunidad': 3,
        'contrato': {'id': 19, 'id_comunidad': 3, 'id_paquete': 7},
        'paquetes_pppoe': [
          {
            'id': 7,
            'nombre_plan': 'Plan 50MB PPPoE',
            'velocidad_subida': '20M',
            'velocidad_bajada': '50M',
            'precio': '450.00',
            'is_pppoe': 1,
            'tipo_conexion': 'pppoe',
            'id_router': 2,
          },
        ],
        'paquetes_simple_queue': [
          {
            'id': 4,
            'nombre_plan': 'Plan 20MB Residencial',
            'velocidad_subida': '10M',
            'velocidad_bajada': '20M',
            'precio': '300.00',
            'is_pppoe': 0,
            'tipo_conexion': 'estatica',
          },
        ],
        'mikrotiks': [
          {'id': 2, 'nombre': 'Nodo Centro', 'ip_address': '10.0.0.1', 'is_online': true},
        ],
        'mikrotiks_pppoe': [
          {'id': 2, 'nombre': 'Nodo Centro', 'ip_address': '10.0.0.1', 'is_online': true},
        ],
        'cajas_nap': [
          {'id': 10, 'nombre': 'NAP Centro', 'total_puertos': 8, 'puertos_libres': 6},
        ],
        'puertos_disponibles': [
          {'puerto': 1, 'ocupado': true, 'disponible': false},
          {'puerto': 2, 'ocupado': false, 'disponible': true},
          {'puerto': 3, 'ocupado': false, 'disponible': true},
        ],
      },
    });

    expect(catalogos.filtradoPorComunidad, isTrue);
    expect(catalogos.paquetesPppoe.length, 1);
    expect(catalogos.paquetesPppoe.first.idRouter, 2);
    expect(catalogos.paquetesSimpleQueue.length, 1);
    expect(catalogos.mikrotiks.first.isOnline, isTrue);
    expect(catalogos.cajasNap.first.displayLabel, 'NAP Centro (6/8 libres)');
    expect(catalogos.puertosDisponibles, [2, 3]);
  });

  testWidgets('Renderiza la barra inferior Cupertino con las 4 pestañas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AdminWispTecnicoApp());
    await tester.pump();

    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Tickets'), findsOneWidget);
    expect(find.text('Contratos'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });
}
