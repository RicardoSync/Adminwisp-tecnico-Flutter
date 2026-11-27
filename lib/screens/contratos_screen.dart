import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../helpers/app_logger.dart';
import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/contrato_models.dart';
import '../models/inicio_dashboard.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';
import 'contrato_detail_screen.dart';

class ContratosScreen extends StatefulWidget {
  const ContratosScreen({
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
  State<ContratosScreen> createState() => _ContratosScreenState();
}

class _ContratosScreenState extends State<ContratosScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  ContratoEstadoFilter _selectedEstado = ContratoEstadoFilter.todos;
  DateTime? _selectedDate;

  List<ContratoItem> _allContratos = const [];
  ContratosCounts _conteos = const ContratosCounts();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    widget.settingsListenable.addListener(_handleExternalUpdate);
    widget.refreshSignal.addListener(_handleExternalUpdate);
    if (widget.settingsListenable.value != null) {
      unawaited(_loadContratos());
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
        _allContratos = const [];
        _conteos = const ContratosCounts();
        _errorMessage = null;
        _isLoading = false;
      });
    } else {
      unawaited(_loadContratos(silent: _allContratos.isNotEmpty));
    }
  }

  Future<void> _loadContratos({bool silent = false}) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final response = await TecnicoApiService.fetchContratos(
        settings,
        estado: _selectedEstado,
        buscar: _searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _allContratos = response.contratos;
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
        _errorMessage = 'No se pudieron cargar los contratos.';
        _isLoading = false;
      });
    }
  }

  List<ContratoItem> get _filteredContratos {
    final List<ContratoItem> list;
    if (_selectedDate == null) {
      list = List<ContratoItem>.of(_allContratos);
    } else {
      final targetKey = AppLog.formatDateKey(_selectedDate!);
      list = _allContratos.where((c) => c.dateKey == targetKey).toList();
    }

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
    return list;
  }

  int _countForFilter(ContratoEstadoFilter filter) {
    switch (filter) {
      case ContratoEstadoFilter.todos:
        return _conteos.total;
      case ContratoEstadoFilter.pendiente:
        return _conteos.pendiente;
      case ContratoEstadoFilter.instalado:
        return _conteos.instalado;
      case ContratoEstadoFilter.cancelado:
        return _conteos.cancelado;
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        unawaited(_loadContratos(silent: true));
      }
    });
  }

  Future<void> _selectEstado(ContratoEstadoFilter estado) async {
    if (estado == _selectedEstado) return;
    setState(() => _selectedEstado = estado);
    await AppLogger.info(
      category: 'contratos',
      action: 'Filtrar contratos por estado',
      message: 'Filtro de estado cambiado a: ${estado.label}.',
    );
    await _loadContratos();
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
                              category: 'contratos',
                              action: 'Limpiar filtro de fecha',
                              message:
                                  'Mostrando contratos de todas las fechas.',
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
                              category: 'contratos',
                              action: 'Filtrar contratos por fecha',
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
                    initialDateTime: tempDate,
                    minimumDate: DateTime(2024, 1, 1),
                    maximumDate: DateTime(now.year + 2, 12, 31),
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

  Future<void> _openContratoDetail(ContratoItem contrato) async {
    final settings = widget.settingsListenable.value;
    if (settings == null) return;

    await AppLogger.info(
      category: 'contratos',
      action: 'Seleccionar contrato',
      message: 'Abriendo detalle de ${contrato.folio}.',
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ContratoDetailScreen(
          settings: settings,
          initialContrato: contrato,
          onContratoUpdated: widget.onDataChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settingsListenable.value;
    final visibleContratos = _filteredContratos;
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
              largeTitle: const Text('Contratos'),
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
                onRefresh: () => _loadContratos(silent: true),
              ),
            if (settings == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: IosEmptyState(
                  icon: CupertinoIcons.gear_alt_fill,
                  title: 'Sin configuración',
                  subtitle:
                      'Configura tu conexión en Ajustes para consultar y completar tus contratos asignados.',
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
                    placeholder: 'Buscar por folio, cliente o comunidad',
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _loadContratos(silent: true),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: ContratoEstadoFilter.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final filter = ContratoEstadoFilter.values[index];
                      final selected = filter == _selectedEstado;
                      final count = _countForFilter(filter);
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
              if (_isLoading && _allContratos.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CupertinoActivityIndicator(radius: 14)),
                )
              else if (_errorMessage != null && _allContratos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: IosEmptyState(
                    icon: CupertinoIcons.wifi_exclamationmark,
                    title: 'No se pudieron cargar',
                    subtitle: _errorMessage!,
                    actionLabel: 'Reintentar',
                    onAction: _loadContratos,
                  ),
                )
              else if (visibleContratos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: IosEmptyState(
                    icon: CupertinoIcons.doc_text,
                    title: 'Sin contratos para mostrar',
                    subtitle: _selectedDate != null
                        ? 'No hay contratos para ${_formatDateLabel(_selectedDate!)} con el estado ${_selectedEstado.label.toLowerCase()}.'
                        : 'No se encontraron contratos con el filtro actual.',
                    actionLabel:
                        _selectedDate != null ? 'Ver todas las fechas' : null,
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
                            '${visibleContratos.length} ${visibleContratos.length == 1 ? 'CONTRATO' : 'CONTRATOS'} · MÁS RECIENTES PRIMERO',
                          ),
                          children: visibleContratos.map((contrato) {
                            final style = ContratoStatusStyle.fromEstado(
                              contrato.estado,
                            );
                            return CupertinoListTile.notched(
                              leading: IosIconBadge(
                                icon: style.icon,
                                backgroundColor: style.color,
                              ),
                              title: Text(
                                contrato.nombreCompleto,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${contrato.folio} · ${contrato.nombreComunidad.isNotEmpty ? contrato.nombreComunidad : style.label}\n${contrato.nombrePaquete.isNotEmpty ? contrato.nombrePaquete : contrato.direccion}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              additionalInfo: Text(
                                contrato.displayDateRaw,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: CupertinoColors.secondaryLabel
                                      .resolveFrom(context),
                                ),
                              ),
                              trailing: const CupertinoListTileChevron(),
                              onTap: () => _openContratoDetail(contrato),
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
