import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/api_client.dart';

class CompanyScreen extends StatefulWidget {
  const CompanyScreen({super.key});
  @override
  State<CompanyScreen> createState() => _CompanyScreenState();
}
class _CompanyScreenState extends State<CompanyScreen> {
  final api = ApiClient();
  final fields = <String,String>{'nombre':'Nombre','nombre_comercial':'Nombre comercial','direccion':'Dirección','telefono':'Teléfono','correo':'Correo','sitio_web':'Sitio web'};
  final controllers = <String,TextEditingController>{};
  String? logo;
  bool busy = false;
  @override
  void initState(){super.initState(); for(final k in fields.keys){controllers[k]=TextEditingController();} run(load);}
  @override
  void dispose(){for(final c in controllers.values){c.dispose();} super.dispose();}
  Future<void> load() async {final r=await api.get('/empresa'); if(!mounted)return; final e=r['empresa'] as Map; for(final k in fields.keys){controllers[k]!.text=e[k]?.toString()??'';} logo=(e['logo_url']??e['logo_por_defecto_url'])?.toString();}
  Future<void> run(Future<void> Function() action) async {if(busy)return; setState(()=>busy=true); try{await action();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> reset(String path) async {final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('¿Confirmar eliminación?'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancelar')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirmar'))]));if(yes==true&&mounted)await run(()async{await api.delete(path);await load();});}
  // Reserve the lower part of the canvas for the server PDF header.
  Future<void> uploadPdfLogo(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 6 * 1024 * 1024) {
      throw Exception('La imagen supera 6 MB');
    }
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 400, allowUpscaling: false);
    try {
      final frame = await codec.getNextFrame();
      final source = frame.image;
      try {
        const canvasWidth = 400;
        const canvasHeight = 200;
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawColor(const ui.Color(0x00000000), ui.BlendMode.src);
        final fitted = applyBoxFit(BoxFit.contain,
            Size(source.width.toDouble(), source.height.toDouble()),
            const Size(180, 70));
        final destination = Alignment.center.inscribe(fitted.destination,
            const Rect.fromLTWH(110, 6, 180, 70));
        canvas.drawImageRect(source,
            Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
            destination, ui.Paint()..filterQuality = ui.FilterQuality.high);
        final picture = recorder.endRecording();
        try {
          final normalized = await picture.toImage(canvasWidth, canvasHeight);
          try {
            final png = await normalized.toByteData(format: ui.ImageByteFormat.png);
            if (png == null) throw Exception('No se pudo preparar el logo');
            await api.post('/empresa/logo', body: {
              'imagen_base64': base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes)),
            });
          } finally { normalized.dispose(); }
        } finally { picture.dispose(); }
      } finally { source.dispose(); }
    } finally { codec.dispose(); }
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Mi empresa')),body:ListView(padding:const EdgeInsets.all(16),children:[if(busy)const LinearProgressIndicator(),if(logo!=null&&logo!.startsWith('https://'))Image.network(logo!,height:100,errorBuilder:(_,__,___)=>const Icon(Icons.business,size:80)),TextButton(onPressed:busy?null:()=>run(()async{final image=await ImagePicker().pickImage(source:ImageSource.gallery);if(image==null)return;await uploadPdfLogo(image);
      if (logo != null) await NetworkImage(logo!).evict();
      await load();
      if (logo != null) await NetworkImage(logo!).evict();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logo actualizado. Comprueba el PDF de una factura nueva.')));}),child:const Text('Cambiar logo')),const Padding(padding:EdgeInsets.only(bottom:8),child:Text('El logo se reduce y deja espacio transparente debajo para el encabezado del PDF.')),TextButton(onPressed:busy?null:()=>reset('/empresa/logo'),child:const Text('Eliminar logo')),for(final entry in fields.entries)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:controllers[entry.key],enabled:!busy,decoration:InputDecoration(labelText:entry.value,border:const OutlineInputBorder()))),FilledButton(onPressed:busy?null:()=>run(()async{await api.put('/empresa',body:{for(final k in fields.keys)k:controllers[k]!.text.trim()});await load();}),child:const Text('Guardar cambios')),TextButton(onPressed:busy?null:()=>reset('/empresa'),child:const Text('Restablecer datos'))]));
}
