import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

const native = MethodChannel('secure_guard/native');
void main() => runApp(const SecureGuard());

class SecureGuard extends StatelessWidget {
  const SecureGuard({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'الحارس الذكي', locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff6750a4), brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xff10111a), cardColor: const Color(0xff1b1d2a)),
    home: const HomePage());
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState(); }
class _HomePageState extends State<HomePage> {
  List<Map<String,dynamic>> apps=[]; Set<String> selected={}; bool access=false, hasCredential=false, busy=true; String? lockPackage;
  @override void initState(){super.initState(); native.setMethodCallHandler((call) async { if(call.method=='lockRequested' && mounted){ setState(()=>lockPackage=call.arguments as String?); } }); _load();}
  Future<void> _load() async { try { final a=await native.invokeMethod<List>('getApps')??[]; final s=await native.invokeMethod<List>('getProtectedApps')??[]; access=await native.invokeMethod<bool>('isAccessibilityEnabled')??false; hasCredential=await native.invokeMethod<bool>('hasCredential')??false; lockPackage=await native.invokeMethod<String>('getPendingLock'); apps=a.map((e)=>Map<String,dynamic>.from(e as Map)).toList(); selected=s.cast<String>().toSet(); } catch(e){_toast('تعذر تحميل التطبيقات: $e');} if(mounted)setState(()=>busy=false); }
  void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<void> _saveApps() async { await native.invokeMethod('setProtectedApps', selected.toList()); _toast('تم حفظ التطبيقات المحمية'); }
  Future<void> _setCredential(String type,String value) async { if(value.trim().length<4){_toast('يجب أن يتكون الرمز من 4 خانات على الأقل');return;} await native.invokeMethod('setCredential',{'type':type,'value':value}); setState(()=>hasCredential=true); _toast('تم إعداد وسيلة القفل'); }
  Future<void> _unlock(String type,String value) async { if(type=='biometric'){await native.invokeMethod('clearPendingLock');if(mounted)setState(()=>lockPackage=null);return;} final ok=await native.invokeMethod<bool>('verifyCredential',{'type':type,'value':value})??false; if(ok){await native.invokeMethod('clearPendingLock');setState(()=>lockPackage=null);_toast('تم فتح التطبيق');}else{_toast('رمز غير صحيح');} }
  @override Widget build(BuildContext context){ if(busy)return const Scaffold(body:Center(child:CircularProgressIndicator())); if(lockPackage!=null)return LockScreen(packageName:lockPackage!,onUnlock:_unlock);
    return Scaffold(appBar:AppBar(title:const Text('الحارس الذكي'),centerTitle:true,actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
      Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(borderRadius:BorderRadius.circular(22),gradient:const LinearGradient(colors:[Color(0xff403078),Color(0xff202944)])),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.shield_moon,size:38),SizedBox(height:10),Text('خصوصيتك أولاً',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),Text('احمِ تطبيقاتك واختر طريقة القفل المناسبة لك') ])),
      const SizedBox(height:18), _section('إعدادات الحماية'),
      _tile(Icons.password,'رمز PIN','أرقام فقط',()=>_credentialDialog('pin','رمز PIN',false)),
      _tile(Icons.abc,'كلمة مرور','حروف وأرقام',()=>_credentialDialog('password','كلمة المرور',true)),
      _tile(Icons.gesture,'نمط من 12 نقطة','شبكة 3 × 4',()=>_patternDialog()),
      _tile(Icons.fingerprint,'البصمة','استخدم بصمة الجهاز لفتح القفل',()async{try{final ok=await native.invokeMethod<bool>('biometric');if(ok==true)_toast('تم التحقق من البصمة');}catch(e){_toast('تعذر استخدام البصمة: $e');}}),
      _tile(Icons.phonelink_lock,'قفل شاشة الهاتف','قفل الشاشة فوراً',()async{try{await native.invokeMethod('lockDevice');}catch(e){_toast('فعّل صلاحية مسؤول الجهاز أولاً');}}),
      const SizedBox(height:10),_section('قفل التطبيقات'),
      Card(child:ListTile(leading:const Icon(Icons.accessibility_new),title:const Text('تفعيل خدمة مراقبة التطبيقات'),subtitle:Text(access?'الخدمة مفعّلة':'مطلوب تفعيلها من إعدادات إمكانية الوصول'),trailing:const Icon(Icons.open_in_new),onTap:()async{await native.invokeMethod('openAccessibilitySettings');})),
      const SizedBox(height:8),Text('اختر التطبيقات التي تريد حمايتها:',style:Theme.of(context).textTheme.titleMedium),
      ...apps.map((a)=>CheckboxListTile(value:selected.contains(a['package']),onChanged:(v){setState((){v==true?selected.add(a['package']):selected.remove(a['package']);});},secondary:const Icon(Icons.apps),title:Text(a['label']??a['package']),subtitle:Text(a['package'],style:const TextStyle(fontSize:11)),dense:true)),
      FilledButton.icon(onPressed:_saveApps,icon:const Icon(Icons.save),label:const Text('حفظ التطبيقات المحددة')),
      if(!hasCredential)const Padding(padding:EdgeInsets.only(top:12),child:Text('تنبيه: أعدّ رمز PIN أو كلمة مرور أو نمطاً قبل تفعيل حماية التطبيقات.',style:TextStyle(color:Colors.orangeAccent)))
    ])); }
  Widget _section(String t)=>Padding(padding:const EdgeInsets.only(bottom:8,top:8),child:Text(t,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:Color(0xffc7b7ff))));
  Widget _tile(IconData i,String t,String sub,VoidCallback f)=>Card(child:ListTile(leading:Icon(i,color:const Color(0xffc7b7ff)),title:Text(t),subtitle:Text(sub),trailing:const Icon(Icons.chevron_right),onTap:f));
  Future<void> _credentialDialog(String type,String title,bool text)async{final c=TextEditingController();await showDialog(context:context,builder:(_)=>AlertDialog(title:Text('إعداد $title'),content:TextField(controller:c,obscureText:true,keyboardType:text?TextInputType.text:TextInputType.number,decoration:InputDecoration(hintText:text?'أدخل حروفاً وأرقاماً':'أدخل 4 أرقام على الأقل')),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),FilledButton(onPressed:(){Navigator.pop(context);_setCredential(type,c.text);},child:const Text('حفظ'))]));c.dispose();}
  Future<void> _patternDialog()async{String value='';await showDialog(context:context,builder:(_)=>AlertDialog(title:const Text('ارسم نمطاً من 12 نقطة'),content:SizedBox(width:280,height:340,child:PatternGrid(onChanged:(v)=>value=v)),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('إلغاء')),FilledButton(onPressed:(){Navigator.pop(context);_setCredential('pattern',value);},child:const Text('حفظ النمط'))]));}
}

class LockScreen extends StatefulWidget {final String packageName;final Future<void> Function(String,String) onUnlock;const LockScreen({super.key,required this.packageName,required this.onUnlock});@override State<LockScreen> createState()=>_LockScreenState();}
class _LockScreenState extends State<LockScreen>{final c=TextEditingController();String type='pin';@override void initState(){super.initState();_get();}Future<void> _get()async{type=await native.invokeMethod<String>('getCredentialType')??'pin';if(mounted)setState((){});} @override Widget build(BuildContext context)=>Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.lock,size:64,color:Color(0xffc7b7ff)),const SizedBox(height:18),const Text('التطبيق محمي',style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)),Text(widget.packageName,style:const TextStyle(color:Colors.white54)),const SizedBox(height:24),if(type=='pattern')SizedBox(height:300,child:PatternGrid(onChanged:(v)=>c.text=v))else TextField(controller:c,obscureText:true,keyboardType:type=='pin'?TextInputType.number:TextInputType.text,decoration:const InputDecoration(labelText:'أدخل رمز القفل',border:OutlineInputBorder())),const SizedBox(height:18),FilledButton(onPressed:()=>widget.onUnlock(type,c.text),child:const Text('فتح التطبيق')),TextButton.icon(onPressed:()async{try{final ok=await native.invokeMethod<bool>('biometric');if(ok==true)await widget.onUnlock('biometric','');}catch(e){}},icon:const Icon(Icons.fingerprint),label:const Text('استخدام البصمة'))]))));}

class PatternGrid extends StatefulWidget{final ValueChanged<String> onChanged;const PatternGrid({super.key,required this.onChanged});@override State<PatternGrid> createState()=>_PatternGridState();}
class _PatternGridState extends State<PatternGrid>{final Set<int> chosen={};Offset? point;int _hit(Offset p,Size s){final w=s.width/3,h=s.height/4;for(int i=0;i<12;i++){final x=(i%3+.5)*w,y=(i~/3+.5)*h;if((p-Offset(x,y)).distance< w*.38)return i;}return -1;}void _add(Offset p,Size s){final i=_hit(p,s);if(i>=0&&!chosen.contains(i)){setState(()=>chosen.add(i));widget.onChanged(chosen.join(','));}}@override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,box){final size=Size(box.maxWidth,box.maxHeight);return GestureDetector(onPanStart:(d){chosen.clear();_add(d.localPosition,size);},onPanUpdate:(d)=>_add(d.localPosition,size),onPanEnd:(_){setState((){});},child:CustomPaint(size:size,painter:_PatternPainter(chosen)));});}
class _PatternPainter extends CustomPainter{final Set<int> chosen;_PatternPainter(this.chosen);@override void paint(Canvas c,Size s){final p=Paint()..color=const Color(0xffc7b7ff)..strokeWidth=3..style=PaintingStyle.stroke;final w=s.width/3,h=s.height/4;final pts=List.generate(12,(i)=>Offset((i%3+.5)*w,(i~/3+.5)*h));final line=Path();for(final i in chosen){if(line.getBounds().isEmpty)line.moveTo(pts[i].dx,pts[i].dy);else line.lineTo(pts[i].dx,pts[i].dy);}c.drawPath(line,p);for(int i=0;i<12;i++){final q=Paint()..color=chosen.contains(i)?const Color(0xffc7b7ff):Colors.white54;c.drawCircle(pts[i],chosen.contains(i)?11:8,q);}}@override bool shouldRepaint(covariant _PatternPainter old)=>old.chosen!=chosen;}
