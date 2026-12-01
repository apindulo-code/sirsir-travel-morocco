import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;


String _localizedMessage(String language, String ar, String en, String fr, String es) {
  switch (language) {
    case 'en': return en;
    case 'fr': return fr;
    case 'es': return es;
    default: return ar;
  }
}

/// Secure client for the SirSir AI backend.
///
/// The Gemini API key must remain on the server. The mobile app only calls
/// this authenticated/configured backend endpoint.
typedef AiAuthTokenProvider = Future<String?> Function();

class AiTripPlannerService {
  AiTripPlannerService({
    http.Client? client,
    String? endpoint,
    AiAuthTokenProvider? tokenProvider,
    this.timeout = const Duration(seconds: 30),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _endpoint = endpoint ?? const String.fromEnvironment('SIRSIR_AI_ENDPOINT'),
        _tokenProvider = tokenProvider;

  final http.Client _client;
  final bool _ownsClient;
  final String _endpoint;
  final AiAuthTokenProvider? _tokenProvider;
  final Duration timeout;

  Future<String> ask({
    required String question,
    required String language,
  }) async {
    final normalizedQuestion = question.trim();
    if (normalizedQuestion.isEmpty) {
      throw AiTripPlannerException(_localizedMessage(language, 'اكتب سؤالك أولاً.', "Write your question first.", "Écrivez d’abord votre question.", "Escribe primero tu pregunta."));
    }
    if (normalizedQuestion.length > 2000) {
      throw AiTripPlannerException(_localizedMessage(language, 'يجب ألا يتجاوز السؤال 2000 حرف.', "Your question must not exceed 2,000 characters.", "Votre question ne doit pas dépasser 2 000 caractères.", "La pregunta no debe superar los 2.000 caracteres."));
    }

    final uri = Uri.tryParse(_endpoint);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        !(uri.scheme == 'https' ||
            (!kReleaseMode &&
                uri.scheme == 'http' &&
                (uri.host == 'localhost' || uri.host == '127.0.0.1')))) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'خدمة المرشد الذكي غير مهيأة. يلزم إعداد عنوان الخادم الآمن.', "The AI guide is not configured. A secure server endpoint must be set.", "Le guide IA n’est pas configuré. Une adresse de serveur sécurisée doit être définie.", "La guía de IA no está configurada. Debe establecerse una dirección de servidor segura."),
      );
    }

    final tokenProvider = _tokenProvider;
    if (tokenProvider == null) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'يلزم تسجيل الدخول لاستخدام المرشد الذكي.', "Sign in to use the AI guide.", "Connectez-vous pour utiliser le guide IA.", "Inicia sesión para usar la guía de IA."),
      );
    }

    String? token;
    try {
      token = await tokenProvider();
    } catch (_) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'تعذر التحقق من الحساب. أعد تسجيل الدخول ثم حاول مجدداً.', "Could not verify your account. Sign in again and retry.", "Impossible de vérifier votre compte. Reconnectez-vous puis réessayez.", "No se pudo verificar tu cuenta. Vuelve a iniciar sesión e inténtalo de nuevo."),
      );
    }
    if (token == null || token.trim().isEmpty) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'سجل الدخول إلى حساب SirSir لاستخدام المرشد الذكي.', "Sign in to your SirSir account to use the AI guide.", "Connectez-vous à votre compte SirSir pour utiliser le guide IA.", "Inicia sesión en tu cuenta SirSir para usar la guía de IA."),
      );
    }

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json; charset=utf-8',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'message': normalizedQuestion,
              'language': language,
            }),
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // The Worker deliberately returns a small allow-listed error code.
        // Parse only that code; never surface provider response bodies or secrets.
        String? backendError;
        try {
          final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
          if (errorBody is Map<String, dynamic> &&
              errorBody['error'] is String) {
            backendError = errorBody['error'] as String;
          }
        } catch (_) {
          // Keep the status-based fallback for non-JSON responses.
        }

        final message = switch (backendError) {
          'authentication_service_unavailable' =>
            _localizedMessage(language,
              'تعذر التحقق من حساب Firebase حالياً. لم يصل الطلب إلى مرحلة توليد الإجابة.',
              "Firebase account verification is temporarily unavailable. The request did not reach answer generation.",
              "La vérification du compte Firebase est temporairement indisponible. La génération de réponse n’a pas été atteinte.",
              "La verificación de la cuenta de Firebase no está disponible temporalmente. La solicitud no llegó a generar una respuesta."),
          'upstream_timeout' =>
            _localizedMessage(language,
              'انتهت مهلة استجابة Gemini. تحقق من إعدادات الخدمة ثم أعد المحاولة.',
              "Gemini timed out. Check the service configuration and retry.",
              "Gemini a dépassé le délai imparti. Vérifiez la configuration du service puis réessayez.",
              "Gemini agotó el tiempo de espera. Comprueba la configuración del servicio e inténtalo de nuevo."),
          'upstream_unavailable' =>
            _localizedMessage(language,
              'وصل الطلب إلى Gemini لكن مزود الذكاء الاصطناعي رفضه أو تعذر الوصول إليه.',
              "The request reached Gemini, but the AI provider rejected it or could not be reached.",
              "La requête a atteint Gemini, mais le fournisseur IA l’a refusée ou est inaccessible.",
              "La solicitud llegó a Gemini, pero el proveedor de IA la rechazó o no está disponible."),
          'upstream_invalid_response' =>
            _localizedMessage(language,
              'وصل رد غير صالح من Gemini.',
              "Gemini returned an invalid response.",
              "Gemini a renvoyé une réponse invalide.",
              "Gemini devolvió una respuesta no válida."),
          'unauthorized' =>
            _localizedMessage(language,
              'رفض الخادم رمز دخول Firebase. سجّل الخروج ثم ادخل مجدداً.',
              "The server rejected the Firebase sign-in token. Sign out and sign in again.",
              "Le serveur a refusé le jeton Firebase. Déconnectez-vous puis reconnectez-vous.",
              "El servidor rechazó el token de Firebase. Cierra sesión y vuelve a iniciarla."),
          'rate_limited' =>
            _localizedMessage(language, 'تم تجاوز حد الطلبات مؤقتاً. حاول بعد قليل.', "The request limit was temporarily reached. Try again shortly.", "La limite temporaire de requêtes a été atteinte. Réessayez bientôt.", "Se alcanzó temporalmente el límite de solicitudes. Inténtalo más tarde."),
          _ => switch (response.statusCode) {
            401 || 403 => _localizedMessage(language, 'انتهت صلاحية الدخول أو لا تملك إذناً لاستخدام الخدمة. سجل الدخول مجدداً.', "Your session expired or you are not authorised to use this service. Sign in again.", "Votre session a expiré ou vous n’êtes pas autorisé à utiliser ce service. Reconnectez-vous.", "Tu sesión ha caducado o no tienes permiso para usar este servicio. Vuelve a iniciar sesión."),
            429 => _localizedMessage(language, 'الخدمة مشغولة حالياً. حاول بعد قليل.', "The service is busy. Try again shortly.", "Le service est actuellement occupé. Réessayez dans un instant.", "El servicio está ocupado. Inténtalo de nuevo dentro de un momento."),
            _ => _localizedMessage(language, 'تعذر الحصول على إجابة من المرشد الذكي حالياً.', "The AI guide could not provide an answer right now.", "Le guide IA ne peut pas fournir de réponse pour le moment.", "La guía de IA no puede ofrecer una respuesta en este momento."),
          },
        };
        // Surface only a validated correlation ID; never expose auth or provider data.
        final requestId = response.headers['x-sirsir-request-id'];
        final safeRequestId = requestId != null &&
                RegExp(r'^[a-fA-F0-9-]{16,64}

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw AiTripPlannerException(_localizedMessage(language, 'استجابة الخادم غير صالحة.', "The server returned an invalid response.", "La réponse du serveur est invalide.", "La respuesta del servidor no es válida."));
      }

      final reply = decoded['reply'];
      if (reply is! String || reply.trim().isEmpty) {
        throw AiTripPlannerException(_localizedMessage(language, 'لم تصل إجابة صالحة من المرشد الذكي.', "The AI guide did not return a valid answer.", "Le guide IA n’a pas renvoyé de réponse valide.", "La guía de IA no devolvió una respuesta válida."));
      }
      return reply.trim();
    } on TimeoutException {
      throw AiTripPlannerException(
        _localizedMessage(language, 'انتهت مهلة الاتصال. تحقق من الإنترنت ثم حاول مجدداً.', "The connection timed out. Check your internet connection and retry.", "Le délai de connexion a expiré. Vérifiez votre connexion Internet puis réessayez.", "Se agotó el tiempo de conexión. Comprueba Internet e inténtalo de nuevo."),
      );
    } on AiTripPlannerException {
      rethrow;
    } on FormatException {
      throw AiTripPlannerException(_localizedMessage(language, 'تعذر قراءة استجابة الخادم.', "Could not read the server response.", "Impossible de lire la réponse du serveur.", "No se pudo leer la respuesta del servidor."));
    } catch (_) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'تعذر الاتصال بالمرشد الذكي. تحقق من الإنترنت وحاول مجدداً.', "Could not connect to the AI guide. Check your connection and retry.", "Impossible de joindre le guide IA. Vérifiez votre connexion et réessayez.", "No se pudo conectar con la guía de IA. Comprueba la conexión e inténtalo de nuevo."),
      );
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class AiTripPlannerException implements Exception {
  const AiTripPlannerException(this.message);

  final String message;

  @override
  String toString() => message;
}
).hasMatch(requestId)
            ? requestId
            : null;
        final trackingLabel = _localizedMessage(
          language, 'رمز التتبع', 'Tracking ID', 'Référence', 'Código de seguimiento');
        throw AiTripPlannerException(safeRequestId == null
            ? message
            : '$message\n$trackingLabel: $safeRequestId');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw AiTripPlannerException(_localizedMessage(language, 'استجابة الخادم غير صالحة.', "The server returned an invalid response.", "La réponse du serveur est invalide.", "La respuesta del servidor no es válida."));
      }

      final reply = decoded['reply'];
      if (reply is! String || reply.trim().isEmpty) {
        throw AiTripPlannerException(_localizedMessage(language, 'لم تصل إجابة صالحة من المرشد الذكي.', "The AI guide did not return a valid answer.", "Le guide IA n’a pas renvoyé de réponse valide.", "La guía de IA no devolvió una respuesta válida."));
      }
      return reply.trim();
    } on TimeoutException {
      throw AiTripPlannerException(
        _localizedMessage(language, 'انتهت مهلة الاتصال. تحقق من الإنترنت ثم حاول مجدداً.', "The connection timed out. Check your internet connection and retry.", "Le délai de connexion a expiré. Vérifiez votre connexion Internet puis réessayez.", "Se agotó el tiempo de conexión. Comprueba Internet e inténtalo de nuevo."),
      );
    } on AiTripPlannerException {
      rethrow;
    } on FormatException {
      throw AiTripPlannerException(_localizedMessage(language, 'تعذر قراءة استجابة الخادم.', "Could not read the server response.", "Impossible de lire la réponse du serveur.", "No se pudo leer la respuesta del servidor."));
    } catch (_) {
      throw AiTripPlannerException(
        _localizedMessage(language, 'تعذر الاتصال بالمرشد الذكي. تحقق من الإنترنت وحاول مجدداً.', "Could not connect to the AI guide. Check your connection and retry.", "Impossible de joindre le guide IA. Vérifiez votre connexion et réessayez.", "No se pudo conectar con la guía de IA. Comprueba la conexión e inténtalo de nuevo."),
      );
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class AiTripPlannerException implements Exception {
  const AiTripPlannerException(this.message);

  final String message;

  @override
  String toString() => message;
}
