import 'package:url_launcher/url_launcher.dart';

import '../models/ticket_models.dart';
import 'app_logger.dart';

class MapsHelper {
  MapsHelper._();

  /// Abre Google Maps enviando exclusivamente las coordenadas (lat,lng).
  static Future<bool> openGoogleMapsByCoordinates({
    required GeoCoordinates coordinates,
    int? ticketId,
  }) async {
    final coordParam = '${coordinates.latitude},${coordinates.longitude}';
    final candidates = <({Uri uri, LaunchMode mode, String label})>[
      (
        uri: Uri.parse('geo:$coordParam?q=$coordParam'),
        mode: LaunchMode.externalApplication,
        label: 'geo intent',
      ),
      (
        uri: Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$coordParam',
        ),
        mode: LaunchMode.externalApplication,
        label: 'Google Maps HTTPS externo',
      ),
      (
        uri: Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$coordParam',
        ),
        mode: LaunchMode.platformDefault,
        label: 'Google Maps navegador',
      ),
    ];

    await AppLogger.info(
      category: 'mapa',
      action: 'Abrir Google Maps',
      message:
          'Abriendo ubicación por coordenadas ($coordParam)${ticketId != null ? ' para ticket #$ticketId' : ''}.',
    );

    Object? lastError;
    StackTrace? lastStack;

    for (final candidate in candidates) {
      try {
        final launched = await launchUrl(
          candidate.uri,
          mode: candidate.mode,
        );
        if (launched) {
          await AppLogger.success(
            category: 'mapa',
            action: 'Google Maps abierto',
            message:
                'Se abrió Google Maps (${candidate.label}) con coordenadas $coordParam.',
          );
          return true;
        }
      } catch (err, stack) {
        lastError = err;
        lastStack = stack;
      }
    }

    await AppLogger.error(
      category: 'mapa',
      action: 'No se pudo abrir Google Maps',
      message:
          'No se pudo abrir ninguna app de mapas para las coordenadas $coordParam.',
      error: lastError,
      stackTrace: lastStack,
    );
    return false;
  }
}
