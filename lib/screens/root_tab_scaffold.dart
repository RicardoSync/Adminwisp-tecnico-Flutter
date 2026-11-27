import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../data/local_database.dart';
import '../helpers/app_logger.dart';
import '../models/app_settings.dart';
import 'ajustes_screen.dart';
import 'contratos_screen.dart';
import 'inicio_screen.dart';
import 'tickets_screen.dart';

class RootTabScaffold extends StatefulWidget {
  const RootTabScaffold({super.key});

  @override
  State<RootTabScaffold> createState() => _RootTabScaffoldState();
}

class _RootTabScaffoldState extends State<RootTabScaffold>
    with WidgetsBindingObserver {
  static const List<String> _tabNames = [
    'Inicio',
    'Tickets',
    'Contratos',
    'Ajustes',
  ];

  final CupertinoTabController _tabController = CupertinoTabController();
  final ValueNotifier<AppSettings?> _settingsNotifier =
      ValueNotifier<AppSettings?>(null);
  final ValueNotifier<int> _refreshSignal = ValueNotifier<int>(0);

  int _lastTabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadInitialSettings());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _settingsNotifier.dispose();
    _refreshSignal.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(
      AppLogger.info(
        category: 'ciclo_vida',
        action: 'Estado de aplicación',
        message: 'La aplicación cambió al estado: ${state.name}.',
      ),
    );
  }

  Future<void> _loadInitialSettings() async {
    try {
      final saved = await LocalDatabase.instance.getSettings();
      _settingsNotifier.value = saved;
      await AppLogger.info(
        category: 'sistema',
        action: 'Inicio de aplicación',
        message: saved == null
            ? 'Aplicación iniciada sin configuración guardada.'
            : 'Aplicación iniciada con configuración activa (${saved.subdomain}).',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'base_datos',
        action: 'Cargar configuración inicial',
        message: 'Error al leer la configuración local al iniciar.',
        error: err,
        stackTrace: stack,
      );
    }
  }

  void _onTabSelected(int index) {
    if (index == _lastTabIndex) return;
    final previous = _tabNames[_lastTabIndex];
    final current = _tabNames[index];
    _lastTabIndex = index;

    unawaited(
      AppLogger.info(
        category: 'navegacion',
        action: 'Cambio de pestaña',
        message: 'Navegación de $previous a $current.',
      ),
    );
  }

  void _switchToTab(int index) {
    if (_tabController.index != index) {
      _tabController.index = index;
      _onTabSelected(index);
    }
  }

  void _notifyDataChanged() {
    _refreshSignal.value++;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      controller: _tabController,
      tabBar: CupertinoTabBar(
        onTap: _onTabSelected,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.house),
            activeIcon: Icon(CupertinoIcons.house_fill),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.ticket),
            activeIcon: Icon(CupertinoIcons.ticket_fill),
            label: 'Tickets',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.doc_text),
            activeIcon: Icon(CupertinoIcons.doc_text_fill),
            label: 'Contratos',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.gear),
            activeIcon: Icon(CupertinoIcons.gear_solid),
            label: 'Ajustes',
          ),
        ],
      ),
      tabBuilder: (context, index) {
        return CupertinoTabView(
          builder: (context) {
            switch (index) {
              case 0:
                return InicioScreen(
                  settingsListenable: _settingsNotifier,
                  refreshSignal: _refreshSignal,
                  onOpenAjustes: () => _switchToTab(3),
                  onOpenTickets: () => _switchToTab(1),
                  onOpenContratos: () => _switchToTab(2),
                  onDataChanged: _notifyDataChanged,
                );
              case 1:
                return TicketsScreen(
                  settingsListenable: _settingsNotifier,
                  refreshSignal: _refreshSignal,
                  onOpenAjustes: () => _switchToTab(3),
                  onDataChanged: _notifyDataChanged,
                );
              case 2:
                return ContratosScreen(
                  settingsListenable: _settingsNotifier,
                  refreshSignal: _refreshSignal,
                  onOpenAjustes: () => _switchToTab(3),
                  onDataChanged: _notifyDataChanged,
                );
              case 3:
                return AjustesScreen(
                  settingsNotifier: _settingsNotifier,
                );
              default:
                return InicioScreen(
                  settingsListenable: _settingsNotifier,
                  refreshSignal: _refreshSignal,
                  onOpenAjustes: () => _switchToTab(3),
                  onOpenTickets: () => _switchToTab(1),
                  onOpenContratos: () => _switchToTab(2),
                  onDataChanged: _notifyDataChanged,
                );
            }
          },
        );
      },
    );
  }
}
