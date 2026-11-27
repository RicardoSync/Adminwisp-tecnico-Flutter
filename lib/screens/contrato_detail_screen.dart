import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../helpers/app_logger.dart';
import '../helpers/maps_helper.dart';
import '../models/app_settings.dart';
import '../models/contrato_models.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';
import 'instalar_contrato_screen.dart';

class ContratoDetailScreen extends StatefulWidget {
  const ContratoDetailScreen({
    super.key,
    required this.settings,
    required this.initialContrato,
    this.onContratoUpdated,
  });

  final AppSettings settings;
  final ContratoItem initialContrato;
  final VoidCallback? onContratoUpdated;

  @override
  State<ContratoDetailScreen> createState() => _ContratoDetailScreenState();
}

class _ContratoDetailScreenState extends State<ContratoDetailScreen> {
  late ContratoItem _contrato;
  bool _isLoadingDetail = true;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    _contrato = widget.initialContrato;
    unawaited(_loadDetail());
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoadingDetail = true;
      _detailError = null;
    });

    try {
      final detail = await TecnicoApiService.fetchContratoDetail(
        widget.settings,
        contratoId: _contrato.id,
      );
      final preservedCoords = detail.coordenadas.trim().isNotEmpty
          ? detail.coordenadas
          : _contrato.coordenadas;

      if (!mounted) return;
      setState(() {
        _contrato = ContratoItem(
          id: detail.id,
          folio: detail.folio,
          estado: detail.estado,
          nombreCompleto: detail.nombreCompleto,
          dniRfc: detail.dniRfc,
          codigoPais: detail.codigoPais,
          telefono: detail.telefono,
          telefonoSecundario: detail.telefonoSecundario,
          email: detail.email,
          direccion: detail.direccion,
          coordenadas: preservedCoords,
          idComunidad: detail.idComunidad,
          nombreComunidad: detail.nombreComunidad,
          idPaquete: detail.idPaquete,
          nombrePaquete: detail.nombrePaquete,
          precioPaquete: detail.precioPaquete,
          velocidadSubida: detail.velocidadSubida,
          velocidadBajada: detail.velocidadBajada,
          isPppoePaquete: detail.isPppoePaquete,
          idRouterPaquete: detail.idRouterPaquete,
          tipoConexionSugerido: detail.tipoConexionSugerido,
          nombreServicioExtra: detail.nombreServicioExtra,
          costoInstalacion: detail.costoInstalacion,
          diaCorte: detail.diaCorte,
          fechaContrato: detail.fechaContrato,
          fechaInstalacionProgramada: detail.fechaInstalacionProgramada,
          fechaInstalacionReal: detail.fechaInstalacionReal,
          observaciones: detail.observaciones,
          idClienteInstalado: detail.idClienteInstalado,
          nombreTecnico: detail.nombreTecnico,
          evidencias: detail.evidencias,
          clienteInstalado: detail.clienteInstalado,
        );
        _isLoadingDetail = false;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _detailError = err.message;
        _isLoadingDetail = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _detailError = 'No se pudo cargar el detalle del contrato.';
        _isLoadingDetail = false;
      });
    }
  }

  Future<void> _openGoogleMaps() async {
    final coords = _contrato.parsedCoordinates;
    if (coords == null) {
      await _showAlert(
        title: 'Sin coordenadas',
        message: 'Este contrato no cuenta con coordenadas GPS registradas.',
      );
      return;
    }

    final opened = await MapsHelper.openGoogleMapsByCoordinates(
      coordinates: coords,
    );
    if (!opened && mounted) {
      await _showAlert(
        title: 'No se pudo abrir Google Maps',
        message: 'Verifica que tengas Google Maps instalado en el dispositivo.',
      );
    }
  }

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    await AppLogger.info(
      category: 'contratos',
      action: 'Llamar a cliente',
      message: 'Marcando teléfono del contrato #${_contrato.id}.',
    );
    await launchUrl(
      Uri(scheme: 'tel', path: cleaned),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _startInstallation() async {
    await AppLogger.info(
      category: 'contratos',
      action: 'Iniciar instalación',
      message: 'Abriendo flujo de instalación para ${_contrato.folio}.',
    );
    if (!mounted) return;
    final result = await Navigator.of(context).push<InstalarContratoResult>(
      CupertinoPageRoute<InstalarContratoResult>(
        builder: (_) => InstalarContratoScreen(
          settings: widget.settings,
          contrato: _contrato,
        ),
      ),
    );

    if (result != null && mounted) {
      widget.onContratoUpdated?.call();
      await _loadDetail();
    }
  }

  Future<void> _showNetworkImagePreview(String url) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popupContext) => Container(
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
      ),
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

  Widget _infoTile(
    String label,
    String value, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return CupertinoListTile(
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      additionalInfo: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 205),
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
    final style = ContratoStatusStyle.fromEstado(_contrato.estado);
    final statusColor = style.color.resolveFrom(context);
    final coords = _contrato.parsedCoordinates;
    final labelColor = CupertinoColors.label.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: Text(_contrato.folio),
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
                          style: TextStyle(fontSize: 13, color: labelColor),
                        ),
                      ),
                    ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('CONTRATO'),
                    children: [
                      CupertinoListTile.notched(
                        leading: IosIconBadge(
                          icon: style.icon,
                          backgroundColor: statusColor,
                        ),
                        title: Text(
                          style.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                        subtitle: Text(
                          _contrato.fechaInstalacionProgramada.isNotEmpty
                              ? 'Programada: ${_contrato.fechaInstalacionProgramada}'
                              : 'Fecha: ${_contrato.fechaContrato}',
                        ),
                        additionalInfo: _contrato.fechaInstalacionReal !=
                                    null &&
                                _contrato.fechaInstalacionReal!.isNotEmpty
                            ? Text(_contrato.fechaInstalacionReal!)
                            : null,
                      ),
                      if (_contrato.observaciones.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: Text(
                            _contrato.observaciones,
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
                      _infoTile('Nombre', _contrato.nombreCompleto),
                      if (_contrato.dniRfc.isNotEmpty)
                        _infoTile('DNI / RFC', _contrato.dniRfc),
                      if (_contrato.telefono.isNotEmpty)
                        _infoTile(
                          'Teléfono',
                          _contrato.telefono,
                          trailing: Icon(
                            CupertinoIcons.phone_fill,
                            size: 18,
                            color: CupertinoColors.systemBlue
                                .resolveFrom(context),
                          ),
                          onTap: () => _callPhone(_contrato.telefono),
                        ),
                      if (_contrato.telefonoSecundario.isNotEmpty)
                        _infoTile(
                          'Tel. secundario',
                          _contrato.telefonoSecundario,
                          onTap: () => _callPhone(_contrato.telefonoSecundario),
                        ),
                      if (_contrato.email.isNotEmpty)
                        _infoTile('Correo', _contrato.email),
                      if (_contrato.direccion.isNotEmpty)
                        _infoTile('Dirección', _contrato.direccion),
                      _infoTile(
                        'Coordenadas',
                        coords != null ? coords.formatted : 'No disponibles',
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
                  CupertinoListSection.insetGrouped(
                    header: const Text('SERVICIO CONTRATADO'),
                    children: [
                      if (_contrato.nombreComunidad.isNotEmpty)
                        _infoTile('Comunidad', _contrato.nombreComunidad),
                      if (_contrato.nombrePaquete.isNotEmpty)
                        _infoTile('Paquete', _contrato.nombrePaquete),
                      if (_contrato.velocidadBajada.isNotEmpty ||
                          _contrato.velocidadSubida.isNotEmpty)
                        _infoTile(
                          'Velocidad',
                          '${_contrato.velocidadBajada} / ${_contrato.velocidadSubida}',
                        ),
                      if (_contrato.precioPaquete.isNotEmpty)
                        _infoTile(
                          'Mensualidad',
                          '\$${_contrato.precioPaquete}',
                        ),
                      if (_contrato.costoInstalacion.isNotEmpty)
                        _infoTile(
                          'Instalación',
                          '\$${_contrato.costoInstalacion}',
                        ),
                      _infoTile(
                        'Conexión sugerida',
                        _contrato.tipoConexionSugerido == 'pppoe'
                            ? 'PPPoE'
                            : 'Simple Queue',
                      ),
                      _infoTile('Día de corte', '${_contrato.diaCorte}'),
                      if (_contrato.nombreServicioExtra.isNotEmpty)
                        _infoTile(
                          'Servicio extra',
                          _contrato.nombreServicioExtra,
                        ),
                    ],
                  ),
                  if (_contrato.clienteInstalado != null)
                    CupertinoListSection.insetGrouped(
                      header: const Text('CLIENTE INSTALADO'),
                      children: [
                        if (_contrato.clienteInstalado!.numeroCliente.isNotEmpty)
                          _infoTile(
                            'Núm. cliente',
                            '#${_contrato.clienteInstalado!.numeroCliente}',
                          ),
                        if (_contrato.clienteInstalado!.proximoPago.isNotEmpty)
                          _infoTile(
                            'Próximo pago',
                            _contrato.clienteInstalado!.proximoPago,
                          ),
                        if (_contrato.clienteInstalado!.nombreMikrotik.isNotEmpty)
                          _infoTile(
                            'MikroTik',
                            _contrato.clienteInstalado!.nombreMikrotik,
                          ),
                        if (_contrato.clienteInstalado!.tipoConexion.isNotEmpty)
                          _infoTile(
                            'Conexión',
                            _contrato.clienteInstalado!.tipoConexion.toUpperCase(),
                          ),
                        if (_contrato.clienteInstalado!.ipCliente.isNotEmpty)
                          _infoTile(
                            'IP Cliente',
                            _contrato.clienteInstalado!.ipCliente,
                          ),
                        if (_contrato.clienteInstalado!.pppoeUsuario.isNotEmpty)
                          _infoTile(
                            'Usuario PPPoE',
                            _contrato.clienteInstalado!.pppoeUsuario,
                          ),
                      ],
                    ),
                  if (_contrato.evidencias.isNotEmpty)
                    CupertinoListSection.insetGrouped(
                      header: Text('EVIDENCIAS (${_contrato.evidencias.length})'),
                      children: [
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.all(12),
                            itemCount: _contrato.evidencias.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final ev = _contrato.evidencias[index];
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
                  if (_contrato.isPendiente)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                      child: CupertinoButton.filled(
                        borderRadius: BorderRadius.circular(12),
                        onPressed: _startInstallation,
                        child: const Text(
                          'Iniciar instalación',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 36),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

