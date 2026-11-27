import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/local_database.dart';
import '../helpers/app_logger.dart';
import '../helpers/permissions_helper.dart';
import '../models/app_settings.dart';
import '../theme/apple_theme.dart';
import 'logs_screen.dart';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({
    super.key,
    required this.settingsNotifier,
  });

  final ValueNotifier<AppSettings?> settingsNotifier;

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  final TextEditingController _baseUrlController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _subdomainController = TextEditingController();
  final TextEditingController _techIdController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _obscureToken = true;
  bool _hasSavedSettings = false;

  DevicePermissionsStatus _permissions = const DevicePermissionsStatus(
    location: PermissionStatus.denied,
    camera: PermissionStatus.denied,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _tokenController.dispose();
    _subdomainController.dispose();
    _techIdController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadSettings(),
      _refreshPermissions(),
    ]);
  }

  Future<void> _loadSettings() async {
    try {
      final saved = await LocalDatabase.instance.getSettings();
      if (!mounted) return;
      setState(() {
        _hasSavedSettings = saved != null;
        if (saved != null) {
          _baseUrlController.text = saved.baseUrl;
          _tokenController.text = saved.securityToken;
          _subdomainController.text = saved.subdomain;
          _techIdController.text = saved.technicianUserId.toString();
        } else {
          _baseUrlController.clear();
          _tokenController.clear();
          _subdomainController.clear();
          _techIdController.clear();
        }
        _isLoading = false;
      });
      widget.settingsNotifier.value = saved;
    } catch (err, stack) {
      await AppLogger.error(
        category: 'ajustes',
        action: 'Cargar configuración',
        message: 'No se pudo cargar la configuración guardada.',
        error: err,
        stackTrace: stack,
      );
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshPermissions() async {
    final status = await PermissionsHelper.checkAll();
    if (!mounted) return;
    setState(() => _permissions = status);
  }

  String? _validateInputs() {
    final baseUrl = _baseUrlController.text.trim();
    final token = _tokenController.text.trim();
    final subdomain = _subdomainController.text.trim();
    final techIdRaw = _techIdController.text.trim();

    if (baseUrl.isEmpty) {
      return 'Ingresa la URL base del servidor.';
    }
    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'La URL base debe iniciar con http:// o https:// y tener un dominio válido.';
    }
    if (token.isEmpty) {
      return 'Ingresa el token de seguridad.';
    }
    if (subdomain.isEmpty) {
      return 'Ingresa el subdominio.';
    }
    if (subdomain.contains(' ')) {
      return 'El subdominio no debe contener espacios.';
    }
    if (techIdRaw.isEmpty) {
      return 'Ingresa el ID de usuario técnico.';
    }
    final parsedId = int.tryParse(techIdRaw);
    if (parsedId == null || parsedId <= 0) {
      return 'El ID de usuario técnico debe ser un número entero mayor a 0.';
    }
    return null;
  }

  Future<void> _saveSettings() async {
    FocusScope.of(context).unfocus();

    final validationError = _validateInputs();
    if (validationError != null) {
      await AppLogger.warning(
        category: 'ajustes',
        action: 'Validación de configuración',
        message: validationError,
      );
      if (!mounted) return;
      await _showAlert(
        title: 'Datos incompletos',
        message: validationError,
      );
      return;
    }

    setState(() => _isSaving = true);
    final wasEditing = _hasSavedSettings;

    try {
      final settings = AppSettings(
        baseUrl: _baseUrlController.text.trim(),
        securityToken: _tokenController.text.trim(),
        subdomain: _subdomainController.text.trim(),
        technicianUserId: int.parse(_techIdController.text.trim()),
        updatedAt: DateTime.now(),
      );

      final saved = await LocalDatabase.instance.upsertSettings(settings);
      widget.settingsNotifier.value = saved;

      await AppLogger.success(
        category: 'ajustes',
        action: wasEditing ? 'Editar configuración' : 'Guardar configuración',
        message:
            'Configuración ${wasEditing ? 'actualizada' : 'guardada'} correctamente (${saved.subdomain}, ID ${saved.technicianUserId}).',
        details: 'URL Base: ${saved.baseUrl}\nSubdominio: ${saved.subdomain}',
      );

      if (!mounted) return;
      setState(() {
        _hasSavedSettings = true;
        _isSaving = false;
      });

      await _showAlert(
        title: wasEditing ? 'Cambios guardados' : 'Configuración guardada',
        message: 'Los datos de conexión se guardaron en el dispositivo.',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'ajustes',
        action: 'Guardar configuración',
        message: 'Error al guardar la configuración en la base de datos local.',
        error: err,
        stackTrace: stack,
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      await _showAlert(
        title: 'No se pudo guardar',
        message: 'Ocurrió un error al almacenar los datos. Revisa los registros.',
      );
    }
  }

  Future<void> _confirmDeleteSettings() async {
    FocusScope.of(context).unfocus();

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          title: const Text('Eliminar configuración'),
          content: const Text(
            'Se borrarán la URL base, el token de seguridad, el subdominio y el ID del técnico guardados en este dispositivo.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      await AppLogger.info(
        category: 'ajustes',
        action: 'Cancelar eliminación',
        message: 'El usuario canceló la eliminación de la configuración.',
      );
      return;
    }

    try {
      await LocalDatabase.instance.deleteSettings();
      widget.settingsNotifier.value = null;

      await AppLogger.success(
        category: 'ajustes',
        action: 'Eliminar configuración',
        message: 'La configuración local fue eliminada correctamente.',
      );

      if (!mounted) return;
      setState(() {
        _hasSavedSettings = false;
        _baseUrlController.clear();
        _tokenController.clear();
        _subdomainController.clear();
        _techIdController.clear();
      });

      await _showAlert(
        title: 'Configuración eliminada',
        message: 'Se eliminaron los datos guardados correctamente.',
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'ajustes',
        action: 'Eliminar configuración',
        message: 'Error al eliminar la configuración local.',
        error: err,
        stackTrace: stack,
      );
      if (!mounted) return;
      await _showAlert(
        title: 'Error al eliminar',
        message: 'No fue posible eliminar los datos. Revisa los registros.',
      );
    }
  }

  Future<void> _handlePermissionTap({
    required PermissionStatus currentStatus,
    required Future<PermissionStatus> Function() requestFn,
  }) async {
    if (currentStatus.isPermanentlyDenied) {
      await PermissionsHelper.openSystemSettings();
      return;
    }
    await requestFn();
    await _refreshPermissions();
  }

  Future<void> _openLogsScreen() async {
    await AppLogger.info(
      category: 'navegacion',
      action: 'Abrir registros',
      message: 'El usuario accedió a la pantalla de registros de la app.',
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => const LogsScreen(),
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

  Widget _buildFieldRow({
    required String label,
    required TextEditingController controller,
    required String placeholder,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
    Widget? trailing,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return CupertinoFormRow(
      prefix: SizedBox(
        width: 112,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: CupertinoTextField.borderless(
              controller: controller,
              placeholder: placeholder,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              obscureText: obscureText,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: textInputAction,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              style: TextStyle(
                fontSize: 16,
                color: CupertinoColors.label.resolveFrom(context),
              ),
              placeholderStyle: TextStyle(
                fontSize: 16,
                color: CupertinoColors.placeholderText.resolveFrom(context),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            const CupertinoSliverNavigationBar(
              largeTitle: Text('Ajustes'),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CupertinoActivityIndicator(radius: 14)),
              )
            else
              SliverSafeArea(
                top: false,
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    CupertinoFormSection.insetGrouped(
                      header: const Text('CONEXIÓN'),
                      children: [
                        _buildFieldRow(
                          label: 'URL Base',
                          controller: _baseUrlController,
                          placeholder: 'https://miwispro.net/',
                          keyboardType: TextInputType.url,
                        ),
                        _buildFieldRow(
                          label: 'Token',
                          controller: _tokenController,
                          placeholder: 'Token de seguridad',
                          obscureText: _obscureToken,
                          trailing: CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(36, 36),
                            onPressed: () {
                              setState(() => _obscureToken = !_obscureToken);
                              unawaited(
                                AppLogger.info(
                                  category: 'ajustes',
                                  action: 'Visibilidad de token',
                                  message: _obscureToken
                                      ? 'Token ocultado en pantalla.'
                                      : 'Token mostrado en pantalla.',
                                ),
                              );
                            },
                            child: Icon(
                              _obscureToken
                                  ? CupertinoIcons.eye
                                  : CupertinoIcons.eye_slash,
                              size: 20,
                              color: CupertinoColors.secondaryLabel
                                  .resolveFrom(context),
                            ),
                          ),
                        ),
                        _buildFieldRow(
                          label: 'Subdominio',
                          controller: _subdomainController,
                          placeholder: 'demo',
                          keyboardType: TextInputType.text,
                        ),
                        _buildFieldRow(
                          label: 'ID Técnico',
                          controller: _techIdController,
                          placeholder: 'Ej. 5',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.done,
                        ),
                      ],
                    ),
                    CupertinoListSection.insetGrouped(
                      children: [
                        CupertinoListTile(
                          title: Center(
                            child: _isSaving
                                ? const CupertinoActivityIndicator()
                                : Text(
                                    _hasSavedSettings
                                        ? 'Guardar cambios'
                                        : 'Guardar configuración',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.systemBlue
                                          .resolveFrom(context),
                                    ),
                                  ),
                          ),
                          onTap: _isSaving ? null : _saveSettings,
                        ),
                        if (_hasSavedSettings)
                          CupertinoListTile(
                            title: Center(
                              child: Text(
                                'Eliminar configuración',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                  color: CupertinoColors.systemRed
                                      .resolveFrom(context),
                                ),
                              ),
                            ),
                            onTap: _isSaving ? null : _confirmDeleteSettings,
                          ),
                      ],
                    ),
                    CupertinoListSection.insetGrouped(
                      header: const Text('REGISTROS'),
                      children: [
                        CupertinoListTile.notched(
                          leading: const IosIconBadge(
                            icon: CupertinoIcons.doc_text_search,
                            backgroundColor: CupertinoColors.systemIndigo,
                          ),
                          title: const Text('Registros de la app'),
                          subtitle: const Text('Consultar actividad por día'),
                          trailing: const CupertinoListTileChevron(),
                          onTap: _openLogsScreen,
                        ),
                      ],
                    ),
                    CupertinoListSection.insetGrouped(
                      header: const Text('PERMISOS DEL DISPOSITIVO'),
                      children: [
                        CupertinoListTile.notched(
                          leading: const IosIconBadge(
                            icon: CupertinoIcons.location_fill,
                            backgroundColor: CupertinoColors.systemBlue,
                          ),
                          title: const Text('Ubicación'),
                          additionalInfo: Text(
                            PermissionsHelper.labelForStatus(
                              _permissions.location,
                            ),
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _handlePermissionTap(
                            currentStatus: _permissions.location,
                            requestFn: PermissionsHelper.requestLocation,
                          ),
                        ),
                        CupertinoListTile.notched(
                          leading: const IosIconBadge(
                            icon: CupertinoIcons.camera_fill,
                            backgroundColor: CupertinoColors.systemGrey,
                          ),
                          title: const Text('Cámara'),
                          additionalInfo: Text(
                            PermissionsHelper.labelForStatus(
                              _permissions.camera,
                            ),
                          ),
                          trailing: const CupertinoListTileChevron(),
                          onTap: () => _handlePermissionTap(
                            currentStatus: _permissions.camera,
                            requestFn: PermissionsHelper.requestCamera,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
