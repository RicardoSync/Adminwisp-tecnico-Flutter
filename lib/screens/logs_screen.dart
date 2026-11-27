import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/local_database.dart';
import '../helpers/app_logger.dart';
import '../models/app_log.dart';
import '../theme/apple_theme.dart';

enum _LogFilter {
  all('Todos'),
  success('Éxito'),
  warnings('Avisos'),
  errors('Errores');

  const _LogFilter(this.label);

  final String label;

  List<LogLevel>? get levels {
    switch (this) {
      case _LogFilter.all:
        return null;
      case _LogFilter.success:
        return const [LogLevel.success];
      case _LogFilter.warnings:
        return const [LogLevel.warning];
      case _LogFilter.errors:
        return const [LogLevel.error, LogLevel.fatal];
    }
  }
}

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  DateTime _selectedDate = _stripTime(DateTime.now());
  _LogFilter _selectedFilter = _LogFilter.all;
  List<AppLog> _logs = const [];
  bool _isLoading = true;

  static DateTime _stripTime(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  @override
  void initState() {
    super.initState();
    AppLogger.revision.addListener(_onLogsUpdated);
    unawaited(_loadLogs());
  }

  @override
  void dispose() {
    AppLogger.revision.removeListener(_onLogsUpdated);
    super.dispose();
  }

  void _onLogsUpdated() {
    if (mounted) {
      unawaited(_loadLogs(silent: true));
    }
  }

  Future<void> _loadLogs({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final results = await LocalDatabase.instance.getLogsByDate(
        _selectedDate,
        levels: _selectedFilter.levels,
      );
      if (!mounted) return;
      setState(() {
        _logs = results;
        _isLoading = false;
      });
    } catch (err, stack) {
      await AppLogger.error(
        category: 'registros',
        action: 'Consultar registros',
        message: 'Error al consultar los registros del día seleccionado.',
        error: err,
        stackTrace: stack,
      );
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool get _isToday {
    final today = _stripTime(DateTime.now());
    return _selectedDate == today;
  }

  String _formatHeaderDate(DateTime date) {
    final formatted = DateFormat('EEE, d MMM yyyy', 'es').format(date);
    if (formatted.isEmpty) return formatted;
    return formatted[0].toUpperCase() + formatted.substring(1);
  }

  String _formatTime(DateTime date) => DateFormat('HH:mm:ss').format(date);

  Future<void> _setDate(DateTime newDate, {required String source}) async {
    final normalized = _stripTime(newDate);
    if (normalized == _selectedDate) return;

    setState(() => _selectedDate = normalized);
    await AppLogger.info(
      category: 'registros',
      action: 'Filtrar registros por día',
      message:
          'Fecha seleccionada: ${AppLog.formatDateKey(normalized)} ($source).',
    );
    await _loadLogs();
  }

  Future<void> _showAppleDatePicker() async {
    final today = _stripTime(DateTime.now());
    DateTime tempDate = _selectedDate;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupContext) {
        final bg = CupertinoColors.systemBackground.resolveFrom(popupContext);
        final sep = CupertinoColors.separator.resolveFrom(popupContext);
        return Container(
          height: 310,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(18),
            ),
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
                          unawaited(_setDate(today, source: 'botón Hoy'));
                        },
                        child: Text(
                          'Hoy',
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
                          unawaited(
                            _setDate(tempDate, source: 'calendario scroll'),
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
                    initialDateTime: _selectedDate.isAfter(today)
                        ? today
                        : _selectedDate,
                    minimumDate: DateTime(2024, 1, 1),
                    maximumDate: today,
                    onDateTimeChanged: (DateTime value) {
                      tempDate = value;
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLogDetail(AppLog log) async {
    final fullTimestamp =
        DateFormat('dd/MM/yyyy HH:mm:ss', 'es').format(log.createdAt);

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        final bg = CupertinoColors.systemGroupedBackground
            .resolveFrom(sheetContext);
        final cardBg = CupertinoColors.secondarySystemGroupedBackground
            .resolveFrom(sheetContext);
        final labelColor = CupertinoColors.label.resolveFrom(sheetContext);
        final secondaryColor =
            CupertinoColors.secondaryLabel.resolveFrom(sheetContext);

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemGrey3
                        .resolveFrom(sheetContext),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                  child: Row(
                    children: [
                      Icon(
                        log.level.icon,
                        color: log.level.color.resolveFrom(sheetContext),
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          log.action,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: labelColor,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.all(6),
                        minimumSize: const Size(36, 36),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: const Icon(CupertinoIcons.xmark_circle_fill),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DetailRow(label: 'Nivel', value: log.level.label),
                              const SizedBox(height: 8),
                              _DetailRow(
                                label: 'Categoría',
                                value: log.category,
                              ),
                              const SizedBox(height: 8),
                              _DetailRow(label: 'Fecha', value: fullTimestamp),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MENSAJE',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: secondaryColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                log.message,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.35,
                                  color: labelColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (log.details != null &&
                            log.details!.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DETALLES TÉCNICOS',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  log.details!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                    height: 1.35,
                                    color: labelColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        CupertinoButton.filled(
                          borderRadius: BorderRadius.circular(12),
                          onPressed: () async {
                            final buffer = StringBuffer()
                              ..writeln('[${log.level.label}] ${log.action}')
                              ..writeln('Categoría: ${log.category}')
                              ..writeln('Fecha: $fullTimestamp')
                              ..writeln('Mensaje: ${log.message}');
                            if (log.details != null &&
                                log.details!.trim().isNotEmpty) {
                              buffer.writeln('Detalles:\n${log.details}');
                            }
                            await Clipboard.setData(
                              ClipboardData(text: buffer.toString()),
                            );
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                          child: const Text('Copiar registro'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Registros'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _showAppleDatePicker,
          child: const Icon(CupertinoIcons.calendar),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(44, 44),
                      onPressed: () => _setDate(
                        _selectedDate.subtract(const Duration(days: 1)),
                        source: 'día anterior',
                      ),
                      child: const Icon(CupertinoIcons.chevron_left, size: 20),
                    ),
                    Expanded(
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        onPressed: _showAppleDatePicker,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.calendar_today,
                              size: 17,
                              color: CupertinoColors.systemBlue
                                  .resolveFrom(context),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _formatHeaderDate(_selectedDate),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: labelColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              CupertinoIcons.chevron_down,
                              size: 14,
                              color: secondaryColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(44, 44),
                      onPressed: _isToday
                          ? null
                          : () => _setDate(
                                _selectedDate.add(const Duration(days: 1)),
                                source: 'día siguiente',
                              ),
                      child: Icon(
                        CupertinoIcons.chevron_right,
                        size: 20,
                        color: _isToday
                            ? CupertinoColors.tertiaryLabel
                                .resolveFrom(context)
                            : CupertinoColors.systemBlue.resolveFrom(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<_LogFilter>(
                  groupValue: _selectedFilter,
                  children: {
                    for (final filter in _LogFilter.values)
                      filter: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Text(
                          filter.label,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                  },
                  onValueChanged: (value) {
                    if (value == null || value == _selectedFilter) return;
                    setState(() => _selectedFilter = value);
                    unawaited(_loadLogs());
                  },
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CupertinoActivityIndicator(radius: 14))
                  : _logs.isEmpty
                      ? IosEmptyState(
                          icon: CupertinoIcons.doc_text,
                          title: 'Sin registros este día',
                          subtitle:
                              'No se encontraron eventos para ${_formatHeaderDate(_selectedDate)}.',
                          actionLabel: 'Cambiar fecha',
                          onAction: _showAppleDatePicker,
                        )
                      : CustomScrollView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            CupertinoSliverRefreshControl(
                              onRefresh: () => _loadLogs(silent: true),
                            ),
                            SliverToBoxAdapter(
                              child: CupertinoListSection.insetGrouped(
                                header: Text(
                                  '${_logs.length} ${_logs.length == 1 ? 'EVENTO' : 'EVENTOS'}',
                                ),
                                children: _logs.map((log) {
                                  final levelColor =
                                      log.level.color.resolveFrom(context);
                                  return CupertinoListTile.notched(
                                    leading: Icon(
                                      log.level.icon,
                                      color: levelColor,
                                      size: 24,
                                    ),
                                    title: Text(
                                      log.action,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${log.level.label} · ${log.category}\n${log.message}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    additionalInfo: Text(
                                      _formatTime(log.createdAt),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: secondaryColor,
                                      ),
                                    ),
                                    trailing: const CupertinoListTileChevron(),
                                    onTap: () => _showLogDetail(log),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 24),
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ],
    );
  }
}

