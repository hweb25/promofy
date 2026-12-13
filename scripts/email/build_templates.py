#!/usr/bin/env python3
"""Builds the Promofy account emails that Supabase Auth sends.

    python3 scripts/email/build_templates.py

Writes supabase/templates/<name>.html (one per Supabase email) and
supabase/templates/subjects.json. scripts/email/apply.mjs uploads them to the
project; supabase/config.toml points the local CLI at the same files.

The {{ .Something }} bits are filled in by Supabase when it sends the email.
On purpose the emails never show the name people typed at sign-up: anyone can
sign up with someone else's address, and the name would let them put their own
words in an email that comes from Promofy.
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'supabase', 'templates')
WEB = 'https://dashboardpro.youssefelkarmi.tech'
ICON = 'https://raw.githubusercontent.com/hweb25/promofy/main/supabase/templates/assets/promofy-icon-96.png'

INK = '#111215'
TEXT = '#4B5160'
MUTED = '#8A90A0'
LINE = '#E8EAF0'
BG = '#F3F5F9'
BLUE = '#2F6BFF'
BLUE_DEEP = '#1A45B5'
BLUE_TINT = '#EEF4FF'
FONT = "'Plus Jakarta Sans',-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif"


def button(label, url):
    # Table-based so it looks the same in Outlook, Gmail and Apple Mail.
    return f'''
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:28px 0 0">
            <tr><td align="center" bgcolor="{INK}" style="border-radius:14px">
              <a href="{url}" target="_blank" style="display:inline-block;padding:16px 30px;font-family:{FONT};font-size:15px;font-weight:600;line-height:20px;color:#FFFFFF;text-decoration:none;border-radius:14px">{label}</a>
            </td></tr>
          </table>'''


def code_box(intro):
    return f'''
          <p style="margin:28px 0 10px;font-family:{FONT};font-size:14px;line-height:22px;color:{TEXT}">{intro}</p>
          <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">
            <tr><td align="center" bgcolor="{BLUE_TINT}" style="border-radius:14px;padding:18px 12px">
              <span style="font-family:{FONT};font-size:32px;font-weight:700;line-height:38px;letter-spacing:10px;padding-left:10px;color:{BLUE_DEEP}">{{{{ .Token }}}}</span>
            </td></tr>
          </table>'''


def link_fallback():
    return f'''
          <p style="margin:22px 0 0;font-family:{FONT};font-size:12px;line-height:18px;color:{MUTED}">¿El botón no funciona? Copia este enlace en tu navegador:<br>
            <a href="{{{{ .ConfirmationURL }}}}" target="_blank" style="color:{BLUE};text-decoration:none;word-break:break-all">{{{{ .ConfirmationURL }}}}</a></p>'''


def page(preheader, eyebrow, title, body, extra, safety):
    return f'''<!DOCTYPE html>
<html lang="es" xmlns="http://www.w3.org/1999/xhtml">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="color-scheme" content="light">
  <meta name="supported-color-schemes" content="light">
  <title>Promofy</title>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;600;700&display=swap" rel="stylesheet">
  <style>
    @media (max-width:600px) {{
      .card {{ padding:32px 24px !important; border-radius:20px !important; }}
      .h1 {{ font-size:24px !important; line-height:30px !important; }}
    }}
  </style>
</head>
<body style="margin:0;padding:0;background:{BG};-webkit-text-size-adjust:100%">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;color:transparent">{preheader}&#8199;&#65279;&#847;&#8199;&#65279;&#847;&#8199;&#65279;&#847;&#8199;&#65279;&#847;&#8199;&#65279;&#847;</div>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="{BG}" style="background:{BG}">
    <tr><td align="center" style="padding:32px 16px 40px">
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px">
        <tr><td style="padding:0 4px 20px">
          <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>
            <td style="padding-right:10px"><img src="{ICON}" width="40" height="40" alt="" style="display:block;border:0;border-radius:11px"></td>
            <td style="font-family:{FONT};font-size:21px;font-weight:700;letter-spacing:-0.4px;color:{INK}"><span style="color:#1F55E0">Promo</span>fy</td>
          </tr></table>
        </td></tr>
        <tr><td class="card" bgcolor="#FFFFFF" style="background:#FFFFFF;border:1px solid {LINE};border-radius:24px;padding:40px 40px 36px">
          <p style="margin:0 0 10px;font-family:{FONT};font-size:12px;font-weight:600;letter-spacing:1.4px;text-transform:uppercase;color:{BLUE}">{eyebrow}</p>
          <h1 class="h1" style="margin:0;font-family:{FONT};font-size:28px;font-weight:600;line-height:34px;letter-spacing:-0.5px;color:{INK}">{title}</h1>
          <p style="margin:16px 0 0;font-family:{FONT};font-size:15px;line-height:24px;color:{TEXT}">{body}</p>{extra}
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:30px 0 0"><tr><td style="border-top:1px solid {LINE};font-size:0;line-height:0">&nbsp;</td></tr></table>
          <p style="margin:18px 0 0;font-family:{FONT};font-size:13px;line-height:20px;color:{MUTED}">{safety}</p>
        </td></tr>
        <tr><td style="padding:24px 8px 0;font-family:{FONT};font-size:12px;line-height:19px;color:{MUTED};text-align:center">
          Promofy · Ofertas cerca de ti en Valencia y Ciudad de México<br>
          Es un correo automático sobre tu cuenta; no hace falta que respondas.<br>
          <a href="{WEB}/privacidad" target="_blank" style="color:{MUTED};text-decoration:underline">Privacidad</a>
          &nbsp;·&nbsp;
          <a href="{WEB}/terminos" target="_blank" style="color:{MUTED};text-decoration:underline">Términos</a>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>
'''


EMAILS = {
    # Sign-up confirmation. The app has a box for the code; the link opens
    # the "correo confirmado" page on the dashboard.
    'confirmation': dict(
        subject='Confirma tu cuenta de Promofy',
        preheader='Un toque y listo: activa tu cuenta y empieza a ver ofertas cerca de ti.',
        eyebrow='Cuenta nueva',
        title='Confirma tu correo',
        body='Hola: gracias por crear tu cuenta en Promofy. Confirma que '
             f'<strong style="color:{INK}">{{{{ .Email }}}}</strong> es tu correo y empieza a descubrir '
             'ofertas en los sitios que tienes cerca.',
        extra=button('Confirmar mi correo', '{{ .ConfirmationURL }}')
              + code_box('¿Estás en la app? Escribe este código en la pantalla de confirmación:')
              + f'''
          <p style="margin:10px 0 0;font-family:{FONT};font-size:13px;line-height:20px;color:{MUTED}">El enlace y el código caducan en 1 hora.</p>'''
              + link_fallback(),
        safety='¿No has creado una cuenta en Promofy? Ignora este correo: sin confirmar, la cuenta no se activa.',
    ),
    'recovery': dict(
        subject='Restablece tu contraseña de Promofy',
        preheader='Elige una contraseña nueva para tu cuenta de Promofy.',
        eyebrow='Contraseña',
        title='Crea una contraseña nueva',
        body='Recibimos una solicitud para cambiar la contraseña de la cuenta '
             f'<strong style="color:{INK}">{{{{ .Email }}}}</strong>. Toca el botón para elegir una nueva '
             'o, si estás en la app, escribe el código de abajo.',
        extra=button('Cambiar mi contraseña', '{{ .ConfirmationURL }}')
              + code_box('¿Estás en la app? Escribe este código en la pantalla «Nueva contraseña»:')
              + f'''
          <p style="margin:10px 0 0;font-family:{FONT};font-size:13px;line-height:20px;color:{MUTED}">El enlace y el código caducan en 1 hora y solo sirven una vez.</p>'''
              + link_fallback(),
        safety='Si no lo pediste tú, ignora este correo: tu contraseña seguirá siendo la misma.',
    ),
    'magic_link': dict(
        subject='Tu enlace para entrar en Promofy',
        preheader='Entra en Promofy sin contraseña.',
        eyebrow='Inicio de sesión',
        title='Entra en Promofy',
        body='Pulsa el botón para entrar en tu cuenta sin contraseña. El enlace caduca en 1 hora y solo sirve una vez.',
        extra=button('Entrar en Promofy', '{{ .ConfirmationURL }}')
              + code_box('O escribe este código:') + link_fallback(),
        safety='Si no intentaste entrar, ignora este correo: nadie puede entrar sin este enlace.',
    ),
    'email_change': dict(
        subject='Confirma tu nuevo correo en Promofy',
        preheader='Confirma el cambio de correo de tu cuenta de Promofy.',
        eyebrow='Cambio de correo',
        title='Confirma tu nuevo correo',
        body='Pediste cambiar el correo de tu cuenta de Promofy de '
             f'<strong style="color:{INK}">{{{{ .Email }}}}</strong> a '
             f'<strong style="color:{INK}">{{{{ .NewEmail }}}}</strong>. Confírmalo con el botón.',
        extra=button('Confirmar el cambio', '{{ .ConfirmationURL }}') + link_fallback(),
        safety='Si no pediste este cambio, ignora este correo y cambia tu contraseña.',
    ),
    'invite': dict(
        subject='Te invitaron a Promofy',
        preheader='Acepta la invitación y elige tu contraseña.',
        eyebrow='Invitación',
        title='Te invitaron a Promofy',
        body='Te han invitado a crear una cuenta en Promofy, la app de ofertas en los sitios que tienes cerca. '
             'Acepta la invitación para elegir tu contraseña.',
        extra=button('Aceptar la invitación', '{{ .ConfirmationURL }}') + link_fallback(),
        safety='Si no esperabas esta invitación, ignora este correo.',
    ),
    'reauthentication': dict(
        subject='Tu código de verificación de Promofy',
        preheader='Tu código para confirmar que eres tú.',
        eyebrow='Verificación',
        title='Confirma que eres tú',
        body='Escribe este código para terminar el cambio en tu cuenta. Caduca en 1 hora.',
        extra=code_box('Tu código:'),
        safety='Si no estabas haciendo ningún cambio, cambia tu contraseña.',
    ),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    subjects = {}
    for name, e in EMAILS.items():
        html = page(e['preheader'], e['eyebrow'], e['title'], e['body'], e['extra'], e['safety'])
        with open(os.path.join(OUT, name + '.html'), 'w', encoding='utf-8') as f:
            f.write(html)
        subjects[name] = e['subject']
    with open(os.path.join(OUT, 'subjects.json'), 'w', encoding='utf-8') as f:
        json.dump(subjects, f, ensure_ascii=False, indent=2)
        f.write('\n')
    print(f'{len(EMAILS)} emails in {os.path.relpath(OUT, ROOT)}')


if __name__ == '__main__':
    main()
