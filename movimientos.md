# Movimientos del proyecto Proyco

Documento técnico del proyecto Flutter **Correos de Bolivia / Proyco**.

Este archivo explica qué contiene el proyecto, cómo se construyó cada parte y cómo circulan los datos desde el backend hasta la interfaz.

## 1. Tecnologías y dependencias

El proyecto está construido con Flutter y Dart.

Dependencias principales:

- `flutter_riverpod`: administración del estado y conexión entre pantallas, providers y repositorios.
- `http`: comunicación HTTP con el backend.
- `shared_preferences`: persistencia local de sesión, caché y estados previamente notificados.
- `go_router`: navegación y protección de rutas.
- `shimmer`: esqueletos visuales durante la carga.
- `flutter_dotenv`: lectura de variables del archivo `.env`.
- `geolocator`: obtención de coordenadas GPS.
- `geocoding`: conversión de coordenadas a ciudad y dirección.
- `flutter_local_notifications`: notificaciones locales de cambios de estado.

La configuración está declarada en `pubspec.yaml`.

## 2. Punto de entrada

Archivo: `lib/main.dart`

1. Inicializa Flutter con `WidgetsFlutterBinding.ensureInitialized()`.
2. Carga las variables opcionales de `.env`.
3. Envuelve la aplicación en `ProviderScope` para habilitar Riverpod.
4. Construye `MyApp`.
5. Configura `MaterialApp.router`, el tema global y el router.

Comentario: `main.dart` solo inicia la aplicación. La lógica de autenticación, navegación y consultas está separada en otras capas.

## 3. Estructura general

```text
lib/
  main.dart
  app_home.dart
  validators.dart
  config/
  exceptions/
  models/
  providers/
  repositories/
  screens/
  services/
  storage/
  theme/
  widgets/
```

La separación usada es:

- **Models**: representan datos del backend y solicitudes de la aplicación.
- **Providers**: mantienen estados y coordinan operaciones.
- **Repositories**: definen y ejecutan acceso a datos.
- **Services**: contienen servicios técnicos como GPS, sesión, caché y notificaciones.
- **Screens**: componen las pantallas completas.
- **Widgets**: contienen piezas visuales reutilizables.
- **Theme**: concentra colores, espaciados, tipografías y tema Material.

## 4. Navegación y autenticación

Archivo: `lib/config/app_router.dart`

Rutas principales:

- `/login`: inicio de sesión.
- `/panel`: panel principal.
- `/crear-solicitud`: formulario de nueva solicitud.
- `/historial`: historial de solicitudes.

El router consulta `authProvider` para decidir si el usuario está autenticado.

- Un usuario no autenticado que intenta acceder a una ruta protegida vuelve a `/login`.
- Un usuario autenticado que visita `/login` es enviado a `/panel`.

Archivo: `lib/app_home.dart`

`AppHome` contiene el `Scaffold` principal, el menú lateral, la barra superior, la navegación inferior y un `PageView` con:

1. `PanelScreen`.
2. `CrearSolicitudScreen`.
3. `HistorialScreen`.

El menú lateral presenta una cabecera con degradado amarillo que cubre la parte superior hasta la barra de estado, nombre y correo en azul oscuro, opciones en tarjetas claras con descripciones y cierre de sesión fijo al pie. Sus opciones permiten abrir perfil, términos, ayuda y reclamos.

La barra superior compartida por las cuatro pestañas tiene formato flotante con esquinas superiores rectas e inferiores redondeadas, degradado amarillo y el logo de Delivery Express centrado y teñido de azul oscuro. La pestaña activa muestra su icono sobre una cápsula amarilla. Ocupa todo el ancho y extiende el amarillo detrás de la barra de estado del móvil, con sus iconos oscuros; el reloj y los controles de la app respetan sus zonas seguras. La navegación inferior redondea únicamente sus esquinas superiores a 30 px y mantiene rectas las inferiores. `ClientPageLayout` superpone la barra sin franja opaca: el espacio inicial incluye el alto de la barra de estado dentro del padding desplazable de cada pestaña. El botón de tema oscuro se retiró y la aplicación se fija en modo claro.

También inicia las consultas del cliente y administra el timer de verificación de estados mientras el usuario permanece en Panel o Historial.

## 5. Inicio de sesión y sesión local

El acceso presenta el logo blanco de Delivery Express sobre una cabecera azul y un fondo amarillo degradado alrededor del formulario.

Pantallas:

- `lib/screens/login_screen.dart`
- `lib/screens/register_screen.dart`

Providers y repositorios:

- `authProvider` mantiene el usuario autenticado.
- `auth_repository.dart` define el contrato.
- `auth_repository_api.dart` comunica con el backend.

Servicio: `lib/services/session_service.dart`

Guarda el token en `FlutterSecureStorage`. Usa `SharedPreferences` para el
ID del cliente, nombre, correo, perfil y estado de sesión. Las sesiones antiguas
migran el token desde preferencias al almacenamiento seguro al restaurarse.

Las claves se centralizan en `lib/storage/storage_keys.dart`.

## 6. Acceso al backend

Configuración: `lib/config/api_config.dart` y `.env`.

Los repositorios construyen las peticiones HTTP con las rutas y tokens
configurados por API. Los nombres y el procedimiento de migración se documentan
en README.md. Se retiró el servicio simulado de JSONPlaceholder.

El login prioriza la identidad `cliente.id` sobre `user.id`, ya que pueden ser
distintos. Si solo existe `user.cliente_id`, ese campo también tiene prioridad
sobre `user.id`. Panel, Historial y Seguimiento utilizan el ID de la
sesión para identificar al cliente. La credencial de consulta se selecciona
con `API_SOLICITUDES_CLIENTE_AUTH` (`integration` o `session`), como se documenta
en README.md; los permisos finales dependen del backend. Los fallos de notificaciones
no impiden mostrar los datos cargados en Panel.

Archivos auxiliares:

- `api_http_client.dart`: contrato común del cliente HTTP.
- `api_http_client_io.dart`: implementación para plataformas IO.
- `api_http_client_stub.dart`: implementación alternativa para plataformas que no usan IO.

Repositorios:

- `AuthRepository`: autenticación.
- `ClienteRepository`: datos del cliente y resumen.
- `SolicitudRepository`: listado y creación de solicitudes.

La pantalla no debería llamar HTTP directamente. El flujo esperado es:

```text
Screen -> Provider/Notifier -> Repository -> Cliente HTTP -> Backend
```

## 7. Modelos principales

### `ClienteModel`

Representa los datos del cliente: nombre, correo, teléfono, CI, ciudad y dirección.

### `SolicitudCrearRequest`

Contiene los datos enviados al backend al crear un nuevo envío.

### `SolicitudModel`

Representa una solicitud recibida del backend, incluyendo:

- ID y código de seguimiento.
- Origen y destino.
- Contenido, cantidad y peso.
- Datos de remitente y destinatario.
- Direcciones y teléfonos.
- Precio y opciones de pago.
- Código de barras.
- Estado, estado_id y fechas.

### `SolicitudesPaginadas`

Contiene la lista de solicitudes y la información de paginación.

### `ResumenSolicitudesModel`

Contiene las estadísticas que presenta el panel:

- Activas.
- Pendientes.
- En tránsito.
- En reparto.
- Entregadas.
- Canceladas.
- Otros.
- Eficiencia.

## 8. Estados de una solicitud

Archivo: `lib/models/solicitud_model.dart`

El enum actual refleja el flujo informado por el backend:

```dart
enum EstadoSolicitud {
  solicitudEnviada,
  almacen,
  cartero,
  ventanilla,
  transito,
  recibido,
  entregado,
  devolucion,
  cancelado,
  desconocido,
}
```

`SolicitudEstadoMapping.mapearEstado()` transforma el texto recibido desde la base de datos a ese enum.

El mapeo es defensivo y usa `contains()` para tolerar diferencias temporales de mayúsculas, tildes o textos adicionales:

- `CANCEL` -> `cancelado`.
- `DEVOLUCION` o `DEVOLUCIÓN` -> `devolucion`.
- `RECIBIDO` -> `recibido`.
- `ENTREGAD` (incluye `ENTREGADO` y `ENTREGADA`) -> `entregado`.
- `TRANSITO` o `TRÁNSITO` -> `transito`.
- `ALMACEN` o `ALMACÉN` -> `almacen`.
- `CARTERO` -> `cartero`.
- `VENTANILLA` -> `ventanilla`.
- `SOLICITUD` -> `solicitudEnviada`.
- Texto no reconocido -> `desconocido`.

### Agrupación actual de estadísticas

La agrupación utiliza el nombre del estado recibido desde el backend; `RECIBIDO` se distingue de `ENTREGADO` y `ENTREGADA`.

- **Pendientes**: `solicitudEnviada`.
- **En tránsito**: `almacen`, `transito`, `recibido`.
- **En reparto**: `cartero`, `ventanilla`.
- **Canceladas**: `cancelado`, `devolucion`.
- **Activas**: pendientes + tránsito + reparto.
- **Entregadas**: `entregado`; no se incluyen entre las activas. `CARTERO` y `VENTANILLA` siguen en reparto.

La tarjeta de entregadas y el gráfico utilizan esta misma categoría.

## 9. Panel principal

Archivo: `lib/screens/panel_screen.dart`

El panel consume `clientePanelProvider` y muestra datos que vienen del endpoint de solicitudes del cliente.

Muestra:

- Saludo y botones superpuestos a la izquierda sobre el GIF `assets/bienvenida.gif`, con el personaje a la derecha, botones compactos y fondo con `AppColors.blueGradient`, compartido con Consejo rápido; el GIF conserva su propia imagen. La altura sigue la proporción 16:9 del GIF con un máximo de 260 px en pantallas grandes, sin bandas verticales adicionales; el contenido superpuesto se ajusta al alto disponible. Con movimiento reducido se utiliza la imagen estática de la mascota.
- Datos del cliente en un popup centrado desde el botón de perfil junto a notificaciones; permite editar y guardar el perfil dentro del mismo popup.
- Orden de tarjetas y barras: Activas, En tránsito, Pendientes, En reparto, Entregadas y Canceladas.
- Estadísticas agrupadas por estado, en tarjetas blancas con bordes redondeados y sombras suaves, detalles pastel por estado en la esquina superior derecha, iconos en recuadros del mismo tono y cifras grandes centradas en azul oscuro. Activas utiliza el mismo borde pastel discreto que las demás tarjetas. En reparto usa violeta tanto en el icono como en el segmento de la dona. El título Resumen de Solicitudes y su descripción están centrados en azul sobre el panel blanco, sin fondo azul. El panel blanco sin borde contiene solo una gráfica de dona con el total de Solicitudes en el centro y segmentos en versiones pastel suaves de los colores de las tarjetas. Utiliza las categorías excluyentes Pendientes, En tránsito, En reparto, Entregadas y Canceladas, más Otros cuando exista; Activas no se suma de nuevo porque es un subtotal. Cada segmento muestra su porcentaje dentro del anillo; el desglose y los porcentajes se conservan en la descripción de accesibilidad, sin leyenda ni título adicionales. Debajo se muestra una tarjeta azul difuminada con TIP DE CORREOS, Consejo rápido y el mensaje para crear una solicitud desde Crear Solicitud. Cada tarjeta abre directamente los envíos de su grupo, sin filtro intermedio.
- Búsqueda por código, ID o barcode desde **Rastrear Envío**.
- Última verificación automática.
- Mensajes de carga, error y ausencia de datos.

Acciones implementadas:

- **Nueva Solicitud**: cambia a la pestaña del formulario.
- **Rastrear Envío**: abre una búsqueda por código.
- **Buscar**: localiza una solicitud ya consultada desde el backend.
- **Tarjeta de estado**: abre sus envíos; al pulsar uno se abre `SolicitudDetailScreen` con el modelo real.
- **Actualizar**: vuelve a llamar al repositorio.

Provider: `lib/providers/cliente_panel_provider.dart`

Este provider consulta `obtenerSolicitudesCliente()`, crea el resumen de estados y mantiene `lastVerificationAt` para la interfaz.

## 10. Historial y detalle

Archivo: `lib/screens/historial_screen.dart`

El historial:

- Consulta solicitudes del cliente.
- Permite buscar por ID, origen, destino o destinatario.
- Filtra por etiqueta de estado.
- Soporta paginación con `Cargar más`.
- Cada tarjeta muestra tres botones circulares con etiquetas negras debajo del icono: Seguimiento, Descargar y Compartir. Compartir abre el menú del sistema.
- Permite actualizar mediante gesto de refresh.
- Muestra caché si la consulta online falla.

Archivo: `lib/screens/solicitud_detail_screen.dart`

Presenta la información completa de una solicitud:

- Estado actual.
- Código e ID.
- Contenido y cantidad.
- Peso y precio.
- Remitente y destinatario.
- Direcciones.
- Fechas.
- Observaciones cuando existen.

## 11. Creación de solicitudes

Archivo: `lib/screens/crear_solicitud_screen.dart`

El formulario contiene campos para:

- Origen y destino.
- Dirección de entrega.
- Datos del remitente.
- Dirección de recojo.
- Peso, cantidad y descripción.
- Datos del destinatario.
- Estado del registro.

### Selección de origen y GPS opcional

El departamento de origen se puede elegir en un desplegable con los mismos nueve
departamentos del destino. La selección se conserva en el borrador y se utiliza
para consultar la tarifa de la API y construir la solicitud.

Si no existe un origen guardado, la pantalla intenta detectarlo al abrirse. El
botón **Usar GPS** permite volver a solicitar la detección. Los errores o permisos
denegados no borran el origen seleccionado ni impiden completar el formulario
manualmente. Si el usuario elige un departamento mientras el GPS está pendiente,
ese resultado tardío no reemplaza su selección.

Servicio: `lib/services/location_service.dart`, proporcionado por
`lib/providers/location_provider.dart`. Verifica servicio y permisos, obtiene
coordenadas y convierte el departamento a una opción válida del selector.
La dirección de recojo y los datos del remitente se toman del perfil del cliente.

### Rendimiento del formulario

Se aplicaron medidas para reducir reconstrucciones innecesarias:

- El botón de envío observa únicamente el estado de carga.
- El feedback de éxito/error observa únicamente `viewState`.
- La raíz del formulario no observa el provider completo.
- Los campos de texto usan controllers locales.
- La validación automática está deshabilitada durante la interacción para evitar trabajo durante la animación del teclado.
- El formulario usa `SingleChildScrollView`.
- El layout de origen/destino se adapta a móviles mediante `Wrap` y `LayoutBuilder`.
- La fila de ubicación se apila en anchos pequeños para evitar overflow.

El banner de Seguimiento usa el degradado amarillo institucional con texto e iconos de cabecera azules. Sus filtros comparten iconos y colores de `DashboardStatus.cardAccent` con las tarjetas del Panel; En reparto se identifica en violeta y Entregados con el icono de entrega final.

Los selectores de Crear muestran Sucre, Trinidad y Cobija para las rutas que la API identifica como Chuquisaca, Beni y Pando. El precio de pago en origen usa la tarifa del catálogo, y el pago en destino suma 2,50 Bs en la cotización, el QR de demostración y el comprobante generado en el cliente. Al crear la solicitud, el cliente envía el total en `precio` e incluye `pago_destinatario: true`, `recargo_pago_destino` y `precio_sobrecargo` si se eligió destino. `precio_sobrecargo` contiene el total de la tarifa base más el recargo y se usa también en el QR. El comprobante de Historial lee el `precio` devuelto por la API. La prueba en Dev confirmó que la ruta actual recalcula y devuelve la tarifa base para esa petición, con recargo cero en el listado. El servidor debe validar el importe contra el tarifario y persistir el total con el recargo aplicado una sola vez.

### Confirmación y pago de demostración

La ventana de confirmación muestra primero el total y un QR de demostración, sin mascota. `PagoQrDemoCard` usa `barcode` para dibujar un QR válido cuyo contenido `proyco-demo://pago` incluye referencia, monto y moneda BOB; no contiene datos personales ni una orden bancaria.

`pagoDemoProvider` coordina la generación y verificación mediante `PagoDemoRepository`. La implementación local simula la verificación; no llama a una pasarela ni marca solicitudes como pagadas. El botón **Verificar pago** registra la solicitud automáticamente al completar la verificación simulada. La app bloquea otros toques durante la verificación y el guardado. Cuando la API devuelve el código, el cliente limpia el formulario y el borrador, y recarga Panel e Historial. El comprobante conserva el importe confirmado. Para conectar pagos reales se necesita implementar generación y verificación en el backend con el contrato de la pasarela; el cliente no debe aceptar la simulación como prueba de pago real.

## 12. Validadores

Archivo: `lib/validators.dart`

Los validadores son síncronos y trabajan sobre texto local. Validan, entre otros:

- Campos obligatorios.
- Cantidad.
- Carnet.
- Dirección.
- Rangos de texto.
- Origen y destino.
- Peso.
- Descripción.
- Nombre del destinatario.
- Teléfono boliviano.

No hacen llamadas HTTP, GPS, almacenamiento ni operaciones asíncronas.

## 13. Notificaciones locales

Archivos:

- `lib/services/notification_service.dart`
- `lib/providers/notification_provider.dart`

El servicio compara el estado actual de cada solicitud con el último estado persistido en `SharedPreferences`.

### Funcionamiento

1. Primera consulta: guarda los estados actuales sin notificar.
2. Consulta posterior: detecta cambios de estado.
3. Si una solicitud cambió, genera el mensaje correspondiente.
4. Guarda los nuevos estados para futuras comparaciones.

### Mensajes

Cada estado tiene título y cuerpo específicos:

- Solicitud enviada: solicitud recibida y en procesamiento.
- Almacén: llegada al almacén de origen.
- Tránsito: paquete en camino.
- Recibido: llegada a la ciudad destino.
- Cartero: entrega por cartero y aviso de atención.
- Ventanilla: paquete esperando recojo.
- Devolución: inicio del proceso de devolución.
- Cancelado: solicitud cancelada.
- Desconocido: actualización genérica.

### Canales Android

- `accion_requerida`: importancia alta, sonido y vibración para `cartero` y `ventanilla`.
- `informativo`: importancia normal para el resto.

### Verificación automática

`AppHome` crea un `Timer.periodic` de 60 segundos mientras la pestaña activa es Panel o Historial.

Cada ciclo vuelve a consultar:

- `clientePanelProvider`.
- `historialProvider`.

Al salir de esas pantallas, el timer se cancela para evitar consumo innecesario de batería y datos.

### Limitación importante

Como no existe push real con FCM desde el backend, estas notificaciones son locales y solo se disparan mientras la app está abierta o cuando se vuelve a abrir.

Si la aplicación está completamente cerrada, el usuario no recibirá en tiempo real el aviso de `CARTERO` o `VENTANILLA` hasta abrirla nuevamente.

Para que el aviso sea realmente inmediato, el backend debe implementar FCM y la aplicación debe registrar el token del dispositivo.

## 14. Caché offline

Archivos:

- `lib/services/historial_cache_service.dart`
- `lib/providers/local_storage_providers.dart`

Cuando el historial online se carga correctamente, se guarda localmente.

Si una consulta posterior falla:

1. Se intenta recuperar el historial cacheado.
2. Si existe, se muestra como información offline.
3. La pantalla informa que los datos provienen de caché.
4. Si no existe caché, se muestra el estado de error.

## 15. Estados visuales y widgets reutilizables

`lib/widgets/` contiene componentes como:

- `shipment_status.dart`: centraliza etiqueta, icono y color de cada estado.
- `estado_chip.dart`: chip visual de estado.
- `solicitud_card.dart`: tarjeta de solicitud.
- `alert_card.dart`: última actualización y acceso al detalle.
- `banner_card.dart`: saludo y acciones principales.
- `tracking_search_card.dart`: búsqueda de seguimiento.
- `dashboard_stat_card.dart`: tarjeta de métrica.
- `client_info_card.dart`: información del cliente.
- `loading_skeleton.dart`: estado de carga.
- `error_state_widget.dart`: estado de error y reintento.
- `empty_state_widget.dart`: estado vacío y acción.
- `quick_tip_card.dart`: consejo visual.
- `dashboard_section_title.dart`: títulos de secciones.
- `state_placeholder.dart`: placeholder reutilizable.

La presentación de estados no debe duplicarse en pantallas: debe utilizar `ShipmentStatus`.

La mascota `MonitoWidget` usa balanceo y desplazamiento vertical continuos, respeta la preferencia de reducir animaciones y pausa el movimiento cuando `TickerMode` está desactivado. Las secciones Origen y remitente, Destinatario, Detalle del paquete y Modalidad de servicio de Crear Solicitud reutilizan una tarjeta clara con bordes redondeados, cabecera con `AppColors.yellowAccentGradient`, texto azul oscuro e iconos sobre una base clara. La bienvenida de Crear, la cotización y los filtros de Historial usan el mismo degradado.

## 16. Tema y diseño

Archivos:

- `lib/theme/app_colors.dart`: paleta de colores.
- `lib/theme/app_spacing.dart`: espaciados y breakpoints.
- `lib/theme/app_text_styles.dart`: estilos tipográficos.
- `lib/theme/app_theme.dart`: tema Material de la aplicación.

El diseño utiliza fondos, tarjetas de información, colores diferenciados por estado, layouts responsive y componentes reutilizables. La interfaz usa la familia Inter incluida en la app y la escala de tamaños definida en `AppTextStyles`.

## 17. Configuración Android

La dependencia de notificaciones requiere core library desugaring.

Archivo: `android/app/build.gradle.kts`

Configuración añadida:

```kotlin
compileOptions {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
    isCoreLibraryDesugaringEnabled = true
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

También están declarados los permisos de ubicación en el manifest Android.

## 18. Configuración iOS

El archivo `ios/Runner/Info.plist` contiene la descripción del permiso de ubicación para el uso de GPS durante la creación de solicitudes.

### Identidad al iniciar

El icono Android/iOS se genera desde `assets/app_icon_delivery_yellow.png`, con el logo azul sobre el amarillo institucional `#FECA34`. Android muestra el fondo amarillo antes del primer cuadro de Flutter. iOS muestra el logo centrado en `LaunchScreen.storyboard` sobre el mismo amarillo. `AppLaunchScreen` mantiene el fondo amarillo y el logo azul mientras se restaura la sesión. Para regenerar los iconos usa `dart run flutter_launcher_icons` y recompila e instala la aplicación.

## 19. Flujo completo de datos

```text
Usuario inicia sesión
        |
        v
authProvider / AuthRepository
        |
        v
AppHome valida sesión y crea las pestañas
        |
        +--> PanelScreen
        |       |
        |       +--> clientePanelProvider
        |       |       |
        |       |       +--> SolicitudRepository
        |       |               |
        |       |               +--> Cliente HTTP / Backend
        |       |
        |       +--> NotificationService compara estados
        |
        +--> HistorialScreen
        |       |
        |       +--> historialProvider
        |               |
        |               +--> API o caché local
        |
        +--> CrearSolicitudScreen
                |
                +--> GPS / geocoding
                +--> validadores locales
                +--> SolicitudCrearRequest
                +--> SolicitudRepository.crearSolicitud()
```

## 20. Verificación y comandos

Desde la raíz del proyecto:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

El proyecto fue validado con `flutter analyze` sin errores después de integrar los cambios principales.

## 21. Pendientes importantes

- Confirmar con backend los nombres exactos de `nombre_estado`, incluyendo tildes y mayúsculas.
- Confirmar el `estado_id` correspondiente a cada estado.
- Confirmar si `CARTERO` y `VENTANILLA` son estados finales.
- Confirmar con backend los IDs del estado de entrega; el cliente ya reconoce `ENTREGADO` y `ENTREGADA` por nombre.
- Evaluar FCM si las notificaciones deben llegar con la app completamente cerrada.
- Realizar profiling Android real con un dispositivo o emulador para medir la animación del teclado.
- Corregir o adaptar los tests de widgets que monten Material widgets sin un ancestro `MaterialApp` o `Scaffold`.

### Integración del tarifario Delivery Express

`CrearSolicitudScreen` observa `tarifasRutaProvider`, que consulta
`TarifarioRepository` / `TarifarioRepositoryApi`. Se filtra por origen y destino
y se selecciona la modalidad con `servicio_extra_id`, usando `peso1`
para el peso fijo actual de 1 kg. Se retiró el cálculo local de 15/20 Bs.
Los estados de carga/error y el reintento aparecen en el resumen; sin precio
válido no se abre la confirmación. Configuración, límites del contrato y
IDs separados de origen y destino se describen en README.md.
