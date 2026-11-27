import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../helpers/app_logger.dart';
import '../helpers/permissions_helper.dart';
import '../models/app_settings.dart';
import '../models/contrato_models.dart';
import '../services/tecnico_api_service.dart';
import '../theme/apple_theme.dart';

class InstalarContratoScreen extends StatefulWidget {
  const InstalarContratoScreen({
    super.key,
    required this.settings,
    required this.contrato,
  });

  final AppSettings settings;
  final ContratoItem contrato;

  @override
  State<InstalarContratoScreen> createState() => _InstalarContratoScreenState();
}

class _InstalarContratoScreenState extends State<InstalarContratoScreen> {
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _pppoeUserController = TextEditingController();
  final TextEditingController _pppoePassController = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _coordsController = TextEditingController();
  final TextEditingController _obsController = TextEditingController();

  CatalogosInstalacion? _catalogos;
  bool _isLoadingCatalogos = true;
  String? _catalogosError;

  String _tipoConexion = 'pppoe';
  PaqueteOption? _selectedPaquete;
  MikrotikOption? _selectedMikrotik;
  InfraOption? _selectedAp;
  InfraOption? _selectedNap;
  List<int> _puertosDisponibles = const [];
  int? _selectedPuertoNap;
  bool _isLoadingPuertos = false;

  bool _obscurePppoePass = true;
  bool _isFetchingIp = false;
  bool _isFetchingGps = false;
  bool _isSubmitting = false;

  final List<XFile> _selectedPhotos = [];

  @override
  void initState() {
    super.initState();
    _tipoConexion =
        widget.contrato.tipoConexionSugerido == 'pppoe' ? 'pppoe' : 'estatica';
    _coordsController.text = widget.contrato.coordenadas;
    unawaited(_loadCatalogos());
  }

  @override
  void dispose() {
    _pppoeUserController.dispose();
    _pppoePassController.dispose();
    _ipController.dispose();
    _coordsController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  bool get _hasDefinedContractPackage {
    final id = widget.contrato.idPaquete ?? _catalogos?.idPaqueteContrato;
    return id != null && id > 0;
  }

  int get _effectiveDiaCorte =>
      _catalogos?.diaCorteContrato ?? widget.contrato.diaCorte;

  List<PaqueteOption> get _currentPaquetes {
    final c = _catalogos;
    if (c == null) return const [];
    return _tipoConexion == 'pppoe' ? c.paquetesPppoe : c.paquetesSimpleQueue;
  }

  List<MikrotikOption> get _currentMikrotiks {
    final c = _catalogos;
    if (c == null) return const [];
    if (_tipoConexion == 'pppoe' && c.mikrotiksPppoe.isNotEmpty) {
      return c.mikrotiksPppoe;
    }
    return c.mikrotiks;
  }

  Future<void> _loadCatalogos() async {
    setState(() {
      _isLoadingCatalogos = true;
      _catalogosError = null;
    });

    try {
      final catalogos = await TecnicoApiService.fetchCatalogosInstalacion(
        widget.settings,
        contratoId: widget.contrato.id,
        verificarEstado: true,
      );
      if (!mounted) return;
      setState(() {
        _catalogos = catalogos;
        _isLoadingCatalogos = false;
        _syncDefaultsForTipoConexion();
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _catalogosError = err.message;
        _isLoadingCatalogos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _catalogosError = 'No se pudieron cargar los catálogos de instalación.';
        _isLoadingCatalogos = false;
      });
    }
  }

  void _syncDefaultsForTipoConexion() {
    final c = _catalogos;
    final targetPaqueteId =
        widget.contrato.idPaquete ?? c?.idPaqueteContrato;

    PaqueteOption? matchedPaquete;
    if (targetPaqueteId != null && targetPaqueteId > 0 && c != null) {
      for (final p in [...c.paquetesPppoe, ...c.paquetesSimpleQueue]) {
        if (p.id == targetPaqueteId) {
          matchedPaquete = p;
          _tipoConexion = p.isPppoe ? 'pppoe' : 'estatica';
          break;
        }
      }
    }

    final paquetes = _currentPaquetes;
    final mikrotiks = _currentMikrotiks;

    matchedPaquete ??= paquetes.isNotEmpty ? paquetes.first : null;
    _selectedPaquete = matchedPaquete;

    MikrotikOption? matchedRouter;
    final preferredRouterId =
        matchedPaquete?.idRouter ?? widget.contrato.idRouterPaquete;
    if (preferredRouterId != null) {
      for (final m in mikrotiks) {
        if (m.id == preferredRouterId) {
          matchedRouter = m;
          break;
        }
      }
    }
    matchedRouter ??= mikrotiks.isNotEmpty ? mikrotiks.first : null;
    _selectedMikrotik = matchedRouter;
  }

  void _onTipoConexionChanged(String? value) {
    if (value == null || value == _tipoConexion) return;
    setState(() {
      _tipoConexion = value;
      _syncDefaultsForTipoConexion();
    });
    unawaited(
      AppLogger.info(
        category: 'contratos',
        action: 'Cambiar tipo de conexión',
        message:
            'Tipo de conexión cambiado a $_tipoConexion en contrato #${widget.contrato.id}.',
      ),
    );
  }

  void _onPaqueteSelected(PaqueteOption paquete) {
    setState(() {
      _selectedPaquete = paquete;
      if (_tipoConexion == 'pppoe' && paquete.idRouter != null) {
        for (final m in _currentMikrotiks) {
          if (m.id == paquete.idRouter) {
            _selectedMikrotik = m;
            break;
          }
        }
      }
    });
  }

  Future<void> _onNapSelected(InfraOption? nap) async {
    setState(() {
      _selectedNap = nap;
      _selectedPuertoNap = null;
      _puertosDisponibles = const [];
    });
    if (nap == null) return;

    setState(() => _isLoadingPuertos = true);
    try {
      final updated = await TecnicoApiService.fetchCatalogosInstalacion(
        widget.settings,
        contratoId: widget.contrato.id,
        verificarEstado: false,
        idCajaNap: nap.id,
      );
      if (!mounted) return;
      setState(() {
        _puertosDisponibles = updated.puertosDisponibles;
        _isLoadingPuertos = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingPuertos = false);
      }
    }
  }

  Future<void> _suggestNextIp() async {
    if (_selectedMikrotik == null && _selectedPaquete == null) {
      await _showAlert(
        title: 'Selecciona nodo o paquete',
        message: 'Elige primero un paquete o nodo MikroTik para sugerir una IP.',
      );
      return;
    }

    setState(() => _isFetchingIp = true);
    try {
      final suggested = await TecnicoApiService.fetchSiguienteIp(
        widget.settings,
        idMikrotik: _selectedMikrotik?.id,
        idPaquete: _selectedPaquete?.id,
      );
      if (!mounted) return;
      setState(() {
        _ipController.text = suggested;
        _isFetchingIp = false;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _isFetchingIp = false);
      await _showAlert(title: 'IP no disponible', message: err.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isFetchingIp = false);
      await _showAlert(
        title: 'Error',
        message: 'No se pudo obtener una IP sugerida.',
      );
    }
  }

  Future<void> _captureCurrentGps() async {
    setState(() => _isFetchingGps = true);
    try {
      final status = await Permission.locationWhenInUse.status;
      if (!status.isGranted) {
        final requested = await PermissionsHelper.requestLocation();
        if (!requested.isGranted) {
          if (mounted) {
            setState(() => _isFetchingGps = false);
            await _showAlert(
              title: 'Permiso de ubicación',
              message:
                  'Activa el permiso de ubicación para capturar las coordenadas GPS.',
            );
          }
          return;
        }
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _isFetchingGps = false);
          await _showAlert(
            title: 'GPS desactivado',
            message: 'Enciende el GPS del teléfono e intenta nuevamente.',
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final formatted =
          '${pos.latitude.toStringAsFixed(6)},${pos.longitude.toStringAsFixed(6)}';

      await AppLogger.success(
        category: 'contratos',
        action: 'Capturar GPS en sitio',
        message:
            'Coordenadas capturadas ($formatted) para contrato #${widget.contrato.id}.',
      );

      if (!mounted) return;
      setState(() {
        _coordsController.text = formatted;
        _isFetchingGps = false;
      });
    } catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Error al capturar GPS',
        message: 'No se pudo obtener la ubicación actual.',
        error: err,
        stackTrace: stack,
      );
      if (!mounted) return;
      setState(() => _isFetchingGps = false);
      await _showAlert(
        title: 'Error de GPS',
        message: 'No se pudo capturar tu ubicación actual ($err).',
      );
    }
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
                  'Habilita el permiso de cámara para tomar fotografías de instalación.',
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
      if (photo == null || !mounted) return;
      setState(() => _selectedPhotos.add(photo));
      await AppLogger.info(
        category: 'contratos',
        action: 'Foto instalación (cámara)',
        message:
            'Foto agregada en contrato #${widget.contrato.id} (total: ${_selectedPhotos.length}/3).',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Error cámara instalación',
        message: 'No se pudo tomar foto de instalación.',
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
      } catch (_) {
        final single = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
          imageQuality: 78,
        );
        if (single != null) photos = [single];
      }
      if (photos.isEmpty || !mounted) return;
      setState(() => _selectedPhotos.addAll(photos));
      await AppLogger.info(
        category: 'contratos',
        action: 'Fotos instalación (galería)',
        message:
            'Se agregaron ${photos.length} foto(s) en contrato #${widget.contrato.id} (total: ${_selectedPhotos.length}/3).',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'contratos',
        action: 'Error galería instalación',
        message: 'No se pudieron seleccionar fotos de galería.',
        error: err,
        stackTrace: stack,
      );
      if (mounted) {
        await _showAlert(
          title: 'Error de galería',
          message: 'No se pudo abrir la galería ($err).',
        );
      }
    }
  }

  Future<void> _showOptionSheet<T>({
    required String title,
    required List<T> options,
    required String Function(T item) labelBuilder,
    required ValueChanged<T?> onSelected,
    bool allowClear = false,
  }) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          if (allowClear)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                onSelected(null);
              },
              child: const Text('Ninguno'),
            ),
          ...options.map(
            (item) => CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                onSelected(item);
              },
              child: Text(labelBuilder(item)),
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: const Text('Cancelar'),
        ),
      ),
    );
  }

  String? _validateForm() {
    if (_selectedPhotos.length < 3) {
      return 'Debes adjuntar mínimo 3 fotografías de instalación.';
    }
    final resolvedPaqueteId =
        _selectedPaquete?.id ??
        widget.contrato.idPaquete ??
        _catalogos?.idPaqueteContrato;
    if (resolvedPaqueteId == null || resolvedPaqueteId <= 0) {
      return 'Selecciona un paquete disponible para la comunidad del contrato.';
    }
    if (_selectedMikrotik == null) {
      return 'Selecciona un nodo MikroTik.';
    }
    if (_tipoConexion == 'pppoe') {
      if (_pppoeUserController.text.trim().isEmpty) {
        return 'Ingresa el usuario PPPoE.';
      }
      if (_pppoePassController.text.trim().isEmpty) {
        return 'Ingresa la contraseña PPPoE.';
      }
    } else {
      if (_ipController.text.trim().isEmpty) {
        return 'La dirección IP del cliente es obligatoria para Simple Queue.';
      }
    }
    return null;
  }

  Future<void> _submitInstallation() async {
    FocusScope.of(context).unfocus();

    final validationError = _validateForm();
    if (validationError != null) {
      await AppLogger.warning(
        category: 'contratos',
        action: 'Validación de instalación',
        message: validationError,
      );
      if (mounted) {
        await _showAlert(
          title: 'Revisa los datos',
          message: validationError,
        );
      }
      return;
    }

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Confirmar instalación'),
        content: Text(
          'Se instalará el contrato ${widget.contrato.folio} con ${_selectedPhotos.length} fotografías, se creará el cliente en MikroTik y se enviará bienvenida por WhatsApp.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Instalar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSubmitting = true);

    try {
      final resolvedPaqueteId =
          _selectedPaquete?.id ??
          widget.contrato.idPaquete ??
          _catalogos!.idPaqueteContrato!;
      final result = await TecnicoApiService.instalarContrato(
        widget.settings,
        contratoId: widget.contrato.id,
        tipoConexion: _tipoConexion,
        idPaquete: resolvedPaqueteId,
        idMikrotik: _selectedMikrotik?.id,
        pppoeUsuario: _pppoeUserController.text.trim(),
        pppoePassword: _pppoePassController.text.trim(),
        ipCliente: _ipController.text.trim(),
        coordenadas: _coordsController.text.trim(),
        idAp: _selectedAp?.id,
        idCajaNap: _selectedNap?.id,
        puertoNap: _selectedPuertoNap,
        observacionesInstalacion: _obsController.text.trim(),
        imagePaths: _selectedPhotos.map((x) => x.path).toList(),
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      await showCupertinoDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => CupertinoAlertDialog(
          title: const Text('Instalación completada'),
          content: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cliente creado: #${result.numeroCliente}'),
                if (result.proximoPago.isNotEmpty)
                  Text('Próximo pago: ${result.proximoPago}'),
                const SizedBox(height: 6),
                Text(
                  'MikroTik: ${result.mikrotikSincronizado ? 'Sincronizado' : 'Revisar'}${result.mikrotikMensaje.isNotEmpty ? ' (${result.mikrotikMensaje})' : ''}',
                ),
                Text(
                  'WhatsApp: ${result.whatsappSuccess ? 'Enviado' : 'No enviado'}${result.whatsappMsg.isNotEmpty ? ' (${result.whatsappMsg})' : ''}',
                ),
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showAlert(
        title: 'No se pudo instalar',
        message: err.message,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showAlert(
        title: 'Error inesperado',
        message:
            'Ocurrió un error al completar la instalación. Revisa los registros.',
      );
    }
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

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final cardBg =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final hasEnoughPhotos = _selectedPhotos.length >= 3;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: Text('Instalar ${widget.contrato.folio}'),
      ),
      child: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: _isLoadingCatalogos
              ? const Center(child: CupertinoActivityIndicator(radius: 14))
              : _catalogosError != null
                  ? IosEmptyState(
                      icon: CupertinoIcons.wifi_exclamationmark,
                      title: 'Error al cargar catálogos',
                      subtitle: _catalogosError!,
                      actionLabel: 'Reintentar',
                      onAction: _loadCatalogos,
                    )
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        SliverSafeArea(
                          top: false,
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              // Paso 1: Evidencias fotográficas (mínimo 3)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 14, 16, 6),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 16,
                                        bottom: 8,
                                      ),
                                      child: Text(
                                        '1. EVIDENCIAS DE INSTALACIÓN',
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Fotografías obligatorias',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: labelColor,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: (hasEnoughPhotos
                                                          ? CupertinoColors
                                                              .systemGreen
                                                          : CupertinoColors
                                                              .systemOrange)
                                                      .resolveFrom(context)
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '${_selectedPhotos.length}/3 mínimo',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: (hasEnoughPhotos
                                                            ? CupertinoColors
                                                                .systemGreen
                                                            : CupertinoColors
                                                                .systemOrange)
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
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 10),
                                                  color: CupertinoColors
                                                      .tertiarySystemFill
                                                      .resolveFrom(context),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  onPressed: _isSubmitting
                                                      ? null
                                                      : _pickFromCamera,
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        CupertinoIcons
                                                            .camera_fill,
                                                        size: 18,
                                                        color: CupertinoColors
                                                            .systemBlue
                                                            .resolveFrom(
                                                                context),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        'Cámara',
                                                        style: TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: CupertinoColors
                                                              .systemBlue
                                                              .resolveFrom(
                                                                  context),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: CupertinoButton(
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 10),
                                                  color: CupertinoColors
                                                      .tertiarySystemFill
                                                      .resolveFrom(context),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  onPressed: _isSubmitting
                                                      ? null
                                                      : _pickFromGallery,
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        CupertinoIcons
                                                            .photo_on_rectangle,
                                                        size: 18,
                                                        color: CupertinoColors
                                                            .systemBlue
                                                            .resolveFrom(
                                                                context),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        'Galería',
                                                        style: TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: CupertinoColors
                                                              .systemBlue
                                                              .resolveFrom(
                                                                  context),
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
                                                scrollDirection:
                                                    Axis.horizontal,
                                                itemCount:
                                                    _selectedPhotos.length,
                                                separatorBuilder: (_, _) =>
                                                    const SizedBox(width: 10),
                                                itemBuilder: (context, index) {
                                                  final file =
                                                      _selectedPhotos[index];
                                                  return Stack(
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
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
                                                          onTap: () => setState(
                                                            () => _selectedPhotos
                                                                .removeAt(
                                                                    index),
                                                          ),
                                                          child: Container(
                                                            decoration:
                                                                BoxDecoration(
                                                              color: CupertinoColors
                                                                  .systemRed
                                                                  .resolveFrom(
                                                                      context),
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                            padding:
                                                                const EdgeInsets
                                                                    .all(3),
                                                            child: const Icon(
                                                              CupertinoIcons
                                                                  .xmark,
                                                              size: 14,
                                                              color:
                                                                  CupertinoColors
                                                                      .white,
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
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Paso 2: Tipo de conexión (solo editable si el contrato no trae paquete)
                              if (!_hasDefinedContractPackage)
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 12, 16, 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 16,
                                          bottom: 8,
                                        ),
                                        child: Text(
                                          '2. TIPO DE CONEXIÓN',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondaryColor,
                                          ),
                                        ),
                                      ),
                                      CupertinoSlidingSegmentedControl<String>(
                                        groupValue: _tipoConexion,
                                        children: const {
                                          'pppoe': Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text('PPPoE'),
                                          ),
                                          'estatica': Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text('Simple Queue'),
                                          ),
                                        },
                                        onValueChanged: _onTipoConexionChanged,
                                      ),
                                    ],
                                  ),
                                ),

                              // Paso 3: Configuración de Red
                              CupertinoListSection.insetGrouped(
                                header: Text(
                                  '${_hasDefinedContractPackage ? '2' : '3'}. CONFIGURACIÓN DE RED${widget.contrato.nombreComunidad.isNotEmpty ? ' · ${widget.contrato.nombreComunidad.toUpperCase()}' : ''}',
                                ),
                                children: [
                                  if (_hasDefinedContractPackage) ...[
                                    CupertinoListTile.notched(
                                      title: const Text('Paquete'),
                                      subtitle: Text(
                                        _selectedPaquete?.displayLabel ??
                                            (widget.contrato.nombrePaquete
                                                    .isNotEmpty
                                                ? widget.contrato.nombrePaquete
                                                : 'Paquete #${widget.contrato.idPaquete}'),
                                      ),
                                      additionalInfo: Text(
                                        _tipoConexion == 'pppoe'
                                            ? 'PPPoE'
                                            : 'Simple Queue',
                                      ),
                                    ),
                                    CupertinoListTile.notched(
                                      title: const Text('Día de corte'),
                                      additionalInfo:
                                          Text('Día $_effectiveDiaCorte'),
                                    ),
                                  ] else
                                    CupertinoListTile.notched(
                                      title: const Text('Paquete'),
                                      subtitle: Text(
                                        _selectedPaquete?.displayLabel ??
                                            (_currentPaquetes.isEmpty
                                                ? 'Sin paquetes disponibles en esta comunidad'
                                                : 'Seleccionar paquete'),
                                      ),
                                      trailing:
                                          const CupertinoListTileChevron(),
                                      onTap: _currentPaquetes.isEmpty
                                          ? null
                                          : () =>
                                              _showOptionSheet<PaqueteOption>(
                                                title: _tipoConexion == 'pppoe'
                                                    ? 'Paquetes PPPoE'
                                                    : 'Paquetes Simple Queue',
                                                options: _currentPaquetes,
                                                labelBuilder: (p) =>
                                                    p.displayLabel,
                                                onSelected: (p) {
                                                  if (p != null) {
                                                    _onPaqueteSelected(p);
                                                  }
                                                },
                                              ),
                                    ),
                                  CupertinoListTile.notched(
                                    title: const Text('Nodo MikroTik'),
                                    subtitle: Text(
                                      _selectedMikrotik?.displayLabel ??
                                          'Seleccionar MikroTik',
                                    ),
                                    trailing: const CupertinoListTileChevron(),
                                    onTap: _currentMikrotiks.isEmpty
                                        ? null
                                        : () =>
                                            _showOptionSheet<MikrotikOption>(
                                              title: 'Nodo MikroTik',
                                              options: _currentMikrotiks,
                                              labelBuilder: (m) =>
                                                  m.displayLabel,
                                              onSelected: (m) {
                                                if (m != null) {
                                                  setState(
                                                    () =>
                                                        _selectedMikrotik = m,
                                                  );
                                                }
                                              },
                                            ),
                                  ),
                                  if (_tipoConexion == 'pppoe') ...[
                                    CupertinoFormRow(
                                      prefix: const SizedBox(
                                        width: 112,
                                        child: Text('Usuario PPPoE'),
                                      ),
                                      child: CupertinoTextField.borderless(
                                        controller: _pppoeUserController,
                                        placeholder: 'Ej. cmendez_pppoe',
                                        autocorrect: false,
                                        enableSuggestions: false,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                          horizontal: 6,
                                        ),
                                      ),
                                    ),
                                    CupertinoFormRow(
                                      prefix: const SizedBox(
                                        width: 112,
                                        child: Text('Contraseña'),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child:
                                                CupertinoTextField.borderless(
                                              controller: _pppoePassController,
                                              placeholder: 'Contraseña PPPoE',
                                              obscureText: _obscurePppoePass,
                                              autocorrect: false,
                                              enableSuggestions: false,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 10,
                                                horizontal: 6,
                                              ),
                                            ),
                                          ),
                                          CupertinoButton(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: const Size(36, 36),
                                            onPressed: () => setState(
                                              () => _obscurePppoePass =
                                                  !_obscurePppoePass,
                                            ),
                                            child: Icon(
                                              _obscurePppoePass
                                                  ? CupertinoIcons.eye
                                                  : CupertinoIcons.eye_slash,
                                              size: 19,
                                              color: secondaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  CupertinoFormRow(
                                    prefix: SizedBox(
                                      width: 112,
                                      child: Text(
                                        _tipoConexion == 'pppoe'
                                            ? 'IP (Opcional)'
                                            : 'IP Cliente',
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: CupertinoTextField.borderless(
                                            controller: _ipController,
                                            placeholder: _tipoConexion ==
                                                    'pppoe'
                                                ? 'Vacío = pool dinámico'
                                                : 'Ej. 192.168.50.24',
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            autocorrect: false,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 6,
                                            ),
                                          ),
                                        ),
                                        CupertinoButton(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          minimumSize: const Size(36, 36),
                                          onPressed: _isFetchingIp
                                              ? null
                                              : _suggestNextIp,
                                          child: _isFetchingIp
                                              ? const CupertinoActivityIndicator(
                                                  radius: 9,
                                                )
                                              : const Text(
                                                  'Sugerir IP',
                                                  style:
                                                      TextStyle(fontSize: 13),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              // Paso 4: Datos opcionales de campo
                              CupertinoListSection.insetGrouped(
                                header: Text(
                                  '${_hasDefinedContractPackage ? '3' : '4'}. DATOS DE CAMPO',
                                ),
                                children: [
                                  CupertinoFormRow(
                                    prefix: const SizedBox(
                                      width: 112,
                                      child: Text('GPS'),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: CupertinoTextField.borderless(
                                            controller: _coordsController,
                                            placeholder: 'lat,lng',
                                            autocorrect: false,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 6,
                                            ),
                                          ),
                                        ),
                                        CupertinoButton(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          minimumSize: const Size(36, 36),
                                          onPressed: _isFetchingGps
                                              ? null
                                              : _captureCurrentGps,
                                          child: _isFetchingGps
                                              ? const CupertinoActivityIndicator(
                                                  radius: 9,
                                                )
                                              : const Icon(
                                                  CupertinoIcons.location_fill,
                                                  size: 19,
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_catalogos != null &&
                                      _catalogos!.antenas.isNotEmpty)
                                    CupertinoListTile.notched(
                                      title: const Text('Antena AP'),
                                      additionalInfo: Text(
                                        _selectedAp?.nombre ?? 'Opcional',
                                      ),
                                      trailing:
                                          const CupertinoListTileChevron(),
                                      onTap: () =>
                                          _showOptionSheet<InfraOption>(
                                        title: 'Antena AP',
                                        options: _catalogos!.antenas,
                                        allowClear: true,
                                        labelBuilder: (a) => a.nombre,
                                        onSelected: (a) =>
                                            setState(() => _selectedAp = a),
                                      ),
                                    ),
                                  if (_catalogos != null &&
                                      _catalogos!.cajasNap.isNotEmpty) ...[
                                    CupertinoListTile.notched(
                                      title: const Text('Caja NAP'),
                                      additionalInfo: Text(
                                        _selectedNap?.displayLabel ??
                                            'Opcional',
                                      ),
                                      trailing:
                                          const CupertinoListTileChevron(),
                                      onTap: () =>
                                          _showOptionSheet<InfraOption>(
                                        title: 'Caja NAP',
                                        options: _catalogos!.cajasNap,
                                        allowClear: true,
                                        labelBuilder: (n) => n.displayLabel,
                                        onSelected: (n) =>
                                            unawaited(_onNapSelected(n)),
                                      ),
                                    ),
                                    if (_selectedNap != null)
                                      CupertinoListTile.notched(
                                        title: const Text('Puerto NAP'),
                                        additionalInfo: _isLoadingPuertos
                                            ? const CupertinoActivityIndicator(
                                                radius: 9,
                                              )
                                            : Text(
                                                _selectedPuertoNap != null
                                                    ? 'Puerto $_selectedPuertoNap'
                                                    : (_puertosDisponibles
                                                            .isEmpty
                                                        ? 'Sin puertos libres'
                                                        : 'Seleccionar'),
                                              ),
                                        trailing:
                                            const CupertinoListTileChevron(),
                                        onTap: _puertosDisponibles.isEmpty
                                            ? null
                                            : () => _showOptionSheet<int>(
                                                  title: 'Puerto NAP',
                                                  options: _puertosDisponibles,
                                                  allowClear: true,
                                                  labelBuilder: (p) =>
                                                      'Puerto $p',
                                                  onSelected: (p) => setState(
                                                    () =>
                                                        _selectedPuertoNap = p,
                                                  ),
                                                ),
                                      ),
                                  ],
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: CupertinoTextField(
                                      controller: _obsController,
                                      placeholder:
                                          'Observaciones de instalación (potencia óptica, ubicación ONU...)',
                                      maxLines: 3,
                                      minLines: 2,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: CupertinoColors
                                            .tertiarySystemGroupedBackground
                                            .resolveFrom(context),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 36),
                                child: CupertinoButton.filled(
                                  borderRadius: BorderRadius.circular(12),
                                  onPressed:
                                      (_isSubmitting || !hasEnoughPhotos)
                                          ? null
                                          : _submitInstallation,
                                  child: _isSubmitting
                                      ? const CupertinoActivityIndicator(
                                          color: CupertinoColors.white,
                                        )
                                      : const Text(
                                          'Confirmar instalación',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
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

