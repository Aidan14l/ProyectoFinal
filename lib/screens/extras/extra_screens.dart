import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/network/api_client.dart';
import '../../core/services/location_service.dart';
import '../../services/product_service.dart';
import '../../models/product_model.dart';

class PdfScreen extends StatefulWidget {
  final Uint8List bytes;
  const PdfScreen({super.key, required this.bytes});
  @override State<PdfScreen> createState() => _PdfScreenState();
}
class _PdfScreenState extends State<PdfScreen> {
  late final Future<File> file = _write();
  Future<File> _write() async { final dir = await Directory.systemTemp.createTemp('pdf_'); return File('${dir.path}/documento.pdf').writeAsBytes(widget.bytes); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('PDF'), actions: [IconButton(icon: const Icon(Icons.share), onPressed: () async { final f = await file; await Share.shareXFiles([XFile(f.path, mimeType:'application/pdf')]); })]), body: FutureBuilder<File>(future:file,builder:(context,snapshot) { if(snapshot.hasError) return Center(child:Text('${snapshot.error}')); if(!snapshot.hasData) return const Center(child:CircularProgressIndicator()); return PDFView(filePath:snapshot.data!.path, fitPolicy: FitPolicy.BOTH, autoSpacing: true, pageFling: true); }));
}

class DraftsScreen extends StatefulWidget {
  const DraftsScreen({super.key});
  @override State<DraftsScreen> createState()=>_DraftsScreenState();
}
class _DraftsScreenState extends State<DraftsScreen> {
  final api=ApiClient();
  late Future<dynamic> data;
  int page=1;
  @override void initState(){super.initState(); reload();}
  void reload(){data=api.get('/borradores',queryParameters:{'pagina':'$page','por_pagina':'20'});}
  Future<void> act(Future<void> Function() action) async {try{await action(); if(mounted)setState(reload);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Borradores'),actions:[IconButton(icon:const Icon(Icons.refresh),onPressed:()=>setState(reload))]),floatingActionButton:FloatingActionButton(onPressed:()=>act(()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>const DraftForm()));}),child:const Icon(Icons.add)),body:FutureBuilder<dynamic>(future:data,builder:(context,s){if(s.hasError)return Center(child:Text('${s.error}'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final rows=(s.data['borradores'] as List? ?? []);return Column(children:[Expanded(child:ListView(children:[for(final d in rows) ListTile(title:Text('${d['nombre']??'Borrador'}'),subtitle:Text('Tipo ${d['tipo_ecf']}'),onTap:()=>act(()async{final r=await api.get('/borradores/${d['id']}');if(!mounted)return;await Navigator.push(context,MaterialPageRoute(builder:(_)=>DraftForm(initial:Map<String,dynamic>.from(r['borrador']??r))));}),trailing:PopupMenuButton<String>(onSelected:(v)=>act(()async{final path='/borradores/${d['id']}';if(v=='pdf'){final bytes=await api.getPdf('$path/pdf');if(mounted)await Navigator.push(context,MaterialPageRoute(builder:(_)=>PdfScreen(bytes:bytes)));}else if(v=='delete'){if(await confirm(context,'Eliminar borrador'))await api.delete(path);}else if(v=='emit'){if(!await confirm(context,'Emitir factura real en TesteCF'))return;final p=await LocationService.getCurrentLocation();if(p==null)throw Exception('GPS no disponible');await api.put(path,body:{'latitud':p.latitude,'longitud':p.longitude});final result=await api.post('$path/emitir');if(mounted)await showEmissionSummary(context, result);}}),itemBuilder:(_)=>const [PopupMenuItem(value:'pdf',child:Text('PDF proforma')),PopupMenuItem(value:'emit',child:Text('Emitir')),PopupMenuItem(value:'delete',child:Text('Eliminar'))]))])),Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(onPressed:page>1?()=>setState((){page--;reload();}):null,icon:const Icon(Icons.chevron_left)),Text('Página $page'),IconButton(onPressed:rows.length==20?()=>setState((){page++;reload();}):null,icon:const Icon(Icons.chevron_right))])]);}));
}
Future<bool> confirm(BuildContext context,String text) async => await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirmar'))]))??false;

class DraftForm extends StatefulWidget {
  final Map<String,dynamic>? initial;
  const DraftForm({super.key,this.initial});
  @override State<DraftForm> createState()=>_DraftFormState();
}
class _DraftFormState extends State<DraftForm>{
  final api=ApiClient(); final name=TextEditingController(),rnc=TextEditingController(),receiver=TextEditingController(); final List<Map<String,dynamic>> items=[]; String type='32'; bool busy=false;
  @override void initState(){super.initState();final d=widget.initial??{};name.text='${d['nombre']??''}';rnc.text='${d['rnc_receptor']??''}';receiver.text='${d['razon_social_receptor']??''}';type='${d['tipo_ecf']??32}';items.addAll((d['items'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e)));}
  @override void dispose(){name.dispose();rnc.dispose();receiver.dispose();super.dispose();}
  Future<void> addCatalogItem() async {
    try {
      final products=await ProductService().getProducts();
      if(!mounted)return;
      final selected=await showDialog<ProductModel>(context:context,builder:(c)=>SimpleDialog(title:const Text('Producto o servicio'),children:[for(final p in products)SimpleDialogOption(onPressed:()=>Navigator.pop(c,p),child:Text('${p.name} · ${p.bienServicio==2?'Servicio':'Bien'}'))]));
      if(selected==null||!mounted)return;
      final item=await editItem(context,{'producto_id':selected.id,'descripcion':selected.name,'cantidad':1,'precio_unitario':selected.price,'tasa_itbis':selected.itbisPercent,'bien_servicio':selected.bienServicio});
      if(item!=null&&mounted)setState(()=>items.add(item));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}
  }

  Future<void> save()async{if(name.text.trim().isEmpty||items.isEmpty||(['31','44','45'].contains(type)&&(rnc.text.trim().isEmpty||receiver.text.trim().isEmpty))){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Indique nombre, ítems y receptor cuando corresponda')));return;}setState(()=>busy=true);try{final body={'nombre':name.text.trim(),'tipo_ecf':type,'rnc_receptor':rnc.text.trim(),'razon_social_receptor':receiver.text.trim(),'items':items.map((i)=> <String,dynamic>{...i,if(type=='44') 'tasa_itbis':0}).toList()};if(widget.initial==null){await api.post('/borradores',body:body);}else{await api.put('/borradores/${widget.initial!['id']}',body:body);}if(mounted)Navigator.pop(context);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Editar borrador')),body:ListView(padding:const EdgeInsets.all(16),children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Nombre')),DropdownButton<String>(value:['31','32','44','45'].contains(type)?type:'32',items:['31','32','44','45'].map((x)=>DropdownMenuItem(value:x,child:Text('Tipo $x'))).toList(),onChanged:busy?null:(v)=>setState(()=>type=v!)),TextField(controller:rnc,decoration:const InputDecoration(labelText:'RNC receptor')),TextField(controller:receiver,decoration:const InputDecoration(labelText:'Razón social')),for(int i=0;i<items.length;i++) ListTile(title:Text('${items[i]['descripcion']}'),subtitle:Text('${items[i]['cantidad']} × ${items[i]['precio_unitario']}'),onTap:busy?null:()async{final item=await editItem(context,items[i]);if(item!=null&&mounted)setState(()=>items[i]=item);},trailing:IconButton(onPressed:busy?null:()=>setState(()=>items.removeAt(i)),icon:const Icon(Icons.delete))),OutlinedButton(onPressed:busy?null:()async{final item=await editItem(context);if(item!=null&&mounted)setState(()=>items.add(item));},child:const Text('Agregar ítem')),OutlinedButton(onPressed:busy?null:addCatalogItem,child:const Text('Agregar desde catálogo')),FilledButton(onPressed:busy?null:save,child:Text(busy?'Guardando…':'Guardar borrador'))]));
}
Future<Map<String, dynamic>?> editItem(BuildContext context,
    [Map<String, dynamic>? initial]) {
  FocusScope.of(context).unfocus();
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _ItemDialog(initial: initial),
  );
}

class _ItemDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const _ItemDialog({this.initial});
  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final key = GlobalKey<FormState>();
  late String desc = '${widget.initial?['descripcion'] ?? ''}';
  late String qty = '${widget.initial?['cantidad'] ?? 1}';
  late String price = '${widget.initial?['precio_unitario'] ?? 0}';
  late int tax = double.tryParse('${widget.initial?['tasa_itbis'] ?? 18}')?.round() ?? 18;
  late int kind = int.tryParse('${widget.initial?['bien_servicio'] ?? 1}') ?? 1;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ítem'),
    content: Form(key: key, child: SingleChildScrollView(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(initialValue: desc, onChanged: (v) => desc = v,
          decoration: const InputDecoration(labelText: 'Descripción'),
          validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null),
        TextFormField(initialValue: qty, onChanged: (v) => qty = v,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Cantidad'),
          validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Cantidad inválida' : null),
        TextFormField(initialValue: price, onChanged: (v) => price = v,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Precio'),
          validator: (v) { final n = double.tryParse(v ?? ''); return n == null || !n.isFinite || n < 0 ? 'Precio inválido' : null; }),
        DropdownButton<int>(value: [0,16,18].contains(tax) ? tax : 18,
          items: [0,16,18].map((x) => DropdownMenuItem(value:x, child:Text('ITBIS $x%'))).toList(),
          onChanged: (v) => setState(() => tax = v!)),
        DropdownButton<int>(value: kind == 2 ? 2 : 1,
          items: const [DropdownMenuItem(value:1,child:Text('Bien')),DropdownMenuItem(value:2,child:Text('Servicio'))],
          onChanged: (v) => setState(() => kind = v!)),
      ],
    ))),
    actions: [
      TextButton(onPressed: () { FocusScope.of(context).unfocus(); Navigator.pop(context); }, child: const Text('Cancelar')),
      FilledButton(onPressed: () {
        if (!key.currentState!.validate()) return;
        FocusScope.of(context).unfocus();
        Navigator.pop(context, <String,dynamic>{...?widget.initial,
          'descripcion': desc.trim(), 'cantidad': int.parse(qty),
          'precio_unitario': double.parse(price), 'tasa_itbis': [0,16,18].contains(tax) ? tax : 18,
          'bien_servicio': kind == 2 ? 2 : 1});
      }, child: const Text('Guardar')),
    ],
  );
}


Future<void> showEmissionSummary(BuildContext context, dynamic response,
    {bool isNote = false, bool credit = true}) async {
  final root = response is Map ? response : const <String, dynamic>{};
  final nested = root[isNote ? 'nota' : 'factura'];
  final doc = nested is Map ? nested : root;
  final confirmed = root['ok'] == true ||
      (root['ok'] != false && doc['ncf'] != null);
  final state = '${doc['estado_dgii'] ?? ''}';
  final stateLabel = const {
    'enviado': 'Enviado · pendiente de aceptación',
    'aceptado': 'Aceptado',
    'aceptado_obs': 'Aceptado con observaciones',
    'rechazado': 'Rechazado',
  }[state] ?? (state.isEmpty ? 'Por consultar' : state);
  final kind = isNote ? (credit ? 'Nota de crédito' : 'Nota de débito') : 'Factura';
  final total = double.tryParse('${doc['total'] ?? ''}');
  final tax = double.tryParse('${doc['total_itbis'] ?? ''}');
  final reference = doc['referencia'];
  await showDialog<void>(context: context, builder: (c) {
    final colors = Theme.of(c).colorScheme;
    return AlertDialog(
      icon: Icon(confirmed && state != 'rechazado'
          ? Icons.check_circle_outline : Icons.info_outline,
          color: confirmed && state != 'rechazado' ? colors.primary : colors.error,
          size: 40),
      title: Text(confirmed ? '$kind emitida' : 'Emisión por verificar'),
      content: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (doc['ncf'] != null) Text('e-NCF: ${doc['ncf']}'),
          if (reference is Map && reference['ncf'] != null)
            Text('Factura original: ${reference['ncf']}'),
          if (reference is Map && reference['codigo_nombre'] != null)
            Text('Concepto: ${reference['codigo_nombre']}'),
          const SizedBox(height: 12),
          if (tax != null) Text('ITBIS: RD\$ ${tax.toStringAsFixed(2)}'),
          if (total != null) Text('Total: RD\$ ${total.toStringAsFixed(2)}',
              style: Theme.of(c).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text('Estado DGII: $stateLabel'),
          const SizedBox(height: 8),
          Text(confirmed
              ? 'Consulta el comprobante y su PDF en Mis facturas.'
              : 'Revisa Mis facturas antes de intentar emitir nuevamente.'),
        ],
      )),
      actions: [FilledButton(onPressed: () => Navigator.pop(c),
          child: const Text('Entendido'))],
    );
  });
}

class NoteScreen extends StatefulWidget {
  final String id;
  final bool credit;
  final String invoiceType;
  const NoteScreen({super.key, required this.id, required this.credit, required this.invoiceType});
  static bool supportsInvoiceType(String type) => const ['31', '32', '44', '45'].contains(type.trim());
  @override State<NoteScreen> createState() => _NoteScreenState();
}
class _NoteScreenState extends State<NoteScreen> {
  final reason = TextEditingController();
  final items = <Map<String,dynamic>>[];
  int code = 3;
  bool busy = false;
  @override void dispose() { reason.dispose(); super.dispose(); }
  void message(String text) {
    if (!mounted) return;
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: colors.errorContainer,
      content: Text(text, style: TextStyle(color: colors.onErrorContainer)),
    ));
  }
  Future<void> submit() async {
    if (busy) return;
    if (!NoteScreen.supportsInvoiceType(widget.invoiceType)) {
      message('Solo se permiten notas sobre facturas 31, 32, 44 o 45.');
      return;
    }
    final motive = reason.text.trim();
    if (motive.isEmpty) { message('Ingrese el motivo de la nota'); return; }
    if (code != 1 && items.isEmpty) { message('Agregue al menos un ítem'); return; }
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    bool issued = false;
    try {
      if (!await confirm(context, 'Emitir nota real en TesteCF') || !mounted) return;
      final p = await LocationService.getCurrentLocation();
      if (!mounted) return;
      if (p == null) throw Exception('GPS no disponible');
      final r = await ApiClient().post('/facturas/${widget.id}/nota-${widget.credit ? 'credito' : 'debito'}', body: {
        'motivo': motive, 'codigo_modificacion': code,
        'latitud': p.latitude, 'longitud': p.longitude,
        if (code != 1) 'items': items.map((i) => <String, dynamic>{...i, if (code == 2) 'precio_unitario': 0, if (widget.invoiceType == '44') 'tasa_itbis': 0}).toList(),
      });
      issued = true;
      if (!mounted) return;
      await showEmissionSummary(context, r, isNote: true, credit: widget.credit);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      message(issued ? 'Nota emitida. Revise Mis facturas antes de repetir.' : 'No se pudo confirmar la emisión: $e. Revise Mis facturas antes de repetir.');
    } finally {
      if (mounted && !issued) setState(() => busy = false);
    }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.credit ? 'Nota de crédito' : 'Nota de débito')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      TextField(controller: reason, enabled: !busy, decoration: const InputDecoration(labelText: 'Motivo')),
      DropdownButton<int>(value: code, items: [
        if (widget.credit) const DropdownMenuItem(value:1,child:Text('Anulación total')),
        const DropdownMenuItem(value:2,child:Text('Corrección de texto')),
        const DropdownMenuItem(value:3,child:Text('Corrección de monto')),
      ], onChanged: busy ? null : (v) => setState(() => code = v!)),
      if (code != 1) ...[
        for (final i in items) ListTile(title:Text('${i['descripcion']}'), trailing: IconButton(icon:const Icon(Icons.delete),onPressed:busy?null:()=>setState(()=>items.remove(i)))),
        OutlinedButton(onPressed:busy?null:() async {
          final i = await editItem(context);
          if (i != null && mounted) setState(() => items.add(i));
        }, child:const Text('Agregar ítem')),
      ],
      FilledButton(onPressed:busy || !NoteScreen.supportsInvoiceType(widget.invoiceType) ? null : submit, child:Text(busy?'Emitiendo…':'Emitir nota')),
    ]),
  );
}

class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});
  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  late Future<dynamic> rates = ApiClient().get('/tasas');
  final amount = TextEditingController();
  String currency = 'USD';
  String? error;
  double? result;
  @override
  void dispose() { amount.dispose(); super.dispose(); }

  double? number(dynamic value) {
    final n = double.tryParse('$value');
    return n != null && n.isFinite && n > 0 ? n : null;
  }

  void convert(Map row) {
    final n = number(amount.text.trim().replaceAll(',', '.'));
    final rate = number(row['unidad_por_dop']);
    final converted = n == null || rate == null ? null : n * rate;
    FocusScope.of(context).unfocus();
    setState(() {
      result = converted != null && converted.isFinite ? converted : null;
      error = result == null ? 'Introduzca un monto válido y positivo.' : null;
    });
  }

  void reload() => setState(() {
    result = null; error = null;
    rates = ApiClient().get('/tasas');
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tasas de cambio'), actions: [
        IconButton(onPressed: reload, icon: const Icon(Icons.refresh), tooltip: 'Actualizar tasas'),
      ]),
      body: FutureBuilder<dynamic>(future: rates, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
            mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off, size: 40),
              const Text('No se pudieron cargar las tasas de cambio.', textAlign: TextAlign.center),
              OutlinedButton(onPressed: reload, child: const Text('Reintentar')),
            ],
          )));
        }
        final data = snapshot.data;
        final raw = data is Map ? data['tasas'] : null;
        final rows = <String, Map>{};
        if (raw is List) {
          for (final row in raw.whereType<Map>()) {
            final code = '${row['moneda'] ?? ''}'.trim();
            if (code.isNotEmpty && code != 'DOP' && number(row['unidad_por_dop']) != null && number(row['dop_por_unidad']) != null) {
              rows[code] = row;
            }
          }
        }
        if (rows.isEmpty) return const Center(child: Text('No hay tasas disponibles.'));
        final selected = rows.containsKey(currency) ? currency : rows.keys.first;
        final cached = ApiClient.cachedReads.value.contains('/tasas');
        final updated = data is Map ? DateTime.tryParse('${data['actualizado']}')?.toLocal() : null;
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (cached) Card(color: colors.secondaryContainer, child: ListTile(
            leading: Icon(Icons.cloud_off, color: colors.onSecondaryContainer),
            title: Text('Sin conexión: tasas guardadas', style: TextStyle(color: colors.onSecondaryContainer)),
            subtitle: Text('Los valores pueden estar desactualizados.', style: TextStyle(color: colors.onSecondaryContainer)),
          )),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Conversor de monedas', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Monto en pesos dominicanos', prefixText: 'RD\$ ', border: OutlineInputBorder()),
                onChanged: (_) => setState(() { result = null; error = null; })),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(value: selected, isExpanded: true,
                decoration: const InputDecoration(labelText: 'Convertir a', border: OutlineInputBorder()),
                items: rows.entries.map((e) => DropdownMenuItem(value: e.key, child: Text('${e.key} · ${e.value['nombre'] ?? e.key}', overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => setState(() { currency = v!; result = null; error = null; })),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: () => convert(rows[selected]!), icon: const Icon(Icons.currency_exchange), label: const Text('Convertir')),
              if (error != null) Text(error!, style: TextStyle(color: colors.error)),
              if (result != null) Container(margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Text('${result!.toStringAsFixed(2)} $selected', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: colors.onPrimaryContainer)),
                  Text('1 DOP = ${rows[selected]!['unidad_por_dop']} $selected', style: TextStyle(color: colors.onPrimaryContainer)),
                ])),
              const SizedBox(height: 8),
              const Text('Conversión informativa. No emite facturas.'),
            ],
          ))),
          const SizedBox(height: 20),
          Text('Tasas disponibles', style: Theme.of(context).textTheme.titleLarge),
          if (updated != null) Text('Actualizado: ${updated.toString().substring(0, 16)}'),
          const SizedBox(height: 4),
          const Text('Tasas referenciales; no son las tasas oficiales del Banco Central.'),
          const SizedBox(height: 8),
          for (final entry in rows.entries) Card(child: ListTile(
            leading: CircleAvatar(backgroundColor: colors.secondaryContainer, foregroundColor: colors.onSecondaryContainer, child: Text(entry.key, style: const TextStyle(fontSize: 12))),
            title: Text('${entry.value['nombre'] ?? entry.key}'),
            subtitle: Text('1 ${entry.key} = RD\$ ${number(entry.value['dop_por_unidad'])!.toStringAsFixed(4)}'),
            onTap: () => setState(() { currency = entry.key; result = null; error = null; }),
          )),
          if (data is Map && data['fuente'] != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Fuente: ${data['fuente']}', style: Theme.of(context).textTheme.bodySmall)),
        ]);
      }),
    );
  }
}

class SignatureScreen extends StatefulWidget{final String id;const SignatureScreen({super.key,required this.id});@override State<SignatureScreen> createState()=>_SignatureScreenState();}
class _SignatureScreenState extends State<SignatureScreen>{final points=<Offset?>[];bool busy=false;Future<void> save()async{if(points.whereType<Offset>().length<2)return;setState(()=>busy=true);try{final recorder=ui.PictureRecorder();final canvas=Canvas(recorder);canvas.drawColor(Colors.white,BlendMode.src);SignaturePainter(points).paint(canvas,const Size(300,220));final image=await recorder.endRecording().toImage(300,220);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);if(bytes==null)throw Exception('No se pudo crear firma');final dir=await Directory.systemTemp.createTemp('firma_');try{final file=await File('${dir.path}/firma.png').writeAsBytes(bytes.buffer.asUint8List());await ApiClient().uploadImage('/facturas/${widget.id}/adjuntos',file.path,'archivo',fields:{'categoria':'firma','descripcion':'Firma del cliente'});}finally{await dir.delete(recursive:true);}if(mounted)Navigator.pop(context,true);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}finally{if(mounted)setState(()=>busy=false);}}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Firma del cliente')),body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Dibuje la firma con autorización del cliente'),Container(color:Colors.white,width:300,height:220,child:GestureDetector(onPanStart:busy?null:(d)=>setState(()=>points.add(d.localPosition)),onPanUpdate:busy?null:(d)=>setState(()=>points.add(d.localPosition)),onPanEnd:busy?null:(_)=>setState(()=>points.add(null)),child:CustomPaint(painter:SignaturePainter(List.of(points))))),TextButton(onPressed:busy?null:()=>setState(points.clear),child:const Text('Limpiar')),FilledButton(onPressed:busy?null:save,child:const Text('Guardar firma'))])));}
class SignaturePainter extends CustomPainter{final List<Offset?> points;SignaturePainter(this.points);@override void paint(Canvas canvas,Size size){canvas.clipRect(Offset.zero&size);final p=Paint()..color=Colors.black..strokeWidth=2.5..strokeCap=StrokeCap.round;for(int i=1;i<points.length;i++){final a=points[i-1],b=points[i];if(a!=null&&b!=null)canvas.drawLine(a,b,p);}}@override bool shouldRepaint(covariant SignaturePainter oldDelegate)=>true;}
