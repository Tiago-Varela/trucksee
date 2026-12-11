import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truck_see/features/auth/data/auth_repository.dart';
import 'package:truck_see/features/auth/domain/auth_models.dart';
import 'package:truck_see/features/auth/presentation/auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  // Empresa
  final _businessNameController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _billingAddressController = TextEditingController();

  // Chofer
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _licenseController = TextEditingController();

  UserRole _selectedRole = UserRole.company;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _businessNameController.dispose();
    _taxIdController.dispose();
    _billingAddressController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).register(
            RegisterPayload(
              email: _emailController.text,
              password: _passwordController.text,
              role: _selectedRole,
              phone: _phoneController.text,
              businessName: _businessNameController.text,
              taxId: _taxIdController.text,
              billingAddress: _billingAddressController.text,
              firstName: _firstNameController.text,
              lastName: _lastNameController.text,
              licenseNumber: _licenseController.text,
            ),
          );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Error inesperado al registrar cuenta');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta en TruckSee'),
        leading: IconButton(
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '¿Cómo vas a usar TruckSee?',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<UserRole>(
                        segments: const [
                          ButtonSegment(
                            value: UserRole.company,
                            icon: Icon(Icons.business_rounded),
                            label: Text('Soy Empresa'),
                          ),
                          ButtonSegment(
                            value: UserRole.driver,
                            icon: Icon(Icons.local_shipping_outlined),
                            label: Text('Soy Camionero'),
                          ),
                        ],
                        selected: {_selectedRole},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _selectedRole = selection.first;
                            _errorMessage = null;
                          });
                        },
                      ),
                      const SizedBox(height: 20),
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red.shade800),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_selectedRole == UserRole.company) ...[
                        TextFormField(
                          controller: _businessNameController,
                          decoration: const InputDecoration(
                            labelText: 'Razón social',
                            prefixIcon: Icon(Icons.apartment_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá la razón social'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _taxIdController,
                          decoration: const InputDecoration(
                            labelText: 'CUIT / Tax ID',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá el CUIT o Tax ID'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _billingAddressController,
                          decoration: const InputDecoration(
                            labelText: 'Dirección fiscal (opcional)',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                      ] else ...[
                        TextFormField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá tu nombre'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(
                            labelText: 'Apellido',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá tu apellido'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _licenseController,
                          decoration: const InputDecoration(
                            labelText: 'N° de Licencia profesional',
                            prefixIcon: Icon(Icons.credit_card_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá tu número de licencia'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono (opcional)',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Ingresá tu email';
                          }
                          if (!v.contains('@')) return 'Email inválido';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña (mín. 8 caracteres)',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) {
                          if (v == null || v.length < 8) {
                            return 'Usá al menos 8 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _selectedRole == UserRole.company
                                      ? 'Registrar Empresa'
                                      : 'Registrar Camionero',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
