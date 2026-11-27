import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../helpers/app_logger.dart';
import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/inicio_dashboard.dart';
import '../models/ticket_models.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';
import 'ticket_detail_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({
    super.key,
    required this.settingsListenable,
    required this.refreshSignal,
    required this.onOpenAjustes,
    required this.onDataChanged,
  });

  final ValueListenable<AppSettings?> settingsListenable;
  final ValueListenable<int> refreshSignal;
  final VoidCallback onOpenAjustes;
  final VoidCallback onDataChanged;

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  TicketEstadoFilter _selectedEstado = TicketEstadoFilter.todos;
  DateTime? _selectedDate;

  List<TicketItem> _allTickets = const [];
  TicketsCounts _conteos = const TicketsCounts();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    widget.settingsListenable.addListener(_handleExternalUpdate);
    widget.refreshSignal.addListener(_handleExternalUpdate);
    if (widget.settingsListenable.value != null) {
      unawaited(_loadTickets());
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    widget.settingsListenable.removeListener(_handleExternalUpdate);
    widget.refreshSignal.removeListener(_handleExternalUpdate);
    super.dispose();
  }

  void _handleExternalUpdate() {
    if (!mounted) return;
    final settings = widget.settingsListenable.value;
    if (settings == null) {
      setState(() {
        _allTickets = const [];
        _conteos = const TicketsCounts();
        _errorMessage = null;
        _isLoading = false;
      });
    } else {
      unawaited(_loadTickets(silent: _allTickets.isNotEmpty));
    }
  }

  Future<void> _loadTickets({bool silent = false}) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final response = await TecnicoApiService.fetchTickets(
        settings,
        estado: _selectedEstado,
        buscar: _searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _allTickets = response.tickets;
        _conteos = response.conteos;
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
        _errorMessage = 'No se pudieron cargar los tickets.';
        _isLoading = false;
      });
    }
  }

  List<TicketItem> get _filteredTickets {
    final List<TicketItem> list;
    if (_selectedDate == null) {
      list = List<TicketItem>.of(_allTickets);
    } else {
      final targetKey = AppLog.formatDateKey(_selectedDate!);
      list = _allTickets.where((t) => t.dateKey == targetKey).toList();
    }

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
    return list;
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        unawaited(_loadTickets(silent: true));
      }
    });
  }

  Future<void> _selectEstado(TicketEstadoFilter estado) async {
    if (estado == _selectedEstado) return;
    setState(() => _selectedEstado = estado);
    await AppLogger.info(
      category: 'tickets',
      action: 'Filtrar tickets por estado',
      message: 'Filtro de estado cambiado a: ${estado.label}.',
    );
    await _loadTickets();
  }

  Future<void> _showDatePicker() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime tempDate = _selectedDate ?? today;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupContext) {
        final bg = CupertinoColors.systemBackground.resolveFrom(popupContext);
        final sep = CupertinoColors.separator.resolveFrom(popupContext);
        return Container(
          height: 310,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: sep, width: 0.5)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () => Navigator.of(popupContext).pop(),
                        child: const Text('Cancelar'),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () {
                          Navigator.of(popupContext).pop();
                          setState(() => _selectedDate = null);
                          unawaited(
                            AppLogger.info(
                              category: 'tickets',
                              action: 'Limpiar filtro de fecha',
                              message:
                                  'Mostrando tickets de todas las fechas.',
                            ),
                          );
                        },
                        child: Text(
                          'Todas',
                          style: TextStyle(
                            color: CupertinoColors.secondaryLabel
                                .resolveFrom(popupContext),
                          ),
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () {
                          Navigator.of(popupContext).pop();
                          final picked = DateTime(
                            tempDate.year,
                            tempDate.month,
                            tempDate.day,
                          );
                          setState(() => _selectedDate = picked);
                          unawaited(
                            AppLogger.info(
                              category: 'tickets',
                              action: 'Filtrar tickets por fecha',
                              message:
                                  'Fecha seleccionada: ${AppLog.formatDateKey(picked)}.',
                            ),
                          );
                        },
                        child: const Text(
                          'Listo',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime:
                        tempDate.isAfter(today) ? today : tempDate,
                    minimumDate: DateTime(2024, 1, 1),
                    maximumDate: today,
                    onDateTimeChanged: (value) => tempDate = value,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDateLabel(DateTime date) {
    final formatted = DateFormat('EEE, d MMM yyyy', 'es').format(date);
    if (formatted.isEmpty) return formatted;
    return formatted[0].toUpperCase() + formatted.substring(1);
  }

  String _formatTicketTime(TicketItem ticket) {
    final dt = ticket.parsedFechaInicio;
    if (dt == null) return ticket.fechaInicio;
    return DateFormat('d MMM · HH:mm', 'es').format(dt);
  }

  Future<void> _openTicketDetail(TicketItem ticket) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    await AppLogger.info(
      category: 'tickets',
      action: 'Seleccionar ticket',
      message: 'Abriendo detalles del ticket #${ticket.id}.',
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TicketDetailScreen(
          settings: settings,
          initialTicket: ticket,
          onTicketResolved: widget.onDataChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settingsListenable.value;
    final visibleTickets = _filteredTickets;
    final cardBg =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: const Text('Tickets'),
              trailing: settings != null
                  ? CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _showDatePicker,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_selectedDate != null) ...[
                            Text(
                              DateFormat('d MMM', 'es').format(_selectedDate!),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.systemBlue
                                    .resolveFrom(context),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Icon(
                            _selectedDate == null
                                ? CupertinoIcons.calendar
                                : CupertinoIcons.calendar_today,
                            size: 22,
                          ),
                        ],
                      ),
                    )
                  : null,
            ),
            if (settings != null)
              CupertinoSliverRefreshControl(
                onRefresh: () => _loadTickets(silent: true),
              ),
            if (settings == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: IosEmptyState(
                  icon: CupertinoIcons.gear_alt_fill,
                  title: 'Sin configuración',
                  subtitle:
                      'Configura tu conexión en Ajustes para consultar y resolver tus tickets asignados.',
                  actionLabel: 'Ir a Ajustes',
                  onAction: widget.onOpenAjustes,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: CupertinoSearchTextField(
                    controller: _searchController,
                    placeholder: 'Buscar por ID, cliente o descripción',
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _loadTickets(silent: true),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: TicketEstadoFilter.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final filter = TicketEstadoFilter.values[index];
                      final selected = filter == _selectedEstado;
                      final count = _conteos.countForEstado(filter.apiValue);
                      return GestureDetector(
                        onTap: () => _selectEstado(filter),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? CupertinoColors.systemBlue
                                    .resolveFrom(context)
                                : cardBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${filter.label} ($count)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: selected
                                  ? CupertinoColors.white
                                  : labelColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (_isLoading && _allTickets.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CupertinoActivityIndicator(radius: 14)),
                )
              else if (_errorMessage != null && _allTickets.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: IosEmptyState(
                    icon: CupertinoIcons.wifi_exclamationmark,
                    title: 'No se pudieron cargar',
                    subtitle: _errorMessage!,
                    actionLabel: 'Reintentar',
                    onAction: _loadTickets,
                  ),
                )
              else if (visibleTickets.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: IosEmptyState(
                    icon: CupertinoIcons.ticket,
                    title: 'Sin tickets para mostrar',
                    subtitle: _selectedDate != null
                        ? 'No hay tickets para ${_formatDateLabel(_selectedDate!)} con el estado ${_selectedEstado.label.toLowerCase()}.'
                        : 'No se encontraron tickets con el filtro actual.',
                    actionLabel: _selectedDate != null ? 'Ver todas las fechas' : null,
                    onAction: _selectedDate != null
                        ? () => setState(() => _selectedDate = null)
                        : null,
                  ),
                )
              else
                SliverSafeArea(
                  top: false,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        CupertinoListSection.insetGrouped(
                          header: Text(
                            '${visibleTickets.length} ${visibleTickets.length == 1 ? 'TICKET' : 'TICKETS'} · MÁS RECIENTES PRIMERO',
                          ),
                          children: visibleTickets.map((ticket) {
                            final style = TicketPriorityStyle.fromPrioridad(
                              ticket.prioridad,
                            );
                            return CupertinoListTile.notched(
                              leading: IosIconBadge(
                                icon: style.icon,
                                backgroundColor: style.color,
                              ),
                              title: Text(
                                '#${ticket.id} · ${ticket.cliente.nombreCompleto}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${style.label} · ${_formatTicketTime(ticket)}\n${ticket.descripcion}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const CupertinoListTileChevron(),
                              onTap: () => _openTicketDetail(ticket),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
