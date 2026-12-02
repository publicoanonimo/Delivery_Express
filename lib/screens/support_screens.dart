import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../exceptions/app_exception.dart';
import '../providers/correo_repository_provider.dart';
import '../providers/auth_provider.dart';
import '../services/reclamo_email_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/monito_widget.dart';
import '../widgets/press_scale_animation.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const _termsText = '''TÉRMINOS Y CONDICIONES

1. El uso de la aplicación implica la aceptación de estos términos.
2. El usuario es responsable de la información que comparte al crear un envío.
3. Los datos personales serán tratados conforme a la normativa vigente y para la prestación del servicio.
4. Correos puede actualizar estos términos para mejorar la experiencia del servicio.
5. El servicio se ofrece según la disponibilidad operativa y la normativa aplicable.''';

  static const _points = [
    (
      Icons.verified_user_outlined,
      '1. Aceptación del Servicio',
      'El registro o uso de la plataforma constituye conformidad con la normativa postal nacional e internacional.',
      Color(0xFFE5F0FC),
      AppColors.primaryBlue,
    ),
    (
      Icons.inventory_2_outlined,
      '2. Responsabilidad de Contenido',
      'El remitente certifica la veracidad de los datos y que el contenido no incluye mercancías prohibidas.',
      Color(0xFFEAF1F8),
      AppColors.primaryBlueDark,
    ),
    (
      Icons.security_outlined,
      '3. Protección de Datos Personales',
      'Toda información de contacto y entrega es tratada con confidencialidad para fines exclusivos de distribución.',
      Color(0xFFFFF3D1),
      Color(0xFFD28B00),
    ),
    (
      Icons.sync_rounded,
      '4. Actualizaciones del Servicio',
      'Correos podrá actualizar condiciones operativas y tarifarias garantizando la continuidad del servicio.',
      Color(0xFFE5F0FC),
      AppColors.primaryBlue,
    ),
    (
      Icons.location_on_outlined,
      '5. Cobertura en los 9 Departamentos',
      'La logística se ejecuta sujeta a las condiciones viales, climáticas y operativas en todo el territorio nacional.',
      Color(0xFFFFF3D1),
      Color(0xFFD28B00),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).backgroundDark,
      appBar: const _SupportAppBar(title: 'Términos y Condiciones'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          _SupportHero(
            icon: Icons.policy_outlined,
            eyebrow: 'MARCO LEGAL Y OPERATIVO',
            title: 'Términos del Servicio Postal',
            description:
                'Conoce los derechos, responsabilidades y garantías al gestionar tus envíos con Correos de Bolivia.',
            badges: const [
              'Documento Oficial',
              'Privacidad de Datos',
              'Versión 2026',
            ],
          ),
          const SizedBox(height: 22),
          const _SectionLabel('PUNTOS FUNDAMENTALES'),
          const SizedBox(height: 10),
          ..._points.asMap().entries.map(
            (entry) => _StaggeredFadeSlide(
              index: entry.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TermPoint(
                  icon: entry.value.$1,
                  title: entry.value.$2,
                  description: entry.value.$3,
                  iconBackground: entry.value.$4,
                  iconColor: entry.value.$5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CardHeading(
                  icon: Icons.article_outlined,
                  title: 'Texto Íntegro Registrado',
                ),
                const Divider(height: 24),
                Text(
                  _termsText,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    height: 1.65,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.of(context).surfaceSecondary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.primaryBlue),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Al continuar utilizando los servicios de la app, confirmas tu conformidad con estos términos.',
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      height: 1.4,
                      fontSize: AppTextStyles.bodySize,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _searchController = TextEditingController();

  static const _faqs = [
    (
      Icons.track_changes_outlined,
      'Rastreo',
      '¿Cómo rastreo mi envío con el código postal?',
      'Ingresa a la pestaña Seguimiento y escribe el código de envío. También puedes consultar el estado desde Historial.',
    ),
    (
      Icons.timer_outlined,
      'Tiempos',
      '¿Cuánto tarda en llegar un paquete entre departamentos?',
      'El tiempo depende del destino, la modalidad del servicio y las condiciones operativas. Revisa los movimientos del envío en Seguimiento.',
    ),
    (
      Icons.storefront_outlined,
      'Ventanilla',
      '¿Qué hago si mi paquete indica entrega en ventanilla?',
      'Acércate a la oficina central de Correos de tu ciudad portando tu cédula de identidad original y el código de seguimiento de tu paquete.',
    ),
    (
      Icons.delivery_dining_outlined,
      'Cartero',
      '¿Cómo solicitar la entrega a domicilio con un cartero?',
      'Al registrar tu solicitud de envío, selecciona la modalidad de entrega a domicilio y completa la dirección detallada junto a un teléfono activo.',
    ),
    (
      Icons.health_and_safety_outlined,
      'Seguridad',
      '¿Qué artículos están prohibidos o restringidos?',
      'Sustancias inflamables, explosivos, armas, dinero en efectivo no declarado, perecederos sin refrigeración y materiales ilícitos según la normativa postal.',
    ),
    (
      Icons.edit_location_alt_outlined,
      'Modificaciones',
      '¿Puedo cambiar la dirección de entrega una vez despachado?',
      'Una vez despachado el envío, los cambios de dirección dependen del estado del paquete y de la disponibilidad operativa. Contacta con atención al cliente.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final visibleFaqs = _faqs
        .where(
          (faq) =>
              query.isEmpty ||
              faq.$2.toLowerCase().contains(query) ||
              faq.$3.toLowerCase().contains(query) ||
              faq.$4.toLowerCase().contains(query),
        )
        .toList();

    return Scaffold(
      backgroundColor: AppColors.of(context).backgroundDark,
      appBar: const _SupportAppBar(title: 'Centro de Ayuda'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          const _SupportHero(
            icon: Icons.support_agent_rounded,
            eyebrow: 'SOPORTE AL USUARIO',
            title: '¿Cómo podemos ayudarte?',
            description:
                'Encuentra respuestas rápidas sobre tus paquetes, modalidades de recojo y soluciones operativas.',
          ),
          const SizedBox(height: 22),
          const _SectionLabel('CANALES DE CONTACTO OFICIAL'),
          const SizedBox(height: 10),
          Row(
            children: const [
              Expanded(
                child: _ContactCard(
                  icon: Icons.headset_mic_outlined,
                  title: 'Línea',
                  value: '71558028',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ContactCard(
                  icon: Icons.mark_email_read_outlined,
                  title: 'Correo Soporte',
                  value: 'atencionalcliente@correos.gob.bo',
                  accent: Color(0xFFD28B00),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Buscar preguntas (ventanilla, cartero, tiempo...)',
              prefixIcon: const Icon(
                Icons.search,
                color: AppColors.primaryBlue,
              ),
              filled: true,
              fillColor: AppColors.of(context).surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.of(context).border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.of(context).border),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionLabel('PREGUNTAS FRECUENTES'),
              Text(
                '${visibleFaqs.length} disponibles',
                style: TextStyle(
                  color: AppColors.of(context).primaryBlueDark,
                  fontWeight: FontWeight.w600,
                  fontSize: AppTextStyles.captionSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleFaqs.isEmpty)
            _WhiteCard(
              child: Text(
                'No hay preguntas que coincidan con tu búsqueda.',
                style: TextStyle(color: AppColors.of(context).textSecondary),
              ),
            )
          else
            ...visibleFaqs.asMap().entries.map(
              (entry) => _StaggeredFadeSlide(
                index: entry.key,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _FaqCard(
                    icon: entry.value.$1,
                    category: entry.value.$2,
                    question: entry.value.$3,
                    answer: entry.value.$4,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          _WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardHeading(
                  icon: Icons.info_outline,
                  title: 'Guía Institucional',
                ),
                Divider(height: 24),
                Text(
                  'AYUDA\n\nSi necesitas asistencia, puedes contactar con atención al cliente para consultar el estado de tus envíos, confirmar direcciones o resolver incidencias.\n\n• Estado de paquetes\n• Cambios de entrega\n• Reclamos por servicio\n• Soporte de uso de la app',
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    height: 1.65,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2C5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF2D878)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.assignment_late_outlined,
                  color: Color(0xFFB86B00),
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '¿Tu paquete sufrió algún percance?',
                        style: TextStyle(
                          color: Color(0xFF75400A),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Registra un reclamo para informar lo ocurrido.',
                        style: TextStyle(color: Color(0xFF9B641A)),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => context.push('/claims'),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Ir a Reclamos'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFC87900),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ClaimsScreen extends ConsumerStatefulWidget {
  const ClaimsScreen({super.key});

  @override
  ConsumerState<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends ConsumerState<ClaimsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _trackingController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _incidentType = 'Retraso';
  bool _sending = false;
  String? _sendError;

  static const _incidentTypes = [
    ('Retraso', Icons.schedule_outlined),
    ('Daño', Icons.broken_image_outlined),
    ('Pérdida', Icons.search_off_outlined),
    ('Entrega incorrecta', Icons.wrong_location_outlined),
    ('Otro', Icons.chat_bubble_outline),
  ];

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    _nameController.text =
        auth.cliente?.nombreCompleto ?? auth.user?.name ?? '';
    _emailController.text = auth.cliente?.correo ?? auth.user?.email ?? '';
    _phoneController.text = auth.cliente?.telefono ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _trackingController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _sendError = null;
    });

    try {
      final service = ReclamoEmailService(ref.read(correoRepositoryProvider));
      await service.enviar(
        nombre: _nameController.text,
        correo: _emailController.text,
        telefono: _phoneController.text,
        tipoIncidencia: _incidentType,
        codigoSeguimiento: _trackingController.text,
        descripcion: _descriptionController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tu reclamo se envió correctamente.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _trackingController.clear();
      _descriptionController.clear();
    } catch (error) {
      if (!mounted) return;
      setState(() => _sendError = mapException(error).message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).backgroundDark,
      appBar: const _SupportAppBar(title: 'Reclamos y Solicitudes'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          const _SupportHero(
            icon: Icons.assignment_late_rounded,
            eyebrow: 'ATENCIÓN Y RESOLUCIÓN',
            title: 'Formulario de Incidencias',
            description:
                'Tu satisfacción es nuestra prioridad. Cada reporte es analizado por nuestro equipo de fiscalización postal.',
          ),
          const SizedBox(height: 18),
          const _ClaimSteps(),
          const SizedBox(height: 18),
          _WhiteCard(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('TIPO DE INCIDENCIA'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _incidentTypes.map((type) {
                      final selected = type.$1 == _incidentType;
                      return ChoiceChip(
                        avatar: Icon(
                          type.$2,
                          size: 18,
                          color: selected
                              ? Colors.white
                              : AppColors.primaryBlue,
                        ),
                        label: Text(type.$1),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _incidentType = type.$1),
                        selectedColor: AppColors.primaryBlue,
                        backgroundColor: AppColors.of(context).surfaceSecondary,
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.of(context).textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.primaryBlue
                              : AppColors.of(context).border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  _ClaimField(
                    label: 'Nombre completo del remitente / destinatario',
                    controller: _nameController,
                    icon: Icons.person_outline,
                    validator: _required,
                  ),
                  _ClaimField(
                    label: 'Correo electrónico de contacto',
                    controller: _emailController,
                    icon: Icons.alternate_email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final requiredError = _required(value);
                      if (requiredError != null) return requiredError;
                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(value!.trim())) {
                        return 'Ingresa un correo electrónico válido.';
                      }
                      return null;
                    },
                  ),
                  _ClaimField(
                    label: 'Número de teléfono / celular de contacto',
                    controller: _phoneController,
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: _required,
                  ),
                  _ClaimField(
                    label: 'Código de seguimiento (opcional)',
                    controller: _trackingController,
                    icon: Icons.qr_code_2_rounded,
                    hint: 'Ej. SL00000101LP',
                    suffixIcon: IconButton(
                      tooltip: 'Pegar código',
                      onPressed: () async {
                        final clipboard = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (clipboard?.text != null) {
                          _trackingController.text = clipboard!.text!;
                        }
                      },
                      icon: const Icon(
                        Icons.content_paste,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  _ClaimField(
                    label: 'Descripción detallada del reclamo',
                    controller: _descriptionController,
                    icon: Icons.notes_outlined,
                    hint:
                        'Explica con precisión la situación ocurrida con las fechas y lugares relevantes...',
                    maxLines: 5,
                    validator: _required,
                  ),
                  if (_sendError != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _sendError!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  PressScaleAnimation(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.35,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: FilledButton.icon(
                        onPressed: _sending ? null : _submit,
                        icon: _sending
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          _sending
                              ? 'Enviando reclamo...'
                              : 'Enviar Reclamo Oficial',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 17),
                          textStyle: const TextStyle(
                            fontSize: AppTextStyles.bodyLargeSize,
                            fontWeight: FontWeight.w700,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }
    return null;
  }
}

class _SupportAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const _SupportAppBar({required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.of(context).backgroundDark,
      foregroundColor: AppColors.primaryBlueDark,
      elevation: 0,
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: AppTextStyles.headingSize,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        if (title == 'Términos y Condiciones')
          IconButton(
            tooltip: 'Copiar términos',
            icon: const Icon(Icons.content_copy_outlined),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: TermsScreen._termsText),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Términos copiados.')),
                );
              }
            },
          ),
      ],
    );
  }
}

class _SupportHero extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final List<String> badges;

  const _SupportHero({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    this.badges = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.blueGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlueDark.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -30,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.institutionalYellow.withValues(alpha: 0.25),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -20,
            child: IgnorePointer(
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryBlueLight.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: AppColors.of(
                                    context,
                                  ).surface.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Icon(
                                  icon,
                                  color: AppColors.institutionalYellow,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      eyebrow,
                                      style: const TextStyle(
                                        color: Color(0xFFB8CEE4),
                                        fontSize: AppTextStyles.captionSize,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: AppTextStyles.headingSize,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            description,
                            style: const TextStyle(
                              color: Color(0xFFD7E4F1),
                              fontSize: AppTextStyles.bodySize,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: MonitoWidget(height: 95, showShadow: false),
                    ),
                  ],
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: badges.map((badge) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.of(
                            context,
                          ).surface.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppTextStyles.captionSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: AppColors.of(context).textMuted,
      fontSize: AppTextStyles.captionSize,
      letterSpacing: 0.8,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _StaggeredFadeSlide extends StatelessWidget {
  final int index;
  final Widget child;
  final Duration delay = const Duration(milliseconds: 70);
  final Duration duration = const Duration(milliseconds: 400);

  const _StaggeredFadeSlide({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration + (delay * index),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 14),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _WhiteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _WhiteCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.of(context).surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.of(context).border, width: 1.1),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryBlueDark.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _TermPoint extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color iconBackground;
  final Color iconColor;

  const _TermPoint({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconBackground,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) => PressScaleAnimation(
    child: _WhiteCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.of(context).primaryBlueDark,
                    fontSize: AppTextStyles.bodySize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    height: 1.4,
                    fontSize: AppTextStyles.bodySize,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CardHeading extends StatelessWidget {
  final IconData icon;
  final String title;

  const _CardHeading({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primaryBlue, size: 22),
      const SizedBox(width: 10),
      Text(
        title,
        style: TextStyle(
          color: AppColors.of(context).primaryBlueDark,
          fontWeight: FontWeight.w700,
          fontSize: AppTextStyles.bodyLargeSize,
        ),
      ),
    ],
  );
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color accent;

  const _ContactCard({
    required this.icon,
    required this.title,
    required this.value,
    this.accent = AppColors.primaryBlue,
  });

  Future<void> _copyToClipboard(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title copiado al portapapeles.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo copiar $title: $error'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Toca para copiar',
    child: Semantics(
      button: true,
      label: 'Copiar $title: $value',
      child: PressScaleAnimation(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _copyToClipboard(context),
            child: _WhiteCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: accent, size: 25),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.of(context).primaryBlueDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      color: accent,
                      fontSize: AppTextStyles.captionSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 13, color: accent),
                      const SizedBox(width: 4),
                      Text(
                        'Toca para copiar',
                        style: TextStyle(
                          color: accent,
                          fontSize: AppTextStyles.captionSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FaqCard extends StatelessWidget {
  final IconData icon;
  final String category;
  final String question;
  final String answer;

  const _FaqCard({
    required this.icon,
    required this.category,
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) => _WhiteCard(
    padding: EdgeInsets.zero,
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      iconColor: AppColors.primaryBlue,
      collapsedIconColor: AppColors.primaryBlue,
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.of(context).surfaceSecondary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryBlue, size: 21),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              category,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: AppTextStyles.captionSize,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            question,
            style: TextStyle(
              color: AppColors.of(context).primaryBlueDark,
              fontSize: AppTextStyles.bodySize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      children: [
        const Divider(height: 1),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            answer,
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              height: 1.5,
              fontSize: AppTextStyles.bodySize,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ClaimSteps extends StatelessWidget {
  const _ClaimSteps();

  @override
  Widget build(BuildContext context) {
    const steps = ['Registro', 'Evaluación', 'Solución'];
    return _WhiteCard(
      child: Row(
        children: List.generate(steps.length, (index) {
          final active = index == 0;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? AppColors.primaryBlue
                        : const Color(0xFFE7EDF4),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: active
                          ? Colors.white
                          : AppColors.of(context).textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: AppTextStyles.bodySize,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    steps[index],
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.of(context).textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: AppTextStyles.captionSize,
                    ),
                  ),
                ),
                if (index < steps.length - 1)
                  Expanded(
                    child: Divider(
                      indent: 8,
                      endIndent: 8,
                      color: AppColors.of(context).border,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ClaimField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;

  const _ClaimField({
    required this.label,
    required this.controller,
    required this.icon,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.validator,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.of(context).primaryBlueDark,
            fontWeight: FontWeight.w600,
            fontSize: AppTextStyles.bodySize,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.primaryBlue, size: 23),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.of(context).surfaceSecondary,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.of(context).border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.primaryBlue,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
