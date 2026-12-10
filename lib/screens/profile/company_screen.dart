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
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Mi empresa')),body:ListView(padding:const EdgeInsets.all(16),children:[if(busy)const LinearProgressIndicator(),if(logo!=null&&logo!.startsWith('https://'))Image.network(logo!,height:100,errorBuilder:(_,__,___)=>const Icon(Icons.business,size:80)),TextButton(onPressed:busy?null:()=>run(()async{final image=await ImagePicker().pickImage(source:ImageSource.gallery);if(image==null)return;await api.uploadImage('/empresa/logo',image.path,'logo');await load();}),child:const Text('Cambiar logo')),TextButton(onPressed:busy?null:()=>reset('/empresa/logo'),child:const Text('Eliminar logo')),for(final entry in fields.entries)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:controllers[entry.key],enabled:!busy,decoration:InputDecoration(labelText:entry.value,border:const OutlineInputBorder()))),FilledButton(onPressed:busy?null:()=>run(()async{await api.put('/empresa',body:{for(final k in fields.keys)k:controllers[k]!.text.trim()});await load();}),child:const Text('Guardar cambios')),TextButton(onPressed:busy?null:()=>reset('/empresa'),child:const Text('Restablecer datos'))]));
}
