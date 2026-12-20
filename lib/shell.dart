import 'package:flutter/material.dart';
import 'controller.dart';
import 'dashboard_pages.dart';
import 'models.dart';
import 'settings_pages.dart';
import 'theme.dart';
import 'widgets.dart';

class SiplyShell extends StatefulWidget{
  final SiplyController controller;
  const SiplyShell({super.key,required this.controller});
  @override State<SiplyShell> createState()=>_SiplyShellState();
}
class _SiplyShellState extends State<SiplyShell>{
  int tab=0;
  bool previewSent=false;
  final List<({String name,WidgetBuilder builder})> stack=[];
  SiplyController get c=>widget.controller;
  void open(String name,WidgetBuilder builder){
    if(stack.isNotEmpty&&stack.last.name==name)return;
    setState(()=>stack.add((name:name,builder:builder)));
  }
  void back(){if(stack.isNotEmpty)setState(()=>stack.removeLast());}
  void select(int index)=>setState((){tab=index;stack.clear();});
  void edit(WaterEntry? e)=>open(e==null?'Add water':'Edit intake',(_)=>EntryEditor(c:c,entry:e,done:back));
  void settings()=>open('Settings',(_)=>SettingsPage(c:c,open:open,back:back));
  void fasting()=>open('Fasting settings',(_)=>FastingPage(c:c,done:back));
  void reminders()=>open('Reminders',(_)=>ReminderPage(c:c,done:back));
  void notifications()=>open('Notifications',(_)=>NotificationsPage(c:c,reminders:reminders,previewSent:previewSent,sendPreview:(){setState(()=>previewSent=true);toast(context,'In-app reminder preview added.');}));
  List<String> get labels=>switch(c.profile.language){
    'ms'=>['Utama','Sejarah','Rekod','Lokasi','Profil'],
    'zh'=>['首页','记录','连续','地点','我的'],
    _=>['Home','History','Streaks','Locator','Profile'],
  };
  @override Widget build(BuildContext context){
    final p=c.profile,season=p.inRamadan(c.now);
    final icons=[Icons.home_outlined,Icons.calendar_month_outlined,Icons.emoji_events_outlined,Icons.location_on_outlined,Icons.person_outline_rounded];
    final active=[Icons.home_rounded,Icons.calendar_month_rounded,Icons.emoji_events_rounded,Icons.location_on_rounded,Icons.person_rounded];
    return WillPopScope(
      onWillPop:()async{if(stack.isNotEmpty){back();return false;}return true;},
      child:Scaffold(
        appBar:AppBar(automaticallyImplyLeading:false,
          titleSpacing:stack.isNotEmpty?4:16,
          leading:stack.isNotEmpty?IconButton(onPressed:back,icon:const Icon(Icons.arrow_back_rounded),tooltip:'Back'):null,
          title:season?Row(mainAxisSize:MainAxisSize.min,children:[
            Flexible(child:Text('Ramadan',overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w700))),
            Transform.scale(scale:.8,child:Switch(value:p.ramadan,onChanged:(v)async{p.ramadan=v;await c.save();})),
          ]):null,
          actions:[
            IconButton.filledTonal(style:IconButton.styleFrom(backgroundColor:SiplyColors.lavenderLight.withOpacity(.78),foregroundColor:SiplyColors.primaryDark),onPressed:notifications,tooltip:'Notifications',icon:const Icon(Icons.notifications_none_rounded)),
            const SizedBox(width:5),IconButton.filledTonal(style:IconButton.styleFrom(backgroundColor:SiplyColors.lavenderLight.withOpacity(.78),foregroundColor:SiplyColors.primaryDark),onPressed:settings,tooltip:'Settings',icon:const Icon(Icons.settings_outlined)),const SizedBox(width:12),
          ],
        ),
        body:SafeArea(top:false,bottom:false,child:IndexedStack(
          index:stack.length,children:[
            IndexedStack(index:tab,children:[
              HomePage(c:c,edit:edit,history:()=>select(1),fastingSettings:fasting),
              HistoryPage(c:c,edit:edit),
              StreaksPage(c:c),
              LocatorPage(active:tab==3&&stack.isEmpty,showStation:(s)=>open(s.title,(_)=>StationPage(station:s))),
              ProfilePage(c:c,history:()=>select(1)),
            ]),
            for(int i=0;i<stack.length;i++) KeyedSubtree(
              key:ValueKey('$i:${stack[i].name}'),child:Builder(builder:stack[i].builder),
            ),
          ],
        )),
        bottomNavigationBar:SafeArea(
          top:false,
          minimum:const EdgeInsets.fromLTRB(10,5,10,8),
          child:Center(heightFactor:1,child:ConstrainedBox(
            constraints:const BoxConstraints(maxWidth:580),
            child:Surface(
              blur:true,radius:25,padding:EdgeInsets.zero,
              child:NavigationBar(
                backgroundColor:Colors.transparent,
                selectedIndex:tab,onDestinationSelected:select,
                animationDuration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:250),
                destinations:List.generate(5,(i)=>NavigationDestination(
                  icon:Icon(icons[i],color:SiplyColors.muted),
                  selectedIcon:Icon(active[i],color:SiplyColors.primaryDark),
                  label:labels[i],
                )),
              ),
            ),
          )),
        ),
      ),
    );
  }
}
