import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../helpers/app_logger.dart';
import '../models/app_settings.dart';
import '../models/contrato_models.dart';
import '../models/inicio_dashboard.dart';
import '../models/ticket_models.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';
import 'contrato_detail_screen.dart';
import 'ticket_detail_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    required this.settingsListenable,
    required this.refreshSignal,
    required this.onOpenAjustes,
    required this.onOpenTickets,
    required this.onOpenContratos,
    required this.onDataChanged,
  });

  final ValueListenable<AppSettings?> settingsListenable;
  final ValueListenable<int> refreshSignal;
  final VoidCallback onOpenAjustes;
  final VoidCallback onOpenTickets;
  final VoidCallback onOpenContratos;
  final VoidCallback onDataChanged;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  InicioDashboard? _dashboard;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    widget.settingsListenable.addListener(_handleExternalUpdate);
    widget.refreshSignal.addListener(_handleExternalUpdate);
    if (widget.settingsListenable.value != null) {
      unawaited(_loadDashboard());
    }
  }

  @override
  void dispose() {
    widget.settingsListenable.removeListener(_handleExternalUpdate);
    widget.refreshSignal.removeListener(_handleExternalUpdate);
    super.dispose();
  }

  void _handleExternalUpdate() {
    if (!mounted) return;
    final settings = widget.settingsListenable.value;
    if (settings == null) {
      setState(() {
        _dashboard = null;
        _errorMessage = null;
        _isLoading = false;
      });
    } else {
      unawaited(_loadDashboard(silent: _dashboard != null));
    }
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await TecnicoApiService.fetchInicio(settings);
      if (!mounted) return;
      setState(() {
        _dashboard = data;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _errorMessage = err.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No se pudo cargar el resumen de inicio.';
        _isLoading = false;
      });
    }
  }

  String _formatShortDate(String raw) {
    final dt = TicketItem.parseApiDateTime(raw);
    if (dt == null) return raw;
    return DateFormat('d MMM · HH:mm', 'es').format(dt);
  }

  Future<void> _openUrgentTicket(UrgentTicketItem urgent) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    await AppLogger.info(
      category: 'inicio',
      action: 'Abrir ticket urgente',
      message: 'Abriendo ticket #${urgent.id} desde Inicio.',
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TicketDetailScreen(
          settings: settings,
          initialTicket: TicketItem.fromUrgent(urgent),
          onTicketResolved: widget.onDataChanged,
        ),
      ),
    );
  }

  Future<void> _openUpcomingInstallation(UpcomingInstallationItem item) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    await AppLogger.info(
      category: 'inicio',
      action: 'Abrir próxima instalación',
      message: 'Abriendo contrato #${item.id} (${item.folio}) desde Inicio.',
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ContratoDetailScreen(
          settings: settings,
          initialContrato: ContratoItem.fromUpcoming(item),
          onContratoUpdated: widget.onDataChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settingsListenable.value;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Inicio'),
            trailing: settings != null
                ? CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _loadDashboard(),
                    child: const Icon(CupertinoIcons.refresh, size: 20),
                  )
                : null,
          ),
          if (settings != null)
            CupertinoSliverRefreshControl(
              onRefresh: () => _loadDashboard(silent: true),
            ),
          if (settings == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: IosEmptyState(
                icon: CupertinoIcons.gear_alt_fill,
                title: 'Configura tu conexión',
                subtitle:
                    'Ingresa tu URL base, token, subdominio e ID técnico en Ajustes para ver tus órdenes del día.',
                actionLabel: 'Ir a Ajustes',
                onAction: widget.onOpenAjustes,
              ),
            )
          else if (_isLoading && _dashboard == null)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CupertinoActivityIndicator(radius: 14)),
            )
          else if (_errorMessage != null && _dashboard == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: IosEmptyState(
                icon: CupertinoIcons.wifi_exclamationmark,
                title: 'No se pudo cargar Inicio',
                subtitle: _errorMessage!,
                actionLabel: 'Reintentar',
                onAction: _loadDashboard,
              ),
            )
          else if (_dashboard != null)
            SliverSafeArea(
              top: false,
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CupertinoColors.systemOrange
                              .resolveFrom(context)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(fontSize: 13, color: labelColor),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hola, ${_dashboard!.tecnico.nombreUsuario.isEmpty ? 'Técnico' : _dashboard!.tecnico.nombreUsuario}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.4,
                                  color: labelColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_dashboard!.subdominio} · ID ${_dashboard!.tecnico.id}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                title: 'Pendientes',
                                value: _dashboard!
                                    .resumenGeneral.totalOrdenesPendientes
                                    .toString(),
                                subtitle: 'Órdenes activas',
                                icon: CupertinoIcons.clock_fill,
                                color: CupertinoColors.systemOrange,
                                onTap: widget.onOpenTickets,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                title: 'Tickets',
                                value: _dashboard!.tickets.pendientes.toString(),
                                subtitle: _dashboard!.tickets.emergencia > 0
                                    ? '${_dashboard!.tickets.emergencia} emergencia'
                                    : '${_dashboard!.tickets.resuelto} resueltos',
                                icon: CupertinoIcons.ticket_fill,
                                color: _dashboard!.tickets.emergencia > 0
                                    ? CupertinoColors.systemRed
                                    : CupertinoColors.systemBlue,
                                onTap: widget.onOpenTickets,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricCard(
                                title: 'Contratos',
                                value:
                                    _dashboard!.contratos.pendiente.toString(),
                                subtitle:
                                    '${_dashboard!.contratos.instalado} instalados',
                                icon: CupertinoIcons.doc_text_fill,
                                color: CupertinoColors.systemIndigo,
                                onTap: widget.onOpenContratos,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MetricCard(
                                title: 'Completados',
                                value: _dashboard!
                                    .resumenGeneral.totalCompletados
                                    .toString(),
                                subtitle: 'Tickets y contratos',
                                icon: CupertinoIcons.check_mark_circled_solid,
                                color: CupertinoColors.systemGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('TICKETS URGENTES'),
                    children: _dashboard!.ticketsUrgentes.isEmpty
                        ? [
                            CupertinoListTile(
                              title: Text(
                                'Sin tickets urgentes',
                                style: TextStyle(color: secondaryColor),
                              ),
                            ),
                          ]
                        : _dashboard!.ticketsUrgentes.map((urgent) {
                            final style = TicketPriorityStyle.fromPrioridad(
                              urgent.prioridad,
                            );
                            return CupertinoListTile.notched(
                              leading: IosIconBadge(
                                icon: style.icon,
                                backgroundColor: style.color,
                              ),
                              title: Text(
                                '#${urgent.id} · ${urgent.nombreCliente}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${urgent.descripcion}\n${_formatShortDate(urgent.fechaInicio)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const CupertinoListTileChevron(),
                              onTap: () => _openUrgentTicket(urgent),
                            );
                          }).toList(),
                  ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('PRÓXIMAS INSTALACIONES'),
                    children: _dashboard!.proximasInstalaciones.isEmpty
                        ? [
                            CupertinoListTile(
                              title: Text(
                                'Sin instalaciones programadas',
                                style: TextStyle(color: secondaryColor),
                              ),
                            ),
                          ]
                        : _dashboard!.proximasInstalaciones.map((item) {
                            return CupertinoListTile.notched(
                              leading: const IosIconBadge(
                                icon: CupertinoIcons.wifi,
                                backgroundColor: CupertinoColors.systemIndigo,
                              ),
                              title: Text(
                                item.nombreCompleto,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${item.nombreComunidad} · ${item.nombrePaquete}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              additionalInfo: Text(
                                item.fechaInstalacionProgramada,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: secondaryColor,
                                ),
                              ),
                              trailing: const CupertinoListTileChevron(),
                              onTap: () => _openUpcomingInstallation(item),
                            );
                          }).toList(),
                  ),
                  const SizedBox(height: 28),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final resolvedAccent = CupertinoDynamicColor.resolve(color, context);

    final content = Container(
      height: 112,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IosIconBadge(
                icon: icon,
                backgroundColor: resolvedAccent,
                size: 32,
                iconSize: 18,
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  letterSpacing: -0.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: labelColor,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: labelColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}
