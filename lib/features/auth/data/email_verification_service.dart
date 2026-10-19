// lib/features/auth/data/email_verification_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

import '../../../core/config/smtp_config.dart';
import '../../../core/errors/auth_exception.dart';

class EmailVerificationService {
  final FirebaseFirestore _firestore;

  EmailVerificationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const int codeLength = 6;
  static const int maxAttempts = 5;
  static const Duration codeValidity = Duration(minutes: 10);

  /// Последний сгенерированный код верификации (для отладки)
  static String? lastDebugCode;

  /// Последняя ошибка отправки письма
  static String? lastSendError;

  /// Получает последний сохранённый код из Firestore для email (для отладки в kDebugMode)
  static Future<String?> getLatestCodeForEmail(String email) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final doc = await FirebaseFirestore.instance
          .collection('email_verifications')
          .doc(cleanEmail)
          .get();
      if (!doc.exists) return null;
      return doc.data()?['code'] as String?;
    } catch (e) {
      debugPrint('Error reading verification code from Firestore: $e');
      return null;
    }
  }

  /// Генерирует 6-значный код, сохраняет в Firestore и отправляет письмо.
  Future<String> sendVerificationCode({required String email}) async {
    final cleanEmail = email.trim().toLowerCase();
    final random = Random.secure();
    final code = (100000 + random.nextInt(900000)).toString();
    lastDebugCode = code;

    final now = DateTime.now();
    final expiresAt = now.add(codeValidity);

    try {
      // 1. Сохраняем код в Firestore для валидации
      await _firestore.collection('email_verifications').doc(cleanEmail).set({
        'email': cleanEmail,
        'code': code,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'attempts': 0,
      });

      debugPrint('📧 [EmailVerification] Code generated and saved for $cleanEmail: $code');

      // 2. Отправляем письмо (в фоне, не блокируя UI)
      unawaited(_dispatchEmail(email: cleanEmail, code: code));

      return code;
    } catch (e) {
      debugPrint('Error storing verification code in Firestore: $e');
      throw const AuthException(
        AuthErrorCode.networkError,
        'Failed to send verification code. Please try again.',
      );
    }
  }

  /// Маршрутизатор отправки писем: Brevo REST API -> Resend -> Google SMTP
  Future<void> _dispatchEmail({
    required String email,
    required String code,
  }) async {
    // 1. Пробуем Brevo REST API (HTTPS порт 443 — 100% надежно, без блокировок портов)
    if (SmtpConfig.brevoApiKey.isNotEmpty) {
      final ok = await _sendViaBrevoApi(email: email, code: code);
      if (ok) return;
    }

    // 2. Пробуем Resend REST API (HTTPS порт 443)
    if (SmtpConfig.resendApiKey.isNotEmpty) {
      final ok = await _sendViaResendApi(email: email, code: code);
      if (ok) return;
    }

    // 3. Пробуем прямой Google SMTP
    await _sendEmailViaGoogleSmtp(email: email, code: code);
  }

  /// Отправка через Brevo REST API (HTTPS / порт 443)
  Future<bool> _sendViaBrevoApi({
    required String email,
    required String code,
  }) async {
    try {
      debugPrint('📤 [Brevo API] Sending email to $email via HTTPS...');
      final sender = SmtpConfig.senderEmail.isNotEmpty
          ? SmtpConfig.senderEmail
          : 'auth@familyplanner.app';

      final response = await http.post(
        Uri.parse('https://api.brevo.com/v3/smtp/email'),
        headers: {
          'accept': 'application/json',
          'api-key': SmtpConfig.brevoApiKey.trim(),
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'sender': {
            'name': SmtpConfig.senderName,
            'email': sender,
          },
          'to': [
            {'email': email}
          ],
          'subject': 'Код подтверждения: $code — ${SmtpConfig.senderName}',
          'htmlContent': _buildHtmlEmail(code),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('✅ [Brevo API] Email successfully delivered to $email!');
        return true;
      } else {
        lastSendError = 'Brevo: ${response.statusCode} ${response.body}';
        debugPrint('❌ [Brevo API] Error ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      lastSendError = 'Brevo request error: $e';
      debugPrint('❌ [Brevo API] Request error: $e');
      return false;
    }
  }

  /// Отправка через Resend REST API (HTTPS / порт 443)
  Future<bool> _sendViaResendApi({
    required String email,
    required String code,
  }) async {
    try {
      debugPrint('📤 [Resend API] Sending email to $email via HTTPS...');
      final response = await http.post(
        Uri.parse('https://api.resend.com/emails'),
        headers: {
          'Authorization': 'Bearer ${SmtpConfig.resendApiKey.trim()}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'from': '${SmtpConfig.senderName} <onboarding@resend.dev>',
          'to': [email],
          'subject': 'Код подтверждения: $code — ${SmtpConfig.senderName}',
          'html': _buildHtmlEmail(code),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('✅ [Resend API] Email successfully delivered to $email!');
        return true;
      } else {
        lastSendError = 'Resend: ${response.statusCode} ${response.body}';
        debugPrint('❌ [Resend API] Error ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      lastSendError = 'Resend request error: $e';
      debugPrint('❌ [Resend API] Request error: $e');
      return false;
    }
  }

  /// Отправка письма через Google SMTP
  Future<void> _sendEmailViaGoogleSmtp({
    required String email,
    required String code,
  }) async {
    if (SmtpConfig.senderEmail.isEmpty || SmtpConfig.appPassword.isEmpty) {
      debugPrint('ℹ️ [Google SMTP] Credentials not set.');
      return;
    }

    final username = SmtpConfig.senderEmail.trim();
    final password = SmtpConfig.appPassword.trim().replaceAll(' ', '');

    debugPrint('📤 [Google SMTP] Attempting to send email to $email from $username...');

    final message = Message()
      ..from = Address(username, SmtpConfig.senderName)
      ..recipients.add(email)
      ..subject = 'Код подтверждения: $code — ${SmtpConfig.senderName}'
      ..text = 'Ваш код подтверждения для регистрации в Family Grocery Planner: $code. Код действителен 10 минут.'
      ..html = _buildHtmlEmail(code);

    // 1. Порт 587 STARTTLS
    try {
      final smtpServer587 = gmail(username, password);
      final sendReport = await send(message, smtpServer587).timeout(
        const Duration(seconds: 10),
      );
      debugPrint('✅ [Google SMTP :587] Email sent successfully to $email: $sendReport');
      return;
    } catch (e) {
      debugPrint('⚠️ [Google SMTP :587] Connection failed (likely port blocked by ISP): $e');
    }

    // 2. Порт 465 SSL
    try {
      debugPrint('🔄 [Google SMTP] Trying port 465 (SSL)...');
      final smtpServer465 = SmtpServer(
        'smtp.gmail.com',
        port: 465,
        ssl: true,
        username: username,
        password: password,
      );
      final sendReport = await send(message, smtpServer465).timeout(
        const Duration(seconds: 10),
      );
      debugPrint('✅ [Google SMTP :465] Email sent successfully to $email: $sendReport');
    } catch (e) {
      debugPrint('❌ [Google SMTP :465] Connection failed (likely port blocked by ISP): $e');
    }
  }

  /// Адаптивный HTML-шаблон для письма
  String _buildHtmlEmail(String code) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Код подтверждения</title>
</head>
<body style="margin: 0; padding: 0; background-color: #F6F7F9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;">
  <table width="100%" border="0" cellspacing="0" cellpadding="0" style="background-color: #F6F7F9; padding: 40px 15px;">
    <tr>
      <td align="center">
        <table width="100%" max-width="480" border="0" cellspacing="0" cellpadding="0" style="max-width: 480px; background-color: #FFFFFF; border-radius: 16px; border: 1px solid #E5E7EB; padding: 36px 24px; text-align: center; box-shadow: 0 4px 12px rgba(0,0,0,0.03);">
          <tr>
            <td align="center" style="padding-bottom: 12px;">
              <h1 style="margin: 0; color: #439F01; font-size: 24px; font-weight: 700; letter-spacing: -0.5px;">Family Grocery Planner</h1>
            </td>
          </tr>
          <tr>
            <td align="center" style="padding-bottom: 24px;">
              <p style="margin: 0; color: #4B5563; font-size: 15px; line-height: 1.5;">Используйте этот 6-значный код для подтверждения регистрации аккаунта:</p>
            </td>
          </tr>
          <tr>
            <td align="center" style="padding-bottom: 24px;">
              <div style="display: inline-block; background-color: #F3F4F6; border: 2px dashed #439F01; border-radius: 12px; padding: 14px 28px; font-size: 32px; font-weight: 800; letter-spacing: 8px; color: #1A1A1A;">
                $code
              </div>
            </td>
          </tr>
          <tr>
            <td align="center" style="padding-bottom: 8px;">
              <p style="margin: 0; color: #6B7280; font-size: 13px;">Код действителен в течение <strong>10 минут</strong>.</p>
            </td>
          </tr>
          <tr>
            <td align="center">
              <p style="margin: 0; color: #9CA3AF; font-size: 12px;">Если вы не запрашивали регистрацию, просто проигнорируйте это письмо.</p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
''';
  }

  /// Проверяет введенный пользователем 6-значный код.
  Future<bool> verifyCode({
    required String email,
    required String inputCode,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanInput = inputCode.trim();

    try {
      final docRef = _firestore.collection('email_verifications').doc(cleanEmail);
      final snapshot = await docRef.get();

      if (!snapshot.exists || snapshot.data() == null) {
        throw const AuthException(
          AuthErrorCode.invalidVerificationCode,
          'No verification code found. Please request a new one.',
        );
      }

      final data = snapshot.data()!;
      final storedCode = data['code'] as String? ?? '';
      final attempts = (data['attempts'] as num?)?.toInt() ?? 0;
      final expiresTimestamp = data['expiresAt'] as Timestamp?;
      final expiresAt = expiresTimestamp?.toDate();

      if (attempts >= maxAttempts) {
        throw const AuthException(
          AuthErrorCode.tooManyAttempts,
          'Too many failed attempts. Please request a new code.',
        );
      }

      if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
        throw const AuthException(
          AuthErrorCode.expiredVerificationCode,
          'Code has expired. Please request a new one.',
        );
      }

      if (cleanInput != storedCode) {
        await docRef.update({
          'attempts': attempts + 1,
        });
        throw const AuthException(
          AuthErrorCode.invalidVerificationCode,
          'Invalid verification code. Please check and try again.',
        );
      }

      // Код верный — удаляем запись верификации
      await docRef.delete();
      return true;
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('Error verifying code: $e');
      throw const AuthException(
        AuthErrorCode.unknown,
        'Verification failed. Please try again.',
      );
    }
  }
}
