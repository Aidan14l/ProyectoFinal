import 'package:flutter/material.dart';

import '../../models/client_model.dart';
import '../../services/client_service.dart';

class ClientFormScreen extends StatefulWidget {
  final ClientModel? client;

  const ClientFormScreen({super.key, this.client});

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ClientService _clientService = ClientService();

  late final TextEditingController _rncController;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  bool _isConsultingRnc = false;
  bool _isSaving = false;

  bool get _isBusy => _isConsultingRnc || _isSaving;

  @override
  void initState() {
    super.initState();

    _rncController = TextEditingController(text: widget.client?.rnc ?? '');

    _nameController = TextEditingController(text: widget.client?.name ?? '');

    _emailController = TextEditingController(text: widget.client?.email ?? '');

    _phoneController = TextEditingController(text: widget.client?.phone ?? '');

    _addressController = TextEditingController(
      text: widget.client?.address ?? '',
    );
  }

  @override
  void dispose() {
    _rncController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();

    super.dispose();
  }

  String _cleanRnc(String value) {
    return value.replaceAll(RegExp(r'[\s-]'), '');
  }

  String? _validateRnc(String? value) {
    final rnc = _cleanRnc(value ?? '');

    if (rnc.isEmpty) {
      return 'Ingrese el RNC o Cédula';
    }

    if (!RegExp(r'^(\d{9}|\d{11})$').hasMatch(rnc)) {
      return 'Debe contener 9 u 11 dígitos';
    }

    return null;
  }

  void _showMessage(String message, {Color? color}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  /// Consultar RNC en la DGII.
  Future<void> _consultRnc() async {
    if (_isBusy) return;

    final rnc = _cleanRnc(_rncController.text);
    final validation = _validateRnc(rnc);

    if (validation != null) {
      _showMessage(validation);
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isConsultingRnc = true);

    try {
      final result = await _clientService.consultRncDgii(rnc);

      if (!mounted) return;

      if (result == null) {
        _showMessage('Contribuyente no encontrado');
        return;
      }

      final nombre = result['nombre']?.toString().trim() ?? '';

      if (nombre.isEmpty) {
        _showMessage('La DGII no devolvió el nombre del contribuyente');
        return;
      }

      _rncController.text = result['rnc']?.toString() ?? rnc;

      _nameController.text = nombre;

      _showMessage('RNC encontrado: $nombre', color: Colors.green);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error al consultar RNC: $e', color: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isConsultingRnc = false);
      }
    }
  }

  /// Crear o actualizar cliente.
  Future<void> _save() async {
    if (_isBusy) return;

    if (!_formKey.currentState!.validate()) return;

    final isEditing = widget.client != null;
    final clientId = widget.client?.id;

    if (isEditing && (clientId == null || clientId.isEmpty)) {
      _showMessage('El cliente no tiene un ID válido', color: Colors.red);
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isSaving = true);

    final clientData = ClientModel(
      id: clientId,
      rnc: _cleanRnc(_rncController.text),
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
    );

    try {
      if (isEditing) {
        await _clientService.updateClient(clientId!, clientData);
      } else {
        await _clientService.createClient(clientData);
      }

      if (!mounted) return;

      _showMessage(
        isEditing ? 'Cliente actualizado' : 'Cliente creado',
        color: Colors.green,
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error al guardar: $e', color: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.client != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Cliente' : 'Nuevo Cliente'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rncController,
                      enabled: !_isBusy,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'RNC / Cédula',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateRnc,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isBusy ? null : _consultRnc,
                    icon: _isConsultingRnc
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search),
                    label: const Text('DGII'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _nameController,
                enabled: !_isBusy,
                decoration: const InputDecoration(
                  labelText: 'Nombre / Razón Social',
                  prefixIcon: Icon(Icons.business_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingrese el nombre del cliente';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _emailController,
                enabled: !_isBusy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo Electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';

                  if (email.isNotEmpty &&
                      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Ingrese un correo válido';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _phoneController,
                enabled: !_isBusy,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Teléfono',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _addressController,
                enabled: !_isBusy,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Dirección',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _isBusy ? null : _save,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isEditing ? 'GUARDAR CAMBIOS' : 'CREAR CLIENTE',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
