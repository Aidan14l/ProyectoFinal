import '../../theme_preference.dart';
import 'company_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/camera_service.dart';
import '../../core/services/storage_service.dart';
import '../../config/app_config.dart';
import '../auth/change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final StorageService _storageService = StorageService();
  final TextEditingController _matriculaController = TextEditingController();

  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _loadMatricula();
  }

  @override
  void dispose() {
    _matriculaController.dispose();
    super.dispose();
  }

  Future<void> _loadMatricula() async {
    final mat = await _storageService.getMatricula();
    _matriculaController.text = AppConfig.captainMatricula;
  }

  void _saveMatricula() async {
    final mat = _matriculaController.text.trim();
    if (mat.isEmpty) return;

    if (mat == '99999999') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ADVERTENCIA: Está prohibido usar la matrícula demo 99999999 para evaluaciones.'),
        ),
      );
      return;
    }

    await _storageService.saveMatricula(mat);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Matrícula guardada correctamente.'), backgroundColor: Colors.green),
    );
  }

  void _pickProfileImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Tomar Foto con Cámara'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Seleccionar de Galería'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    );

    if (!mounted || _uploading) return;
    if (source != null) {
      final img = source == ImageSource.camera
          ? await CameraService.takePhoto()
          : await CameraService.pickImageFromGallery();

      if (img != null) {
        if (!mounted) return;
        setState(() => _uploading = true);
        try {
          await context.read<AuthProvider>().updateProfileImage(img.path);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto guardada')));
        } catch (e) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        } finally {
          if (mounted) setState(() => _uploading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: PopupMenuButton<ThemeMode>(icon: const Icon(Icons.brightness_6), tooltip: "Tema", onSelected: saveTheme, itemBuilder: (_) => const [PopupMenuItem(value:ThemeMode.system,child:Text("Automático")),PopupMenuItem(value:ThemeMode.light,child:Text("Claro")),PopupMenuItem(value:ThemeMode.dark,child:Text("Oscuro"))]),
        title: const Text('Perfil de Usuario y Configuración'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Foto de Perfil
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundColor: Colors.blueAccent.shade100,
                    
                    child: ClipOval(child: user?.profileImage?.startsWith('https://') == true
                        ? Image.network(user!.profileImage!, width: 110, height: 110, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 55))
                        : Text(user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'U',
                            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold))),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      backgroundColor: Colors.blueAccent,
                      radius: 18,
                      child: IconButton(
                        icon: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                        onPressed: _uploading ? null : _pickProfileImage,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Text(
              user?.name ?? 'Usuario Capitan',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              user?.email ?? 'correo@ejemplo.com',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Configuración Matrícula del Capitán
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Matrícula del Capitán (Configuración de API):',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _matriculaController,
                            readOnly: true,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Matrícula',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: null,
                          child: const Text('GUARDAR'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Nota: Esta matrícula se envía en el header Authorization antes del login.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            ListTile(leading: const Icon(Icons.business), title: const Text('Mi empresa'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompanyScreen()))),
            // Opciones de cuenta
            Card(
              elevation: 2,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_reset, color: Colors.blueAccent),
                    title: const Text('Cambiar Contraseña'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.redAccent),
                    title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Cerrar Sesión'),
                          content: const Text('¿Está seguro de que desea salir?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('CANCELAR'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('SALIR', style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        authProvider.logout();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
