import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Supplies the current Firebase ID token. Tests can inject a deterministic
/// provider; production defaults to the currently signed-in Firebase user.
typedef Fan2030AuthTokenProvider = Future<String?> Function();

class Fan2030AiService {
  Fan2030AiService({
    http.Client? client,
    String? endpoint,
    Fan2030AuthTokenProvider? tokenProvider,
    this.timeout = const Duration(seconds: 12),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _endpoint = endpoint ?? const String.fromEnvironment('SIRSIR_AI_ENDPOINT'),
        _tokenProvider = tokenProvider ?? _firebaseToken;

  final http.Client _client;
  final bool _ownsClient;
  final String _endpoint;
  final Fan2030AuthTokenProvider _tokenProvider;
  final Duration timeout;

  static Future<String?> _firebaseToken() async {
    return FirebaseAuth.instance.currentUser?.getIdToken();
  }

  static const _languages = {'ar', 'en', 'fr', 'es'};

  String _message(String language, String ar, String en, String fr, String es) {
    switch (language) {
      case 'en': return en;
      case 'fr': return fr;
      case 'es': return es;
      default: return ar;
    }
  }

  Future<String> ask({
    required String message,
    required String language,
  }) async {
    final normalized = message.trim();
    if (normalized.isEmpty || normalized.length > 2000 || !_languages.contains(language)) {
      throw Fan2030AiException(_message(
        language,
        'يرجى كتابة سؤال صحيح باللغة المدعومة.',
        'Enter a valid question in a supported language.',
        'Saisissez une question valide dans une langue prise en charge.',
        'Escribe una pregunta válida en un idioma compatible.',
      ));
    }

    final uri = Uri.tryParse(_endpoint);
    final localHttpAllowed = !kReleaseMode &&
        uri != null &&
        uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1');
    if (uri == null ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        !(uri.scheme == 'https' || localHttpAllowed)) {
      throw Fan2030AiException(_message(
        language,
        'خدمة المرشد غير مهيأة بعنوان آمن.',
        'The assistant is not configured with a secure endpoint.',
        'Le service assistant ne dispose pas d’une adresse sécurisée.',
        'El asistente no tiene configurado un endpoint seguro.',
      ));
    }

    final totalTimer = Stopwatch()..start();
    String? token;
    try {
      token = await _tokenProvider().timeout(timeout);
    } on TimeoutException {
      throw Fan2030AiException(_message(
        language,
        'انتهت مهلة التحقق من الحساب. حاول مجدداً.',
        'Account verification timed out. Please retry.',
        'La vérification du compte a expiré. Réessayez.',
        'La verificación de la cuenta agotó el tiempo. Inténtalo de nuevo.',
      ));
    } catch (_) {
      throw Fan2030AiException(_message(
        language,
        'تعذر التحقق من الحساب. أعد تسجيل الدخول.',
        'Could not verify your account. Please sign in again.',
        'Impossible de vérifier votre compte. Reconnectez-vous.',
        'No se pudo verificar tu cuenta. Inicia sesión de nuevo.',
      ));
    }
    if (token == null || token.trim().isEmpty) {
      throw Fan2030AiException(_message(
        language,
        'سجّل الدخول إلى SirSir لاستخدام المرشد.',
        'Sign in to SirSir to use the assistant.',
        'Connectez-vous à SirSir pour utiliser l’assistant.',
        'Inicia sesión en SirSir para usar el asistente.',
      ));
    }

    final remainingTimeout = timeout - totalTimer.elapsed;
    if (remainingTimeout <= Duration.zero) {
      throw Fan2030AiException(_message(
        language,
        'انتهت المهلة الإجمالية للطلب. حاول مجدداً.',
        'The overall request timed out. Please retry.',
        'Le délai total de la demande a expiré. Réessayez.',
        'La solicitud superó el tiempo total permitido. Inténtalo de nuevo.',
      ));
    }

    try {
      final response = await _client.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': normalized, 'language': language}),
      ).timeout(remainingTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String? code;
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic> && decoded['error'] is String) {
            code = decoded['error'] as String;
          }
        } catch (_) {
          // Ignore untrusted response bodies and use the safe status fallback.
        }
        final safeMessage = switch (code) {
          'assistant_unavailable' => _message(
            language,
            'المرشد الذكي غير متاح حالياً. يمكنك استعمال دليل العبارات دون إنترنت.',
            'The AI assistant is currently unavailable. The offline phrasebook remains available.',
            'L’assistant IA est indisponible. Le guide de phrases hors ligne reste accessible.',
            'El asistente IA no está disponible. El libro de frases sin conexión sigue disponible.',
          ),
          'unauthorized' || 'authentication_service_unavailable' => _message(
            language,
            'تعذر التحقق من جلسة الدخول. أعد تسجيل الدخول.',
            'Your sign-in session could not be verified. Please sign in again.',
            'La session n’a pas pu être vérifiée. Reconnectez-vous.',
            'No se pudo verificar tu sesión. Inicia sesión de nuevo.',
          ),
          'rate_limited' => _message(
            language,
            'وصلت إلى حد الطلبات مؤقتاً. حاول بعد قليل.',
            'The temporary request limit was reached. Try again shortly.',
            'La limite temporaire de requêtes est atteinte. Réessayez bientôt.',
            'Se alcanzó el límite temporal de solicitudes. Inténtalo más tarde.',
          ),
          'upstream_timeout' => _message(
            language,
            'استغرقت الإجابة وقتاً طويلاً. حاول مجدداً.',
            'The response took too long. Please try again.',
            'La réponse a pris trop de temps. Réessayez.',
            'La respuesta tardó demasiado. Inténtalo de nuevo.',
          ),
          'provider_quota_exceeded' => _message(
            language,
            'تم بلوغ حصة خدمة الذكاء الاصطناعي حالياً. حاول لاحقاً.',
            'The AI service quota has been reached. Please try again later.',
            'Le quota du service IA est atteint. Réessayez plus tard.',
            'Se alcanzó la cuota del servicio de IA. Inténtalo más tarde.',
          ),
          _ => _message(
            language,
            'تعذر الحصول على إجابة حالياً.',
            'An answer is unavailable right now.',
            'Une réponse est indisponible pour le moment.',
            'La respuesta no está disponible en este momento.',
          ),
        };
        throw Fan2030AiException(safeMessage);
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['reply'] is! String ||
          (decoded['reply'] as String).trim().isEmpty) {
        throw Fan2030AiException(_message(
          language,
          'وصل رد غير صالح من الخدمة.',
          'The service returned an invalid response.',
          'Le service a renvoyé une réponse invalide.',
          'El servicio devolvió una respuesta no válida.',
        ));
      }
      return (decoded['reply'] as String).trim();
    } on TimeoutException {
      throw Fan2030AiException(_message(
        language,
        'انتهت مهلة الاتصال. حاول مجدداً.',
        'The connection timed out. Please retry.',
        'Le délai de connexion a expiré. Réessayez.',
        'Se agotó el tiempo de conexión. Inténtalo de nuevo.',
      ));
    } on Fan2030AiException {
      rethrow;
    } on FormatException {
      throw Fan2030AiException(_message(
        language,
        'تعذر قراءة رد الخدمة.',
        'Could not read the service response.',
        'Impossible de lire la réponse du service.',
        'No se pudo leer la respuesta del servicio.',
      ));
    } catch (_) {
      throw Fan2030AiException(_message(
        language,
        'تعذر الاتصال بالخدمة. تحقق من الإنترنت.',
        'Could not connect to the service. Check your connection.',
        'Impossible de joindre le service. Vérifiez votre connexion.',
        'No se pudo conectar con el servicio. Comprueba tu conexión.',
      ));
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class Fan2030AiException implements Exception {
  const Fan2030AiException(this.message);
  final String message;

  @override
  String toString() => message;
}
