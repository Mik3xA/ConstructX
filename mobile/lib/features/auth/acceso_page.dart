import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/shells.dart';
import '../../core/logic/reglas.dart';
import '../../core/models/modelos.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/paleta.dart';
import '../comun/widgets.dart';

/// Ingreso (clientes y personal) y alta de clientes.
class AccesoPage extends StatefulWidget {
  const AccesoPage({super.key, this.registro = false, this.volver});
  final bool registro;
  final String? volver;

  @override
  State<AccesoPage> createState() => _AccesoPageState();
}

class _AccesoPageState extends State<AccesoPage> {
  late bool _registro = widget.registro;
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nombre = TextEditingController();
  final _empresa = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  bool _cargando = false;
  String? _error;

  static const demos = [
    ('Cliente', 'cliente@constructx.mx'),
    ('Admin', 'admin@constructx.mx'),
    ('Bodega', 'bodega@constructx.mx'),
    ('Residente', 'residente@constructx.mx'),
  ];

  @override
  void dispose() {
    for (final c in [_email, _password, _nombre, _empresa, _telefono, _direccion]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Cliente: vuelve a donde estaba (p. ej. el carrito). Personal: a su panel.
  String _destino(Usuario u) {
    final v = widget.volver ?? '';
    final seguro = v.startsWith('/') && !v.startsWith('//');
    if (!seguro) return AuthService.inicioDe(u.rol);
    final esPanel = v.startsWith('/panel');
    return (u.rol == Rol.cliente) != esPanel ? v : AuthService.inicioDe(u.rol);
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final router = GoRouter.of(context);
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final u = _registro
          ? await auth.registrar(
              nombre: _nombre.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              empresa: _empresa.text.trim().isEmpty ? null : _empresa.text.trim(),
              telefono: _telefono.text.trim().isEmpty ? null : _telefono.text.trim(),
              direccion: _direccion.text.trim(),
            )
          : await auth.login(_email.text, _password.text);
      router.go(_destino(u));
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/'), tooltip: 'Volver a la tienda'),
        title: const LogoConstructx(),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Iniciar sesión')),
                ButtonSegment(value: true, label: Text('Crear cuenta')),
              ],
              selected: {_registro},
              onSelectionChanged: (s) => setState(() {
                _registro = s.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 20),
            Text(_registro ? 'Crea tu cuenta de cliente' : 'Bienvenido de nuevo',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            Text(
              _registro
                  ? 'Pide fletes de material directo a tu obra.'
                  : 'Clientes y equipo interno (administración, bodega y obra) entran con su correo y contraseña.',
              style: TextStyle(color: context.cx.textoSuave),
            ),
            const SizedBox(height: 16),
            Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_registro) ...[
                  TextFormField(
                    key: const ValueKey('nombre'),
                    controller: _nombre,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe tu nombre' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(controller: _empresa, decoration: const InputDecoration(labelText: 'Empresa (opcional)')),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  key: const ValueKey('email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Correo'),
                  validator: (v) => emailValido(v ?? '') ? null : 'Correo inválido',
                ),
                const SizedBox(height: 10),
                if (_registro) ...[
                  TextFormField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const ValueKey('direccion'),
                    controller: _direccion,
                    decoration: const InputDecoration(labelText: 'Dirección de entrega'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe la dirección de tu obra' : null,
                  ),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  key: const ValueKey('password'),
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(labelText: _registro ? 'Contraseña (mín. 8 caracteres)' : 'Contraseña'),
                  validator: (v) => _registro ? (passwordValida(v ?? '') ? null : 'Mínimo 8 caracteres') : ((v ?? '').isEmpty ? 'Escribe tu contraseña' : null),
                  onFieldSubmitted: (_) => _enviar(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey('error-acceso'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: context.cx.peligroSuave, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error!, style: TextStyle(color: context.cx.peligro, fontWeight: FontWeight.w600)),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('enviar-acceso'),
                  onPressed: _cargando ? null : _enviar,
                  child: Text(_cargando ? 'Un momento…' : (_registro ? 'Crear cuenta' : 'Entrar')),
                ),
              ]),
            ),
            if (!_registro) ...[
              const SizedBox(height: 24),
              Text('CUENTAS DE PRUEBA · ConstructX123!',
                  style: TextStyle(fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: context.cx.textoSuave)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (rol, email) in demos)
                  ActionChip(
                    label: Text(rol),
                    avatar: const Icon(Icons.person_outline, size: 18, color: Paleta.naranja),
                    onPressed: () => setState(() {
                      _email.text = email;
                      _password.text = 'ConstructX123!';
                    }),
                  ),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}
