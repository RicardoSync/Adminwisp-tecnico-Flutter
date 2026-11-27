import 'package:permission_handler/permission_handler.dart';

import 'app_logger.dart';

class DevicePermissionsStatus {
  final PermissionStatus location;
  final PermissionStatus camera;

  const DevicePermissionsStatus({
    required this.location,
    required this.camera,
  });
}

class PermissionsHelper {
  PermissionsHelper._();

  static Future<DevicePermissionsStatus> checkAll() async {
    try {
      final locationStatus = await Permission.locationWhenInUse.status;
      final cameraStatus = await Permission.camera.status;
      return DevicePermissionsStatus(
        location: locationStatus,
        camera: cameraStatus,
      );
    } catch (err, stack) {
      await AppLogger.error(
        category: 'permisos',
        action: 'Consultar permisos',
        message: 'No se pudo consultar el estado de permisos del dispositivo.',
        error: err,
        stackTrace: stack,
      );
      return const DevicePermissionsStatus(
        location: PermissionStatus.denied,
        camera: PermissionStatus.denied,
      );
    }
  }

  static Future<PermissionStatus> requestLocation() async {
    return _request(
      permission: Permission.locationWhenInUse,
      name: 'Ubicación',
    );
  }

  static Future<PermissionStatus> requestCamera() async {
    return _request(
      permission: Permission.camera,
      name: 'Cámara',
    );
  }

  static Future<PermissionStatus> _request({
    required Permission permission,
    required String name,
  }) async {
    try {
      await AppLogger.info(
        category: 'permisos',
        action: 'Solicitar permiso',
        message: 'Solicitando permiso de $name al sistema.',
      );

      final status = await permission.request();

      if (status.isGranted || status.isLimited) {
        await AppLogger.success(
          category: 'permisos',
          action: 'Permiso concedido',
          message: 'Permiso de $name concedido (${status.name}).',
        );
      } else if (status.isPermanentlyDenied) {
        await AppLogger.warning(
          category: 'permisos',
          action: 'Permiso bloqueado',
          message:
              'Permiso de $name denegado permanentemente. Se requiere habilitarlo desde ajustes del sistema.',
        );
      } else {
        await AppLogger.warning(
          category: 'permisos',
          action: 'Permiso denegado',
          message: 'Permiso de $name no concedido (${status.name}).',
        );
      }
      return status;
    } catch (err, stack) {
      await AppLogger.error(
        category: 'permisos',
        action: 'Error en permiso',
        message: 'Error al solicitar permiso de $name.',
        error: err,
        stackTrace: stack,
      );
      return PermissionStatus.denied;
    }
  }

  static Future<bool> openSystemSettings() async {
    await AppLogger.info(
      category: 'permisos',
      action: 'Abrir ajustes del sistema',
      message: 'Redirigiendo a los ajustes del sistema para gestionar permisos.',
    );
    return openAppSettings();
  }

  static String labelForStatus(PermissionStatus status) {
    if (status.isGranted) return 'Permitido';
    if (status.isLimited) return 'Limitado';
    if (status.isPermanentlyDenied) return 'Bloqueado';
    if (status.isRestricted) return 'Restringido';
    return 'Pendiente';
  }
}

