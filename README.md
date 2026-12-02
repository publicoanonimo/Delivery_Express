# proyco

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## API environments

Set `API_BASE_URL_DEVELOPMENT` and `API_BASE_URL_PRODUCTION` in `.env`. The
production URL must be filled with the production backend host before creating
a release. The legacy `API_BASE_URL` is used only as a development fallback.

Run against development with:

```sh
flutter run --dart-define=APP_ENV=development
```

Si `/tmp` tiene poco espacio, usa el lanzador del proyecto (por ejemplo para
Chrome):

```sh
bash scripts/flutter-dev.sh -d chrome
```

Este comando guarda los temporales del compilador y del navegador en
`.dart_tool/flutter_tmp`, dentro del disco del proyecto. También acepta otros
dispositivos y opciones de `flutter run`. Úsalo si aparece `Disk quota exceeded`
o un fallo de escritura de `_RandomAccessFile.writeFrom` al compilar.

Build an Android production release with:

```sh
flutter build appbundle --release --dart-define=APP_ENV=production
```

The environment is selected at build time, so changing `.env` requires a new
build. Do not put private credentials in a Flutter app's `.env`: bundled values
can be extracted from the installed application.

## Icono y pantalla de inicio móvil

El icono usa el logo azul de Delivery Express sobre el amarillo institucional
`#FECA34`, desde `assets/app_icon_delivery_yellow.png`. Para regenerar los tamaños nativos:

```sh
dart run flutter_launcher_icons
```

Android muestra el fondo amarillo y Flutter añade el logo azul durante la
restauración de la sesión. En iOS, `LaunchScreen.storyboard` ya muestra el logo
sobre el fondo amarillo. Para ver ambos cambios, recompila e instala la app.

## Configuración de APIs y tokens

Cada integración tiene un par `API_<NOMBRE>_PATH` y `API_<NOMBRE>_TOKEN`
en `.env`, agrupados en el mismo orden que `.env.example`.
`ApiConfig` resuelve las rutas relativas contra la URL del entorno; también
acepta URLs absolutas en los campos PATH. `{cliente}` se sustituye por el ID
del cliente autenticado, nunca por un cliente fijo.

| API | Variable de ruta | Variable de token |
| --- | --- | --- |
| Login | `API_CLIENTES_LOGIN_PATH` | `API_CLIENTES_LOGIN_TOKEN` |
| Registro | `API_CLIENTES_REGISTRO_PATH` | `API_CLIENTES_REGISTRO_TOKEN` |
| Perfil | `API_CLIENTES_PERFIL_PATH` | `API_CLIENTES_PERFIL_TOKEN` |
| Resumen | `API_CLIENTES_RESUMEN_PATH` | `API_CLIENTES_RESUMEN_TOKEN` |
| Editar perfil | `API_CLIENTES_EDITAR_PATH` | `API_CLIENTES_EDITAR_TOKEN` |
| Cambiar contraseña | `API_CLIENTES_PASSWORD_PATH` | `API_CLIENTES_PASSWORD_TOKEN` |
| Solicitudes del cliente | `API_SOLICITUDES_CLIENTE_PATH` | `API_SOLICITUDES_CLIENTE_TOKEN` |
| Crear solicitud | `API_SOLICITUDES_CREAR_PATH` | `API_SOLICITUDES_CREAR_TOKEN` |
| Solicitudes administrativas | `API_SOLICITUDES_ADMIN_PATH` | `API_SOLICITUDES_ADMIN_TOKEN` |
| Eventos de paquetes | `API_PAQUETES_EVENTOS_PATH` | `API_PAQUETES_EVENTOS_TOKEN` |
| Enviar correo | `API_CORREOS_ENVIAR_PATH` | `API_CORREOS_ENVIAR_TOKEN` |

Los nombres anteriores `TOKEN_INTEGRACION_*`, `TOKEN_ADMIN_SOLICITUDES`,
`API_CLIENT_LOGIN_PATH` y `API_ADMIN_SOLICITUDES_PATH` se aceptan como respaldo
para configuraciones existentes. Los nombres nuevos tienen prioridad.
Los tokens de perfil y resumen se migraron desde el antiguo token compartido
de obtener paquetes; deben tener permisos específicos en el servidor.

`API_PAQUETES_EVENTOS_URL`, cuando tiene valor, reemplaza la URL de eventos.
`API_GOOGLE_TOKENINFO_URL` configura la verificación pública de Google;
recibe el ID token como parámetro `id_token`, sin Bearer de integración.
`API_GOOGLE_LOGIN_TOKEN` conserva la credencial antigua de Google, pero el flujo
actual no la utiliza: después de verificar con Google usa el login de clientes.

La sesión devuelta por el login se guarda en almacenamiento seguro, no en
`.env`. `API_SOLICITUDES_CLIENTE_AUTH` selecciona de forma explícita la
credencial para Panel, Historial, Seguimiento y la tarea en segundo plano:

- `integration`: usa `API_SOLICITUDES_CLIENTE_TOKEN` incluso si hay una sesión
  guardada; es la configuración de `.env.example` para las rutas de integración.
- `session`: usa exclusivamente el token devuelto por el login. Es el valor
  predeterminado cuando la variable no está configurada.

No hay reintentos con otra credencial tras un 401/403. El ID sigue siendo el
cliente autenticado, cualquiera sea el modo elegido. La autorización de ese
cliente corresponde al backend; el token de integración no sustituye sus
controles de acceso. Una credencial vacía o un modo incorrecto se informa antes
de hacer la petición. Cambiar `.env` exige detener y volver a ejecutar Flutter;
el hot reload no vuelve a cargar `dotenv` desde `main()`.

Cuando el login incluye `cliente` y `user`, el ID del cliente tiene prioridad;
si solo viene `user.cliente_id`, se utiliza ese campo antes de `user.id`.
Después de actualizar una instalación que hubiera guardado un ID equivocado,
cierra la sesión y vuelve a entrar para obtener la identidad corregida.

Para Postman, usa Bearer Token con la variable de la fila correspondiente,
`Accept: application/json` y JSON para operaciones POST/PATCH. La respuesta
válida de solicitudes contiene `cliente` y `solicitudes.data`: una lista vacía
es un resultado sin envíos, no un error.
Un 401 indica autorización inválida; un 403 requiere revisar los permisos en
el backend. Renombrar un token no cambia sus permisos.
`API_ALLOW_BAD_CERTIFICATE` solo actúa en debug; no habilita certificados
inválidos en producción.

Este repositorio contiene el cliente Flutter, no el código del backend.
Las pruebas de conexiones usan respuestas simuladas y no modifican registros
reales. Ejecuta `flutter analyze` y `flutter test` después de cambiar conexiones.

## Tarifario Delivery Express

Crear Solicitud consulta `GET /api/tarifarios/delivery-express` del manual
TrackingBO, filtrando por `origen_id` y `destino_id`. La modalidad selecciona el
registro por `servicio_extra_id`. Se retiraron los importes locales de 15/20 Bs.
El formulario actual cotiza un paquete de 1 kg con el campo `peso1` de la respuesta.
El resumen, la confirmación y el QR de demostración conservan los decimales.
Sin una tarifa válida no se permite abrir la confirmación del envío.

`API_TARIFARIO_DELIVERY_EXPRESS_PATH` permite cambiar el endpoint en `.env`;
por defecto resuelve la ruta contra la URL base del entorno. También acepta una URL absoluta.
`API_TARIFARIO_DELIVERY_EXPRESS_TOKEN` define la credencial de consulta en
`.env`, junto a la ruta, siguiendo el esquema de las demás APIs. El campo se
entrega vacío; el manual describe la estructura y no incluye un JWT real.
Reinicia Flutter después de modificar la configuración. No publiques tokens
privados en el repositorio. Los assets de Flutter pueden extraerse del cliente;
para producción, las credenciales privadas deben mantenerse en un backend que
intermedie esta consulta. El permiso requerido es
`tarifario:delivery-express:read`; no se reutilizan tokens de otras APIs.

El adaptador lee de cada registro
`origen_id`, `destino_id`, `servicio_extra_id` (o los IDs de las relaciones
`origen`, `destino`, `servicio_extra`) y `peso1` numérico o cadena decimal. Los IDs de origen y destino pertenecen a catálogos separados. Por ejemplo, La Paz tiene origen 4 y destino 1. Formatos inválidos, tarifas duplicadas, rutas sin
precio y errores de conexión/autorización se informan sin precios de respaldo.
La creación envía el total como `precio` y, para pago en destino, incluye
`pago_destinatario: true`, `recargo_pago_destino` y `precio_sobrecargo`. El
QR usa el mismo total de `precio_sobrecargo`. El comprobante de Historial
usa el `precio` que devuelve el servidor. En la prueba de Dev, el POST recibió
22,50 Bs y creó el envío con 20,00 Bs. El listado devolvió recargo de 0,00 Bs.
El ajuste del precio persistido requiere corregir la ruta de creación en Dev.
