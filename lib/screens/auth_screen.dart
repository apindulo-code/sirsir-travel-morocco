import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'legal_document_screen.dart';

/// Sign-in screen. Email/password and SMS are available when their providers
/// are enabled in the linked Firebase project.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.language = 'ar',
    this.authService,
    this.firestoreService,
  });

  final String language;
  final AuthService? authService;
  final FirestoreService? firestoreService;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  AuthService get _authService => widget.authService ?? AuthService();
  FirestoreService get _firestoreService =>
      widget.firestoreService ?? FirestoreService();

  String _tr(String arabic) {
    const translations = <String, List<String>>{
      "صيغة البريد الإلكتروني غير صحيحة.": ["Invalid email address format.", "Format d’adresse e-mail invalide.", "El formato del correo electrónico no es válido."],
      "بيانات الدخول غير صحيحة.": ["The sign-in details are incorrect.", "Les identifiants sont incorrects.", "Los datos de acceso no son correctos."],
      "كلمة المرور غير صحيحة.": ["Incorrect password.", "Mot de passe incorrect.", "La contraseña es incorrecta."],
      "هذا البريد مسجل مسبقاً.": ["This email is already registered.", "Cette adresse e-mail est déjà enregistrée.", "Este correo ya está registrado."],
      "اختر كلمة مرور من 6 أحرف على الأقل.": ["Choose a password with at least 6 characters.", "Choisissez un mot de passe d’au moins 6 caractères.", "Elige una contraseña de al menos 6 caracteres."],
      "محاولات كثيرة. حاول لاحقاً.": ["Too many attempts. Try again later.", "Trop de tentatives. Réessayez plus tard.", "Demasiados intentos. Inténtalo más tarde."],
      "طريقة التسجيل غير مفعلة في إعدادات Firebase.": ["This sign-in method is not enabled in Firebase settings.", "Cette méthode de connexion n’est pas activée dans les paramètres Firebase.", "Este método de acceso no está habilitado en la configuración de Firebase."],
      "رقم الهاتف غير صحيح. استخدم مفتاح الدولة مثل +212.": ["Invalid phone number. Include the country code, such as +212.", "Numéro invalide. Indiquez l’indicatif du pays, par exemple +212.", "Número no válido. Incluye el prefijo del país, por ejemplo +212."],
      "تم بلوغ حد رسائل التحقق. حاول لاحقاً.": ["The verification message limit has been reached. Try again later.", "La limite de messages de vérification est atteinte. Réessayez plus tard.", "Se alcanzó el límite de mensajes de verificación. Inténtalo más tarde."],
      "تعذر إتمام العملية. تحقق من الإعدادات والإنترنت.": ["Could not complete the operation. Check your settings and connection.", "Impossible de terminer l’opération. Vérifiez les paramètres et la connexion.", "No se pudo completar la operación. Comprueba la configuración y la conexión."],
      "تم إنشاء الحساب، لكن تعذر حفظ ملفك الشخصي. أعد تسجيل الدخول لاحقاً أو تواصل مع الدعم.": ["Your account was created, but your profile could not be saved. Sign in again later or contact support.", "Votre compte a été créé, mais votre profil n’a pas pu être enregistré. Reconnectez-vous plus tard ou contactez l’assistance.", "Se creó tu cuenta, pero no se pudo guardar el perfil. Vuelve a iniciar sesión más tarde o contacta con soporte."],
      "تم إنشاء الحساب. تحقق من بريدك الإلكتروني لتأكيده.": ["Your account has been created. Check your email to verify it.", "Votre compte a été créé. Consultez votre e-mail pour le vérifier.", "Tu cuenta se ha creado. Revisa tu correo para verificarla."],
      "تم تسجيل الدخول، لكن تعذر تحديث ملفك الشخصي. يمكنك متابعة الاستخدام والمحاولة لاحقاً.": ["You are signed in, but your profile could not be updated. You can continue and try again later.", "Vous êtes connecté, mais votre profil n’a pas pu être mis à jour. Vous pouvez continuer et réessayer plus tard.", "Has iniciado sesión, pero no se pudo actualizar tu perfil. Puedes continuar e intentarlo más tarde."],
      "مرحباً بعودتك.": ["Welcome back.", "Heureux de vous revoir.", "Te damos la bienvenida de nuevo."],
      "حدث خطأ غير متوقع. حاول مرة أخرى.": ["An unexpected error occurred. Please try again.", "Une erreur inattendue s’est produite. Réessayez.", "Se produjo un error inesperado. Inténtalo de nuevo."],
      "أدخل رقم الهاتف مع مفتاح الدولة، مثال: +212600000000": ["Enter your phone number with the country code, for example +212600000000.", "Saisissez votre numéro avec l’indicatif du pays, par exemple +212600000000.", "Introduce tu número con el prefijo del país, por ejemplo +212600000000."],
      "تم التحقق من رقم الهاتف وتسجيل الدخول.": ["Your phone number was verified and you are signed in.", "Votre numéro a été vérifié et vous êtes connecté.", "Tu número se verificó y has iniciado sesión."],
      "تعذر إكمال تسجيل الدخول بهذا الرقم.": ["Could not complete sign-in with this number.", "Impossible de terminer la connexion avec ce numéro.", "No se pudo completar el acceso con este número."],
      "تم إرسال رمز التحقق عبر SMS.": ["A verification code was sent by SMS.", "Un code de vérification a été envoyé par SMS.", "Se envió un código de verificación por SMS."],
      "تعذر إرسال الرمز. تحقق من رقم الهاتف وإعدادات Firebase.": ["Could not send the code. Check the phone number and Firebase settings.", "Impossible d’envoyer le code. Vérifiez le numéro et les paramètres Firebase.", "No se pudo enviar el código. Comprueba el número y la configuración de Firebase."],
      "أدخل رمز التحقق المكوّن من 6 أرقام.": ["Enter the 6-digit verification code.", "Saisissez le code de vérification à 6 chiffres.", "Introduce el código de verificación de 6 dígitos."],
      "تم تسجيل الدخول بنجاح.": ["You have signed in successfully.", "Connexion réussie.", "Has iniciado sesión correctamente."],
      "رمز التحقق غير صحيح أو انتهت صلاحيته.": ["The verification code is incorrect or has expired.", "Le code de vérification est incorrect ou a expiré.", "El código de verificación no es válido o ha caducado."],
      "أدخل بريدك الإلكتروني أولاً.": ["Enter your email address first.", "Saisissez d’abord votre adresse e-mail.", "Introduce primero tu correo electrónico."],
      "أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك.": ["A password-reset link has been sent to your email.", "Un lien de réinitialisation du mot de passe a été envoyé à votre adresse e-mail.", "Hemos enviado un enlace para restablecer la contraseña a tu correo."],
      "تعذر إرسال رابط إعادة تعيين كلمة المرور. حاول مرة أخرى.": ["Could not send the password-reset link. Please try again.", "Impossible d’envoyer le lien de réinitialisation du mot de passe. Réessayez.", "No se pudo enviar el enlace para restablecer la contraseña. Inténtalo de nuevo."],
      "حسابي": ["My account", "Mon compte", "Mi cuenta"],
      "مستخدم SirSir": ["SirSir user", "Utilisateur SirSir", "Usuario de SirSir"],
      "معلومات التطبيق": ["App information", "Informations sur l’application", "Información de la aplicación"],
      "الخصوصية وشروط الاستخدام": ["Privacy and terms of use", "Confidentialité et conditions d’utilisation", "Privacidad y condiciones de uso"],
      "سياسة الخصوصية": ["Privacy policy", "Politique de confidentialité", "Política de privacidad"],
      "شروط الاستخدام": ["Terms of use", "Conditions d’utilisation", "Condiciones de uso"],
      "تم إرسال رسالة التحقق.": ["Verification email sent.", "E-mail de vérification envoyé.", "Correo de verificación enviado."],
      "تعذر إرسال رسالة التحقق.": ["Could not send the verification email.", "Impossible d’envoyer l’e-mail de vérification.", "No se pudo enviar el correo de verificación."],
      "إعادة إرسال تأكيد البريد": ["Resend verification email", "Renvoyer l’e-mail de vérification", "Reenviar correo de verificación"],
      "تسجيل الخروج": ["Sign out", "Se déconnecter", "Cerrar sesión"],
      "حذف الحساب نهائياً؟": ["Permanently delete your account?", "Supprimer définitivement votre compte ?", "¿Eliminar la cuenta permanentemente?"],
      "سيتم حذف ملفك الشخصي وطلبات السفر والتقييمات المرتبطة بحسابك. لا يمكن التراجع عن هذه العملية.": ["Your profile, travel requests and account-linked reviews will be deleted. This action cannot be undone.", "Votre profil, vos demandes de voyage et les avis associés à votre compte seront supprimés. Cette action est irréversible.", "Se eliminarán tu perfil, solicitudes de viaje y valoraciones vinculadas a tu cuenta. Esta acción no se puede deshacer."],
      "إلغاء": ["Cancel", "Annuler", "Cancelar"],
      "حذف الحساب": ["Delete account", "Supprimer le compte", "Eliminar cuenta"],
      "تم حذف الحساب والملف الشخصي وطلبات السفر والتقييمات المرتبطة به.": ["Your account, profile, travel requests and linked reviews have been deleted.", "Votre compte, votre profil, vos demandes de voyage et les avis associés ont été supprimés.", "Se eliminaron tu cuenta, perfil, solicitudes de viaje y valoraciones vinculadas."],
      "لأمانك، سجّل الخروج ثم ادخل مجدداً قبل حذف الحساب.": ["For your security, sign out and sign in again before deleting your account.", "Pour votre sécurité, déconnectez-vous puis reconnectez-vous avant de supprimer votre compte.", "Por seguridad, cierra sesión y vuelve a iniciarla antes de eliminar la cuenta."],
      "تعذر حذف الحساب. تحقق من قواعد Firestore ثم حاول مجدداً.": ["Could not delete the account. Check Firestore rules and try again.", "Impossible de supprimer le compte. Vérifiez les règles Firestore puis réessayez.", "No se pudo eliminar la cuenta. Comprueba las reglas de Firestore e inténtalo de nuevo."],
      "حذف الحساب وبياناتي": ["Delete my account and data", "Supprimer mon compte et mes données", "Eliminar mi cuenta y mis datos"],
      "حذف الحساب يزيل ملف المستخدم وطلبات السفر والتقييمات المحفوظة في SirSir. قد يتطلب Firebase تسجيل الدخول مجدداً للتحقق من الهوية.": ["Deleting your account removes your SirSir profile, travel requests and saved reviews. Firebase may require you to sign in again to verify your identity.", "La suppression du compte efface votre profil SirSir, vos demandes de voyage et vos avis enregistrés. Firebase peut exiger une nouvelle connexion pour vérifier votre identité.", "Al eliminar la cuenta se borran tu perfil de SirSir, solicitudes de viaje y valoraciones guardadas. Firebase puede pedirte que vuelvas a iniciar sesión para verificar tu identidad."],
      "حساب SirSir": ["SirSir account", "Compte SirSir", "Cuenta de SirSir"],
      "أنشئ حسابك واحتفظ برحلاتك": ["Create an account and keep your trips together", "Créez un compte et retrouvez vos voyages", "Crea una cuenta y conserva tus viajes"],
      "تسجيل الدخول": ["Sign in", "Se connecter", "Iniciar sesión"],
      "حساب جديد": ["Create account", "Créer un compte", "Crear cuenta"],
      "البريد الإلكتروني": ["Email", "E-mail", "Correo electrónico"],
      "رقم الهاتف": ["Phone number", "Numéro de téléphone", "Número de teléfono"],
      "رقم الهاتف مع مفتاح الدولة": ["Phone number with country code", "Numéro avec indicatif du pays", "Número con prefijo del país"],
      "رمز SMS": ["SMS code", "Code SMS", "Código SMS"],
      "يرجى الانتظار…": ["Please wait…", "Veuillez patienter…", "Espera…"],
      "تأكيد الرمز": ["Verify code", "Vérifier le code", "Verificar código"],
      "إرسال رمز التحقق": ["Send verification code", "Envoyer le code de vérification", "Enviar código de verificación"],
      "إعادة إرسال الرمز": ["Resend code", "Renvoyer le code", "Reenviar código"],
      "الاسم الكامل": ["Full name", "Nom complet", "Nombre completo"],
      "أدخل اسمك.": ["Enter your name.", "Saisissez votre nom.", "Introduce tu nombre."],
      "أدخل بريداً إلكترونياً صحيحاً.": ["Enter a valid email address.", "Saisissez une adresse e-mail valide.", "Introduce un correo electrónico válido."],
      "كلمة المرور": ["Password", "Mot de passe", "Contraseña"],
      "كلمة المرور 6 أحرف على الأقل.": ["Password must be at least 6 characters.", "Le mot de passe doit contenir au moins 6 caractères.", "La contraseña debe tener al menos 6 caracteres."],
      "إنشاء الحساب": ["Create account", "Créer un compte", "Crear cuenta"],
      "دخول": ["Sign in", "Connexion", "Entrar"],
      "نسيت كلمة المرور؟": ["Forgot password?", "Mot de passe oublié ?", "¿Olvidaste tu contraseña?"],
      "لن يتم إنشاء حجز نقل مؤكد إلا عبر منصة الناقل الرسمية. حساب SirSir مخصص لخدمات التطبيق وحفظ بياناتك.": ["Confirmed transport bookings are made only through the official operator platform. Your SirSir account is for app services and saving your information.", "Les réservations de transport confirmées s’effectuent uniquement sur la plateforme officielle du transporteur. Votre compte SirSir sert aux services de l’application et à la conservation de vos données.", "Las reservas de transporte confirmadas solo se realizan en la plataforma oficial del operador. Tu cuenta SirSir sirve para las funciones de la aplicación y guardar tus datos."],
      "الخصوصية والشروط": ["Privacy and terms", "Confidentialité et conditions", "Privacidad y condiciones"],
      "يجب تسجيل الدخول أولاً.": ["Please sign in first.", "Veuillez d’abord vous connecter.", "Inicia sesión primero."],
    };
    final values = translations[arabic];
    if (values == null) return arabic;
    final index = const {'en': 0, 'fr': 1, 'es': 2}[widget.language] ?? -1;
    return index < 0 ? arabic : values[index];
  }

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _smsCode = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _phoneMode = false;
  bool _codeSent = false;
  String? _verificationId;
  int? _resendToken;

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  String _friendlyError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email': return _tr('صيغة البريد الإلكتروني غير صحيحة.');
      case 'user-not-found':
      case 'invalid-credential': return _tr('بيانات الدخول غير صحيحة.');
      case 'wrong-password': return _tr('كلمة المرور غير صحيحة.');
      case 'email-already-in-use': return _tr('هذا البريد مسجل مسبقاً.');
      case 'weak-password': return _tr('اختر كلمة مرور من 6 أحرف على الأقل.');
      case 'too-many-requests': return _tr('محاولات كثيرة. حاول لاحقاً.');
      case 'operation-not-allowed': return _tr('طريقة التسجيل غير مفعلة في إعدادات Firebase.');
      case 'invalid-phone-number': return _tr('رقم الهاتف غير صحيح. استخدم مفتاح الدولة مثل +212.');
      case 'quota-exceeded': return _tr('تم بلوغ حد رسائل التحقق. حاول لاحقاً.');
      default: return _tr('تعذر إتمام العملية. تحقق من الإعدادات والإنترنت.');
    }
  }

  Future<void> _emailSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final auth = _authService;
      if (_register) {
        final result = await auth.registerWithEmail(
          email: _email.text,
          password: _password.text,
        );
        if (result.user != null) {
          try {
            await _firestoreService.saveCurrentUserProfile(
              displayName: _name.text.trim(),
              preferredLanguage: widget.language,
            );
          } catch (_) {
            _message(_tr('تم إنشاء الحساب، لكن تعذر حفظ ملفك الشخصي. أعد تسجيل الدخول لاحقاً أو تواصل مع الدعم.'));
            return;
          }
        }
        _message(_tr('تم إنشاء الحساب. تحقق من بريدك الإلكتروني لتأكيده.'));
      } else {
        await auth.signInWithEmail(email: _email.text, password: _password.text);
        try {
          await _firestoreService.saveCurrentUserProfile(
            preferredLanguage: widget.language,
          );
        } catch (_) {
          _message(_tr('تم تسجيل الدخول، لكن تعذر تحديث ملفك الشخصي. يمكنك متابعة الاستخدام والمحاولة لاحقاً.'));
          return;
        }
        _message(_tr('مرحباً بعودتك.'));
      }
    } on FirebaseAuthException catch (e) {
      _message(_friendlyError(e));
    } catch (_) {
      _message(_tr('حدث خطأ غير متوقع. حاول مرة أخرى.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (_phone.text.trim().isEmpty) {
      _message(_tr('أدخل رقم الهاتف مع مفتاح الدولة، مثال: +212600000000'));
      return;
    }
    setState(() => _busy = true);
    try {
      await _authService.verifyPhoneNumber(
        phoneNumber: _phone.text,
        forceResendingToken: _resendToken,
        onVerificationCompleted: (credential) async {
          try {
            await _authService.signInWithPhoneCredential(credential);
            await _firestoreService.saveCurrentUserProfile();
            if (mounted) _message(_tr('تم التحقق من رقم الهاتف وتسجيل الدخول.'));
          } catch (_) {
            if (mounted) _message(_tr('تعذر إكمال تسجيل الدخول بهذا الرقم.'));
          }
        },
        onVerificationFailed: (error) {
          if (mounted) _message(_friendlyError(error));
        },
        onCodeSent: (id, token) {
          if (!mounted) return;
          setState(() {
            _verificationId = id;
            _resendToken = token;
            _codeSent = true;
          });
          _message(_tr('تم إرسال رمز التحقق عبر SMS.'));
        },
        onCodeAutoRetrievalTimeout: (id) {
          _verificationId = id;
        },
      );
    } on FirebaseAuthException catch (e) {
      _message(_friendlyError(e));
    } catch (_) {
      _message(_tr('تعذر إرسال الرمز. تحقق من رقم الهاتف وإعدادات Firebase.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    if (_verificationId == null || _smsCode.text.trim().length < 6) {
      _message(_tr('أدخل رمز التحقق المكوّن من 6 أرقام.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await _authService.signInWithSmsCode(
        verificationId: _verificationId!,
        smsCode: _smsCode.text,
      );
      try {
        await _firestoreService.saveCurrentUserProfile();
      } catch (_) {
        _message(_tr('تم تسجيل الدخول، لكن تعذر تحديث ملفك الشخصي. يمكنك متابعة الاستخدام والمحاولة لاحقاً.'));
        return;
      }
      _message(_tr('تم تسجيل الدخول بنجاح.'));
    } on FirebaseAuthException catch (e) {
      _message(_friendlyError(e));
    } catch (_) {
      _message(_tr('رمز التحقق غير صحيح أو انتهت صلاحيته.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      _message(_tr('أدخل بريدك الإلكتروني أولاً.'));
      return;
    }
    try {
      await _authService.sendPasswordReset(_email.text);
      _message(_tr('أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك.'));
    } on FirebaseAuthException catch (e) {
      _message(_friendlyError(e));
    } catch (_) {
      _message(_tr('تعذر إرسال رابط إعادة تعيين كلمة المرور. حاول مرة أخرى.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      initialData: _authService.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user != null) {
          return Scaffold(
            appBar: AppBar(title: Text(_tr('حسابي'))),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 38)),
                const SizedBox(height: 14),
                Text(user.displayName ?? user.email ?? user.phoneNumber ?? _tr('مستخدم SirSir'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                if (user.email != null) Text(user.email!, textAlign: TextAlign.center),
                if (user.phoneNumber != null) Text(user.phoneNumber!, textAlign: TextAlign.center),
                const SizedBox(height: 22),
                ExpansionTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(_tr('معلومات التطبيق')),
                  subtitle: Text(_tr('الخصوصية وشروط الاستخدام')),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(_tr('سياسة الخصوصية')),
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => LegalDocumentScreen(
                          title: _tr('سياسة الخصوصية'),
                          assetPath: 'docs/PRIVACY_POLICY_AR.md',
                        ),
                      )),
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(_tr('شروط الاستخدام')),
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => LegalDocumentScreen(
                          title: _tr('شروط الاستخدام'),
                          assetPath: 'docs/TERMS_AR.md',
                        ),
                      )),
                    ),
                  ],
                ),
                if (user.email != null && !user.emailVerified)
                  OutlinedButton(
                    onPressed: () async {
                      try { await user.sendEmailVerification(); _message(_tr('تم إرسال رسالة التحقق.')); }
                      catch (_) { _message(_tr('تعذر إرسال رسالة التحقق.')); }
                    },
                    child: Text(_tr('إعادة إرسال تأكيد البريد')),
                  ),
                FilledButton.icon(
                  onPressed: _busy ? null : () async {
                    await _authService.signOut();
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(_tr('تسجيل الخروج')),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: _busy ? null : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(_tr('حذف الحساب نهائياً؟')),
                        content: Text(_tr('سيتم حذف ملفك الشخصي وطلبات السفر والتقييمات المرتبطة بحسابك. لا يمكن التراجع عن هذه العملية.')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: Text(_tr('إلغاء')),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: Text(_tr('حذف الحساب')),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !mounted) return;
                    setState(() => _busy = true);
                    try {
                      await _firestoreService.deleteCurrentUserDataAndAccount();
                      _message(_tr('تم حذف الحساب والملف الشخصي وطلبات السفر والتقييمات المرتبطة به.'));
                    } on FirebaseAuthException catch (e) {
                      if (e.code == 'requires-recent-login') {
                        _message(_tr('لأمانك، سجّل الخروج ثم ادخل مجدداً قبل حذف الحساب.'));
                      } else {
                        _message(_friendlyError(e));
                      }
                    } on StateError catch (e) {
                      _message(e.message == 'يجب تسجيل الدخول أولاً.'
                          ? _tr('يجب تسجيل الدخول أولاً.')
                          : e.message == 'لأمانك، سجّل الخروج ثم ادخل مجدداً قبل حذف الحساب.'
                              ? _tr('لأمانك، سجّل الخروج ثم ادخل مجدداً قبل حذف الحساب.')
                              : e.message);
                    } catch (_) {
                      _message(_tr('تعذر حذف الحساب. تحقق من قواعد Firestore ثم حاول مجدداً.'));
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
                  icon: const Icon(Icons.delete_forever),
                  label: Text(_tr('حذف الحساب وبياناتي')),
                ),
                const SizedBox(height: 8),
                Text(_tr('حذف الحساب يزيل ملف المستخدم وطلبات السفر والتقييمات المحفوظة في SirSir. قد يتطلب Firebase تسجيل الدخول مجدداً للتحقق من الهوية.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(_tr('حساب SirSir'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.travel_explore, size: 58, color: Color(0xFFC62828)),
                const SizedBox(height: 8),
                Text(_tr('أنشئ حسابك واحتفظ برحلاتك'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(_tr('تسجيل الدخول'))),
                    ButtonSegment(value: true, label: Text(_tr('حساب جديد'))),
                  ],
                  selected: {_register},
                  onSelectionChanged: (values) => setState(() => _register = values.first),
                ),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(_tr('البريد الإلكتروني'))),
                    ButtonSegment(value: true, label: Text(_tr('رقم الهاتف'))),
                  ],
                  selected: {_phoneMode},
                  onSelectionChanged: (values) => setState(() {
                    _phoneMode = values.first;
                    _codeSent = false;
                  }),
                ),
                const SizedBox(height: 16),
                if (_phoneMode) ...[
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: _tr('رقم الهاتف مع مفتاح الدولة'),
                      hintText: '+212600000000',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  if (_codeSent) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _smsCode,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: InputDecoration(
                        labelText: _tr('رمز SMS'),
                        prefixIcon: Icon(Icons.sms),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : (_codeSent ? _verifyCode : _sendCode),
                    child: Text(_busy ? _tr('يرجى الانتظار…') : (_codeSent ? _tr('تأكيد الرمز') : _tr('إرسال رمز التحقق'))),
                  ),
                  if (_codeSent)
                    TextButton(onPressed: _busy ? null : _sendCode, child: Text(_tr('إعادة إرسال الرمز'))),
                ] else ...[
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (_register) ...[
                          TextFormField(
                            controller: _name,
                            decoration: InputDecoration(labelText: _tr('الاسم الكامل'), prefixIcon: Icon(Icons.person)),
                            validator: (v) => (v == null || v.trim().isEmpty) ? _tr('أدخل اسمك.') : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(labelText: _tr('البريد الإلكتروني'), prefixIcon: Icon(Icons.email)),
                          validator: (v) => (v == null || !v.contains('@')) ? _tr('أدخل بريداً إلكترونياً صحيحاً.') : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          decoration: InputDecoration(labelText: _tr('كلمة المرور'), prefixIcon: Icon(Icons.lock)),
                          validator: (v) => (v == null || v.length < 6) ? _tr('كلمة المرور 6 أحرف على الأقل.') : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : _emailSubmit,
                    child: Text(_busy ? _tr('يرجى الانتظار…') : (_register ? _tr('إنشاء الحساب') : _tr('دخول'))),
                  ),
                  if (!_register)
                    TextButton(onPressed: _busy ? null : _resetPassword, child: Text(_tr('نسيت كلمة المرور؟'))),
                ],
                const SizedBox(height: 16),
                Text(_tr('لن يتم إنشاء حجز نقل مؤكد إلا عبر منصة الناقل الرسمية. حساب SirSir مخصص لخدمات التطبيق وحفظ بياناتك.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.5)),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey.shade600,
                    textStyle: const TextStyle(fontSize: 11),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: const Size(44, 36),
                  ),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (sheetContext) => SafeArea(
                      child: Wrap(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.privacy_tip_outlined),
                            title: Text(_tr('سياسة الخصوصية')),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => LegalDocumentScreen(
                                  title: _tr('سياسة الخصوصية'),
                                  assetPath: 'docs/PRIVACY_POLICY_AR.md',
                                ),
                              ));
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.description_outlined),
                            title: Text(_tr('شروط الاستخدام')),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => LegalDocumentScreen(
                                  title: _tr('شروط الاستخدام'),
                                  assetPath: 'docs/TERMS_AR.md',
                                ),
                              ));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: Text(_tr('الخصوصية والشروط')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    _smsCode.dispose();
    super.dispose();
  }
}
