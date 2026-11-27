import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../helpers/app_logger.dart';
import '../helpers/maps_helper.dart';
import '../helpers/permissions_helper.dart';
import '../models/app_settings.dart';
import '../models/ticket_models.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';

class TicketDetailScreen extends StatefulWidget {
  const TicketDetailScreen({
    super.key,
    required this.settings,
    required this.initialTicket,
    this.onTicketResolved,
  });

  final AppSettings settings;
  final TicketItem initialTicket;
  final VoidCallback? onTicketResolved;

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _solucionController = TextEditingController();

  late TicketItem _ticket;
  bool _isLoadingDetail = true;
  String? _detailError;

  final List<XFile> _selectedPhotos = [];
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _ticket = widget.initialTicket;
    unawaited(_loadDetail());
  }

  @override
  void dispose() {
    _solucionController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoadingDetail = true;
      _detailError = null;
    });

    try {
      final detail = await TecnicoApiService.fetchTicketDetail(
        widget.settings,
        ticketId: _ticket.id,
      );
      final preservedCoords = detail.cliente.coordenadas.trim().isNotEmpty
          ? detail.cliente.coordenadas
          : _ticket.cliente.coordenadas;
      final merged = TicketItem(
        id: detail.id,
        prioridad: detail.prioridad,
        estadoSimple: detail.estadoSimple,
        fechaInicio: detail.fechaInicio.isNotEmpty
            ? detail.fechaInicio
            : _ticket.fechaInicio,
        fechaFinal: detail.fechaFinal ?? _ticket.fechaFinal,
        descripcion: detail.descripcion.isNotEmpty
            ? detail.descripcion
            : _ticket.descripcion,
        evidencias: detail.evidencias,
        cliente: TicketClientInfo(
          id: detail.cliente.id,
          nombreCompleto: detail.cliente.nombreCompleto,
          telefono: detail.cliente.telefono,
          direccion: detail.cliente.direccion,
          coordenadas: preservedCoords,
          ipCliente: detail.cliente.ipCliente,
          tipoConexion: detail.cliente.tipoConexion,
          pppoeUsuario: detail.cliente.pppoeUsuario,
          estado: detail.cliente.estado,
          nombrePlan: detail.cliente.nombrePlan,
          nombreComunidad: detail.cliente.nombreComunidad,
          nombreMikrotik: detail.cliente.nombreMikrotik,
          velocidadSubida: detail.cliente.velocidadSubida,
          velocidadBajada: detail.cliente.velocidadBajada,
          precioPlan: detail.cliente.precioPlan,
          diaCorte: detail.cliente.diaCorte,
          proximoPago: detail.cliente.proximoPago,
        ),
      );
      if (!mounted) return;
      setState(() {
        _ticket = merged;
        _isLoadingDetail = false;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _detailError = err.message;
        _isLoadingDetail = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _detailError = 'No se pudo cargar el detalle completo.';
        _isLoadingDetail = false;
      });
    }
  }

  String _formatDate(String raw) {
    final dt = TicketItem.parseApiDateTime(raw);
    if (dt == null) return raw.isEmpty ? '—' : raw;
    return DateFormat('dd/MM/yyyy · HH:mm', 'es').format(dt);
  }

  Future<void> _openGoogleMaps() async {
    final coords = _ticket.cliente.parsedCoordinates;
    if (coords == null) {
      await AppLogger.warning(
        category: 'mapa',
        action: 'Coordenadas no disponibles',
        message:
            'El cliente del ticket #${_ticket.id} no cuenta con coordenadas válidas.',
      );
      if (!mounted) return;
      await _showAlert(
        title: 'Sin coordenadas',
        message: 'Este cliente no tiene coordenadas GPS registradas.',
      );
      return;
    }

    final opened = await MapsHelper.openGoogleMapsByCoordinates(
      coordinates: coords,
      ticketId: _ticket.id,
    );
    if (!opened && mounted) {
      await _showAlert(
        title: 'No se pudo abrir Google Maps',
        message: 'Verifica que tengas Google Maps instalado en el dispositivo.',
      );
    }
  }

  Future<void> _callClient(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    await AppLogger.info(
      category: 'tickets',
      action: 'Llamar a cliente',
      message: 'Marcando teléfono del cliente en ticket #${_ticket.id}.',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _pickFromCamera() async {
    try {
      final cameraStatus = await Permission.camera.status;
      if (!cameraStatus.isGranted) {
        final requested = await PermissionsHelper.requestCamera();
        if (!requested.isGranted) {
          if (mounted) {
            await _showAlert(
              title: 'Permiso de cámara requerido',
              message:
                  'Habilita el permiso de cámara para tomar fotografías de evidencia.',
            );
          }
          return;
        }
      }

      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        imageQuality: 78,
      );
      if (photo == null) return;
      if (!mounted) return;
      setState(() => _selectedPhotos.add(photo));
      await AppLogger.info(
        category: 'tickets',
        action: 'Foto tomada (cámara)',
        message:
            'Se agregó 1 foto desde cámara para ticket #${_ticket.id} (total: ${_selectedPhotos.length}).',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Error al tomar foto',
        message: 'No se pudo abrir la cámara para evidencia.',
        error: err,
        stackTrace: stack,
      );
      if (mounted) {
        await _showAlert(
          title: 'Error de cámara',
          message: 'No se pudo abrir la cámara ($err).',
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      List<XFile> photos = const [];
      try {
        photos = await _imagePicker.pickMultiImage(
          maxWidth: 1280,
          imageQuality: 78,
        );
      } catch (multiErr) {
        await AppLogger.warning(
          category: 'tickets',
          action: 'Fallback galería simple',
          message:
              'pickMultiImage falló ($multiErr), usando selector de una imagen.',
        );
        final single = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
          imageQuality: 78,
        );
        if (single != null) {
          photos = [single];
        }
      }

      if (photos.isEmpty) return;
      if (!mounted) return;
      setState(() => _selectedPhotos.addAll(photos));
      await AppLogger.info(
        category: 'tickets',
        action: 'Fotos seleccionadas (galería)',
        message:
            'Se agregaron ${photos.length} foto(s) de galería para ticket #${_ticket.id} (total: ${_selectedPhotos.length}).',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'tickets',
        action: 'Error al seleccionar galería',
        message: 'No se pudieron seleccionar imágenes de la galería.',
        error: err,
        stackTrace: stack,
      );
      if (mounted) {
        await _showAlert(
          title: 'Error de galería',
          message: 'No fue posible abrir la galería ($err).',
        );
      }
    }
  }

  void _removeSelectedPhoto(int index) {
    setState(() => _selectedPhotos.removeAt(index));
    unawaited(
      AppLogger.info(
        category: 'tickets',
        action: 'Quitar foto de evidencia',
        message:
            'Se eliminó una foto pendiente en ticket #${_ticket.id} (restantes: ${_selectedPhotos.length}).',
      ),
    );
  }

  Future<void> _submitResolution() async {
    FocusScope.of(context).unfocus();

    if (_selectedPhotos.isEmpty) {
      await AppLogger.warning(
        category: 'tickets',
        action: 'Falta evidencia obligatoria',
        message:
            'Se requiere al menos 1 imagen para resolver el ticket #${_ticket.id}.',
      );
      if (!mounted) return;
      await _showAlert(
        title: 'Evidencia obligatoria',
        message:
            'Debes subir al menos 1 fotografía de evidencia para poder resolver el ticket.',
      );
      return;
    }

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Resolver ticket'),
        content: Text(
          'Se marcará el ticket #${_ticket.id} como resuelto y se subirán ${_selectedPhotos.length} fotografía(s) de evidencia.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Resolver'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isResolving = true);

    try {
      final result = await TecnicoApiService.resolveTicket(
        widget.settings,
        ticketId: _ticket.id,
        solucion: _solucionController.text.trim(),
        imagePaths: _selectedPhotos.map((x) => x.path).toList(),
      );

      if (!mounted) return;
      setState(() {
        _isResolving = false;
        _selectedPhotos.clear();
        _solucionController.clear();
        _ticket = TicketItem(
          id: _ticket.id,
          prioridad: result.prioridad,
          estadoSimple: 'resuelto',
          fechaInicio: _ticket.fechaInicio,
          fechaFinal: result.fechaSolucion,
          descripcion: result.descripcionActualizada.isNotEmpty
              ? result.descripcionActualizada
              : _ticket.descripcion,
          evidencias: [..._ticket.evidencias, ...result.evidencias],
          cliente: _ticket.cliente,
        );
      });

      widget.onTicketResolved?.call();

      await _showAlert(
        title: 'Ticket resuelto',
        message: result.mensaje,
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _isResolving = false);
      await _showAlert(
        title: 'No se pudo resolver',
        message: err.message,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isResolving = false);
      await _showAlert(
        title: 'Error inesperado',
        message: 'Ocurrió un error al resolver el ticket. Revisa los registros.',
      );
    }
  }

  Future<void> _showNetworkImagePreview(String url) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupContext) {
        return Container(
          color: CupertinoColors.black.withValues(alpha: 0.92),
          child: SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: CupertinoButton(
                    onPressed: () => Navigator.of(popupContext).pop(),
                    child: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: CupertinoColors.white,
                      size: 30,
                    ),
                  ),
                ),
                Expanded(
                  child: InteractiveViewer(
                    child: Center(
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Text(
                          'No se pudo cargar la imagen',
                          style: TextStyle(color: CupertinoColors.white),
                        ),
                      ),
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

  Future<void> _showAlert({
    required String title,
    required String message,
  }) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value, {Widget? trailing, VoidCallback? onTap}) {
    return CupertinoListTile(
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      additionalInfo: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = TicketPriorityStyle.fromPrioridad(_ticket.prioridad);
    final priorityColor = style.color.resolveFrom(context);
    final coords = _ticket.cliente.parsedCoordinates;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final cardBg =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);

    final techRows = <Widget>[
      if (_ticket.cliente.nombrePlan.isNotEmpty)
        _infoTile('Plan', _ticket.cliente.nombrePlan),
      if (_ticket.cliente.velocidadBajada.isNotEmpty ||
          _ticket.cliente.velocidadSubida.isNotEmpty)
        _infoTile(
          'Velocidad',
          '${_ticket.cliente.velocidadBajada} / ${_ticket.cliente.velocidadSubida}',
        ),
      if (_ticket.cliente.precioPlan.isNotEmpty)
        _infoTile('Precio', '\$${_ticket.cliente.precioPlan}'),
      if (_ticket.cliente.ipCliente.isNotEmpty)
        _infoTile('IP Cliente', _ticket.cliente.ipCliente),
      if (_ticket.cliente.tipoConexion.isNotEmpty)
        _infoTile('Conexión', _ticket.cliente.tipoConexion.toUpperCase()),
      if (_ticket.cliente.pppoeUsuario.isNotEmpty)
        _infoTile('Usuario PPPoE', _ticket.cliente.pppoeUsuario),
      if (_ticket.cliente.nombreMikrotik.isNotEmpty)
        _infoTile('MikroTik', _ticket.cliente.nombreMikrotik),
      if (_ticket.cliente.nombreComunidad.isNotEmpty)
        _infoTile('Comunidad', _ticket.cliente.nombreComunidad),
      if (_ticket.cliente.diaCorte.isNotEmpty)
        _infoTile('Día de corte', _ticket.cliente.diaCorte),
      if (_ticket.cliente.proximoPago.isNotEmpty)
        _infoTile('Próximo pago', _ticket.cliente.proximoPago),
    ];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Ticket #${_ticket.id}'),
        trailing: _isLoadingDetail
            ? const CupertinoActivityIndicator(radius: 10)
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _loadDetail,
                child: const Icon(CupertinoIcons.refresh, size: 20),
              ),
      ),
      child: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: _loadDetail),
              SliverSafeArea(
                top: false,
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_detailError != null)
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
                          _detailError!,
                          style: TextStyle(
                            fontSize: 13,
                            color: labelColor,
                          ),
                        ),
                      ),
                    ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('REPORTE'),
                    children: [
                      CupertinoListTile.notched(
                        leading: IosIconBadge(
                          icon: style.icon,
                          backgroundColor: priorityColor,
                        ),
                        title: Text(
                          style.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: priorityColor,
                          ),
                        ),
                        subtitle: Text('Inicio: ${_formatDate(_ticket.fechaInicio)}'),
                        additionalInfo: _ticket.fechaFinal != null &&
                                _ticket.fechaFinal!.isNotEmpty
                            ? Text('Cierre: ${_formatDate(_ticket.fechaFinal!)}')
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Text(
                          _ticket.descripcion.isEmpty
                              ? 'Sin descripción registrada.'
                              : _ticket.descripcion,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.4,
                            color: labelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('CLIENTE Y UBICACIÓN'),
                    children: [
                      _infoTile('Nombre', _ticket.cliente.nombreCompleto),
                      if (_ticket.cliente.telefono.isNotEmpty)
                        _infoTile(
                          'Teléfono',
                          _ticket.cliente.telefono,
                          trailing: Icon(
                            CupertinoIcons.phone_fill,
                            size: 18,
                            color: CupertinoColors.systemBlue
                                .resolveFrom(context),
                          ),
                          onTap: () => _callClient(_ticket.cliente.telefono),
                        ),
                      if (_ticket.cliente.direccion.isNotEmpty)
                        _infoTile('Dirección', _ticket.cliente.direccion),
                      _infoTile(
                        'Coordenadas',
                        coords != null
                            ? coords.formatted
                            : 'No disponibles',
                      ),
                      CupertinoListTile(
                        leading: IosIconBadge(
                          icon: CupertinoIcons.map_pin_ellipse,
                          backgroundColor: coords != null
                              ? CupertinoColors.systemGreen
                              : CupertinoColors.systemGrey,
                        ),
                        title: Text(
                          'Abrir en Google Maps',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: coords != null
                                ? CupertinoColors.systemBlue
                                    .resolveFrom(context)
                                : CupertinoColors.tertiaryLabel
                                    .resolveFrom(context),
                          ),
                        ),
                        subtitle: Text(
                          coords != null
                              ? 'Enviar coordenadas ${coords.formatted}'
                              : 'Sin coordenadas GPS para navegar',
                        ),
                        trailing: coords != null
                            ? const CupertinoListTileChevron()
                            : null,
                        onTap: coords != null ? _openGoogleMaps : null,
                      ),
                    ],
                  ),
                  if (techRows.isNotEmpty)
                    CupertinoListSection.insetGrouped(
                      header: const Text('FICHA TÉCNICA'),
                      children: techRows,
                    ),
                  if (_ticket.evidencias.isNotEmpty)
                    CupertinoListSection.insetGrouped(
                      header: Text(
                        'EVIDENCIAS (${_ticket.evidencias.length})',
                      ),
                      children: [
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.all(12),
                            itemCount: _ticket.evidencias.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final ev = _ticket.evidencias[index];
                              return GestureDetector(
                                onTap: () => _showNetworkImagePreview(ev.url),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    ev.url,
                                    width: 88,
                                    height: 88,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 88,
                                      height: 88,
                                      color: CupertinoColors.tertiarySystemFill
                                          .resolveFrom(context),
                                      child: const Icon(
                                        CupertinoIcons.photo,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  if (_ticket.canResolve)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 16, bottom: 8),
                            child: Text(
                              'RESOLVER TICKET',
                              style: TextStyle(
                                fontSize: 13,
                                color: secondaryColor,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CupertinoTextField(
                                  controller: _solucionController,
                                  placeholder:
                                      'Notas del trabajo realizado (opcional)...',
                                  maxLines: 3,
                                  minLines: 2,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: CupertinoColors
                                        .tertiarySystemGroupedBackground
                                        .resolveFrom(context),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Evidencia fotográfica',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: labelColor,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (_selectedPhotos.isEmpty
                                                ? CupertinoColors.systemOrange
                                                : CupertinoColors.systemGreen)
                                            .resolveFrom(context)
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        _selectedPhotos.isEmpty
                                            ? '0/1 mínimo'
                                            : '${_selectedPhotos.length} foto${_selectedPhotos.length == 1 ? '' : 's'}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: (_selectedPhotos.isEmpty
                                                  ? CupertinoColors.systemOrange
                                                  : CupertinoColors.systemGreen)
                                              .resolveFrom(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CupertinoButton(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        color: CupertinoColors
                                            .tertiarySystemFill
                                            .resolveFrom(context),
                                        borderRadius: BorderRadius.circular(10),
                                        onPressed: _isResolving
                                            ? null
                                            : _pickFromCamera,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              CupertinoIcons.camera_fill,
                                              size: 18,
                                              color: CupertinoColors.systemBlue
                                                  .resolveFrom(context),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Cámara',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                color: CupertinoColors
                                                    .systemBlue
                                                    .resolveFrom(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: CupertinoButton(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        color: CupertinoColors
                                            .tertiarySystemFill
                                            .resolveFrom(context),
                                        borderRadius: BorderRadius.circular(10),
                                        onPressed: _isResolving
                                            ? null
                                            : _pickFromGallery,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              CupertinoIcons.photo_on_rectangle,
                                              size: 18,
                                              color: CupertinoColors.systemBlue
                                                  .resolveFrom(context),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Galería',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                color: CupertinoColors
                                                    .systemBlue
                                                    .resolveFrom(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_selectedPhotos.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 92,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _selectedPhotos.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 10),
                                      itemBuilder: (context, index) {
                                        final file = _selectedPhotos[index];
                                        return Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.file(
                                                File(file.path),
                                                width: 86,
                                                height: 86,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: -6,
                                              right: -6,
                                              child: GestureDetector(
                                                onTap: () =>
                                                    _removeSelectedPhoto(index),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: CupertinoColors
                                                        .systemRed
                                                        .resolveFrom(context),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.all(3),
                                                  child: const Icon(
                                                    CupertinoIcons.xmark,
                                                    size: 14,
                                                    color:
                                                        CupertinoColors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                CupertinoButton.filled(
                                  borderRadius: BorderRadius.circular(12),
                                  onPressed:
                                      (_isResolving || _selectedPhotos.isEmpty)
                                          ? null
                                          : _submitResolution,
                                  child: _isResolving
                                      ? const CupertinoActivityIndicator(
                                          color: CupertinoColors.white,
                                        )
                                      : const Text(
                                          'Marcar como resuelto',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 36),
                ]),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

