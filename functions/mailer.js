'use strict';

/** Тексты письма по локали. Код — только цифры, поэтому HTML-инъекции нет. */
const TEMPLATES = {
  ru: {
    subject: (code, name) => `Код подтверждения: ${code} — ${name}`,
    intro: 'Используйте этот 6-значный код для подтверждения регистрации аккаунта:',
    validity: 'Код действителен в течение <strong>10 минут</strong>.',
    ignore: 'Если вы не запрашивали регистрацию, просто проигнорируйте это письмо.',
    title: 'Код подтверждения',
  },
  en: {
    subject: (code, name) => `Your verification code: ${code} — ${name}`,
    intro: 'Use this 6-digit code to confirm your account registration:',
    validity: 'The code is valid for <strong>10 minutes</strong>.',
    ignore: "If you didn't request this, you can safely ignore this email.",
    title: 'Verification code',
  },
};

function escapeHtml(str) {
  return String(str)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function buildHtml(code, locale, senderName) {
  const t = TEMPLATES[locale] || TEMPLATES.en;
  const safeSenderName = escapeHtml(senderName);
  return `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${t.title}</title>
</head>
<body style="margin:0;padding:0;background-color:#F6F7F9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
  <table width="100%" border="0" cellspacing="0" cellpadding="0" style="background-color:#F6F7F9;padding:40px 15px;">
    <tr><td align="center">
      <table width="100%" border="0" cellspacing="0" cellpadding="0" style="max-width:480px;background-color:#FFFFFF;border-radius:16px;border:1px solid #E5E7EB;padding:36px 24px;text-align:center;">
        <tr><td align="center" style="padding-bottom:12px;">
          <h1 style="margin:0;color:#439F01;font-size:24px;font-weight:700;">${safeSenderName}</h1>
        </td></tr>
        <tr><td align="center" style="padding-bottom:24px;">
          <p style="margin:0;color:#4B5563;font-size:15px;line-height:1.5;">${t.intro}</p>
        </td></tr>
        <tr><td align="center" style="padding-bottom:24px;">
          <div style="display:inline-block;background-color:#F3F4F6;border:2px dashed #439F01;border-radius:12px;padding:14px 28px;font-size:32px;font-weight:800;letter-spacing:8px;color:#1A1A1A;">${code}</div>
        </td></tr>
        <tr><td align="center" style="padding-bottom:8px;">
          <p style="margin:0;color:#6B7280;font-size:13px;">${t.validity}</p>
        </td></tr>
        <tr><td align="center">
          <p style="margin:0;color:#9CA3AF;font-size:12px;">${t.ignore}</p>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>`;
}

/**
 * Отправка письма через Brevo REST API (HTTPS).
 * Возвращает true при успехе. Ключ и код в логи не пишутся.
 */
async function sendCodeEmail({ apiKey, senderEmail, senderName, to, code, locale }) {
  const t = TEMPLATES[locale] || TEMPLATES.en;
  const response = await fetch('https://api.brevo.com/v3/smtp/email', {
    method: 'POST',
    headers: {
      accept: 'application/json',
      'api-key': apiKey.trim(),
      'content-type': 'application/json',
    },
    body: JSON.stringify({
      sender: { name: senderName, email: senderEmail },
      to: [{ email: to }],
      subject: t.subject(code, senderName),
      htmlContent: buildHtml(code, locale, senderName),
    }),
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) {
    // Тело ответа не логируем целиком: достаточно статуса.
    console.error(`Brevo responded with status ${response.status}`);
    return false;
  }
  return true;
}

module.exports = { sendCodeEmail, buildHtml };
