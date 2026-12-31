import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `true` cuando Finanzas corre como app independiente (Slay Finanzas).
/// En ese modo no existe "Volver a Slay" y la sesión se cierra desde «Más».
final financeStandaloneProvider = Provider<bool>((ref) => false);
