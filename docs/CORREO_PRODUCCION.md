# Correo de producción

Coordina con TI un relé SMTP autorizado para el dominio institucional. Una cuenta personal de Gmail vincula la continuidad del servicio, las cuotas y la recuperación de acceso a una persona. Otra opción es contratar SMTP transaccional de Brevo, Resend, SendGrid o Amazon SES. TI debe verificar el dominio remitente, autorizar el envío con SPF, habilitar la firma DKIM y configurar DMARC con alineación y supervisión.

Configura en el servidor SMTP_HOST, SMTP_PORT, SMTP_SECURITY (starttls en 587 o ssl en 465), SMTP_USER, SMTP_PASSWORD, MAIL_FROM y MAIL_FROM_NAME. El nombre visible predeterminado es appNestesia. La dirección remitente debe estar autorizada por el proveedor. ALLOWED_EMAIL_DOMAINS determina quién puede registrarse. Con una lista vacía se admiten todos los dominios.

Antes del despliegue configura ENV=production, rota las credenciales y recrea la API con `docker compose up -d --force-recreate api`. El arranque comprueba el canal TLS y la autenticación SMTP. Prueba un registro nuevo y verifica desde el buzón que el código activa la cuenta. Comprueba que los logs de producción están libres de códigos y del marcador de desarrollo.
