import 'package:flutter/material.dart';
import 'controller.dart';
import 'entry_pages.dart';
import 'models.dart';
import 'theme.dart';
import 'localization.dart';
import 'widgets.dart';

typedef OpenPage = void Function(String name, WidgetBuilder builder);

void toast(BuildContext context,String message)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
Future<bool> confirmAction(BuildContext context,String title,String message,String action) async =>
  await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(title),content:Text(message),actions:[
    TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
    FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(action)),
  ]))??false;

class SettingsPage extends StatelessWidget {
  final SiplyController c;
  final OpenPage open;
  final VoidCallback back;
  const SettingsPage({super.key,required this.c,required this.open,required this.back});
  @override Widget build(BuildContext context){
    void go(String title,WidgetBuilder builder)=>open(title,builder);
    return PageBody(children:[
      const Heading('Settings'),
      ActionGroup(children:[
        ActionRow(embedded:true,icon:Icons.person_outline_rounded,title:'Personal information',onTap:()=>go('Personal information',(_)=>PersonalPage(c:c,done:back))),
        ActionRow(embedded:true,icon:Icons.manage_accounts_outlined,title:'Account management',onTap:()=>go('Account management',(_)=>AccountPage(c:c))),
      ]),
      ActionGroup(children:[
        ActionRow(embedded:true,icon:Icons.flag_outlined,title:'Hydration goal',onTap:()=>go('Hydration goal',(_)=>GoalPage(c:c,done:back))),
        ActionRow(embedded:true,icon:Icons.schedule_rounded,title:'Daily routine',onTap:()=>go('Daily routine',(_)=>RoutinePage(c:c,done:back))),
        ActionRow(embedded:true,icon:Icons.local_drink_outlined,title:'Cup design',onTap:()=>go('Cup design',(_)=>CupSettingsPage(c:c,open:open,done:back))),
        ActionRow(embedded:true,icon:Icons.notifications_active_outlined,title:'Reminder preferences',onTap:()=>go('Reminders',(_)=>ReminderPage(c:c,done:back))),
        ActionRow(embedded:true,icon:Icons.translate_rounded,title:'Language',onTap:()=>go('Language',(_)=>LanguagePage(c:c))),
        ActionRow(embedded:true,icon:Icons.nights_stay_outlined,title:'Fasting settings',onTap:()=>go('Fasting settings',(_)=>FastingPage(c:c,done:back))),
      ]),
      ActionGroup(children:[
        ActionRow(embedded:true,icon:Icons.shield_outlined,title:'Privacy and security',onTap:()=>go('Privacy and security',(_)=>PrivacyPage(c:c))),
        ActionRow(embedded:true,icon:Icons.workspace_premium_outlined,title:'Siply Premium',onTap:()=>go('Siply Premium',(_)=>PremiumPage(c:c))),
        ActionRow(embedded:true,icon:Icons.info_outline_rounded,title:'About Siply',onTap:()=>go('About Siply',(_)=>const AboutPage())),
      ]),
      ActionRow(icon:Icons.logout_rounded,title:'Log out',subtitle:c.guest?'Leave guest preview':null,onTap:()async{if(await confirmAction(context,'Log out?','Your local preview data remains on this device.','Log out'))await c.logout();}),
    ]);
  }
}

class PersonalPage extends StatefulWidget {
  final SiplyController c;final VoidCallback done;
  const PersonalPage({super.key,required this.c,required this.done});
  @override State<PersonalPage> createState()=>_PersonalPageState();
}
class _PersonalPageState extends State<PersonalPage> {
  late TextEditingController name,height,weight;
  late String gender,birth,exercise;
  @override void initState(){
    super.initState();final p=widget.c.profile;
    name=TextEditingController(text:p.name);height=TextEditingController(text:p.height);weight=TextEditingController(text:p.weight);
    gender=p.gender;birth=p.birth;exercise=p.exercise;
  }
  @override void dispose(){name.dispose();height.dispose();weight.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Personal information',subtitle:'Manage your private profile details.'),
    TextField(controller:name,decoration:const InputDecoration(labelText:'Name')),
    DropdownButtonFormField<String>(value:gender.isEmpty?null:gender,items:const ['Male','Female','Prefer not to say'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>gender=v??''),decoration:const InputDecoration(labelText:'Gender')),
    ActionRow(icon:Icons.cake_outlined,title:'Birth date',subtitle:birth.isEmpty?'Not provided':shortDate(DateTime.parse(birth)),onTap:()async{
      final now=DateTime.now();final d=await showDatePicker(context:context,firstDate:DateTime(1900),lastDate:now,initialDate:DateTime.tryParse(birth)??DateTime(now.year-20));
      if(d!=null&&mounted)setState(()=>birth=dayKey(d));
    }),
    if(birth.isNotEmpty)TextButton(onPressed:()=>setState(()=>birth=''),child:const Text('Remove birth date')),
    TextField(controller:height,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Height',suffixText:'cm')),
    TextField(controller:weight,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Weight',suffixText:'kg')),
    DropdownButtonFormField<String>(value:exercise.isEmpty?null:exercise,items:const ['Every day','4–6 days per week','1–3 days per week','Occasionally','Never'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>exercise=v??''),decoration:const InputDecoration(labelText:'Exercise frequency')),
    FilledButton(onPressed:()async{
      if(name.text.trim().isEmpty){toast(context,'Name cannot be empty.');return;}
      for(final field in [height,weight]){
        if(field.text.trim().isNotEmpty){final value=double.tryParse(field.text);if(value==null||!value.isFinite||value<=0){toast(context,'Enter a valid positive value.');return;}}
      }
      final p=widget.c.profile;p.name=name.text.trim();p.height=height.text.trim();p.weight=weight.text.trim();p.birth=birth;p.gender=gender;p.exercise=exercise;
      await widget.c.save();if(mounted){toast(context,'Profile saved.');widget.done();}
    },child:Text(tr(context,'Save changes'))),
  ]);
}

class AccountPage extends StatelessWidget{
  final SiplyController c;
  const AccountPage({super.key,required this.c});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Account management'),
    ActionRow(icon:Icons.mail_outline_rounded,title:'Email',subtitle:c.email.isEmpty?'Guest session':c.email,trailing:const Icon(Icons.info_outline_rounded,color:SiplyColors.muted)),
    ActionRow(icon:Icons.lock_outline_rounded,title:'Change password',onTap:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Authentication preview'),content:const Text('Password management requires your teammate’s Firebase integration. No passwords are stored in this app.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('OK'))]))),
    const EmptyState(icon:Icons.shield_outlined,title:'Frontend preview',subtitle:'Sign-in and registration create local preview profiles only. They are not secure user accounts.'),
    OutlinedButton.icon(onPressed:()async{if(await confirmAction(context,'Log out?','Leave this local preview?','Log out'))await c.logout();},icon:const Icon(Icons.logout_rounded),label:const Text('Log out')),
  ]);
}
class GoalPage extends StatefulWidget{
  final SiplyController c;final VoidCallback done;
  const GoalPage({super.key,required this.c,required this.done});
  @override State<GoalPage> createState()=>_GoalPageState();
}
class _GoalPageState extends State<GoalPage>{
  late final TextEditingController goal;String unit='mL';
  @override void initState(){super.initState();goal=TextEditingController(text:widget.c.profile.goal.toString());}
  @override void dispose(){goal.dispose();super.dispose();}
  void setUnit(String next){
    final n=double.tryParse(goal.text);
    if(n!=null&&n.isFinite){goal.text=next=='L'?(n/1000).toStringAsFixed(3):(n*1000).round().toString();}
    setState(()=>unit=next);
  }
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Hydration goal',subtitle:'Edit your daily tracking target.'),
    Surface(color:SiplyColors.blueLight,child:Column(children:[const Icon(Icons.water_drop_outlined,color:SiplyColors.primary,size:40),const SizedBox(height:8),Text('${number(widget.c.profile.goal)} mL',style:Theme.of(context).textTheme.headlineMedium),const Text('Current daily goal')])),
    SegmentedButton<String>(showSelectedIcon:false,segments:const [ButtonSegment(value:'mL',label:Text('mL')),ButtonSegment(value:'L',label:Text('L'))],selected:{unit},onSelectionChanged:(v){if(v.first!=unit)setUnit(v.first);}),
    TextField(controller:goal,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'Daily goal',suffixText:unit)),
    const EmptyState(icon:Icons.auto_awesome_outlined,title:'AI recommendation preview',subtitle:'Your team can connect Gemini later. For now, enter your own goal; Siply does not provide medical advice.'),
    FilledButton(onPressed:()async{
      final raw=double.tryParse(goal.text);
      if(raw==null||!raw.isFinite||raw<=0||raw*(unit=='L'?1000:1)>10000){toast(context,'Enter a valid positive goal.');return;}
      final ml=(raw*(unit=='L'?1000:1)).round();if(ml<=0){toast(context,'Enter a value of at least 1 mL.');return;}
      widget.c.profile.goal=ml;await widget.c.save();if(mounted){toast(context,'Hydration goal saved.');widget.done();}
    },child:Text(tr(context,'Save goal'))),
  ]);
}

class RoutinePage extends StatefulWidget{
  final SiplyController c;final VoidCallback done;
  const RoutinePage({super.key,required this.c,required this.done});
  @override State<RoutinePage> createState()=>_RoutinePageState();
}
class _RoutinePageState extends State<RoutinePage>{
  late int wake,sleep,breakfast,lunch,dinner;
  @override void initState(){super.initState();final p=widget.c.profile;wake=p.wake;sleep=p.sleep;breakfast=p.breakfast;lunch=p.lunch;dinner=p.dinner;}
  Widget time(String title,int val,ValueChanged<int> update)=>ActionRow(icon:Icons.schedule_rounded,title:title,subtitle:fmtTime(context,val),onTap:()async{final t=await chooseTime(context,val);if(t!=null&&mounted)setState(()=>update(t));});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Daily routine',subtitle:'Manage your tracking day and usual schedule.'),
    time('Wake-up time',wake,(x)=>wake=x),time('Sleep time',sleep,(x)=>sleep=x),
    Text('Meal times',style:Theme.of(context).textTheme.titleLarge),
    time('Breakfast',breakfast,(x)=>breakfast=x),time('Lunch',lunch,(x)=>lunch=x),time('Dinner',dinner,(x)=>dinner=x),
    const Text('Changing your wake-up time affects future tracking days, not the saved date of past records.'),
    FilledButton(onPressed:()async{
      if(wake==sleep){toast(context,'Wake and sleep times must differ.');return;}
      final p=widget.c.profile;p.wake=wake;p.sleep=sleep;p.breakfast=breakfast;p.lunch=lunch;p.dinner=dinner;
      p.reminderStart=wake;p.reminderEnd=sleep;await widget.c.save();if(mounted){toast(context,'Routine saved.');widget.done();}
    },child:Text(tr(context,'Save routine'))),
  ]);
}

class ReminderPage extends StatefulWidget{
  final SiplyController c;final VoidCallback done;
  const ReminderPage({super.key,required this.c,required this.done});
  @override State<ReminderPage> createState()=>_ReminderPageState();
}
class _ReminderPageState extends State<ReminderPage>{
  late bool on;late int interval,start,end;
  @override void initState(){super.initState();final p=widget.c.profile;on=p.reminders;interval=p.interval;start=p.reminderStart;end=p.reminderEnd;}
  Widget time(String title,int value,ValueChanged<int> update)=>ActionRow(icon:Icons.schedule_rounded,title:title,subtitle:fmtTime(context,value),onTap:()async{final t=await chooseTime(context,value);if(t!=null&&mounted)setState(()=>update(t));});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Reminders',subtitle:'Choose when you want to be reminded.'),
    Surface(padding:const EdgeInsets.all(5),child:SwitchListTile(title:Text(tr(context,'Hydration reminders')),value:on,onChanged:(v)=>setState(()=>on=v))),
    DropdownButtonFormField<int>(value:interval,decoration:const InputDecoration(labelText:'Interval'),items:const [30,60,90,120,180,240].map((v)=>DropdownMenuItem(value:v,child:Text(v<60?'Every $v min':v%60==0?'Every ${v~/60} hour${v==60?'':'s'}':'Every 90 min'))).toList(),onChanged:(v)=>setState(()=>interval=v??120)),
    Text('Active hours',style:Theme.of(context).textTheme.titleLarge),
    time('Start time',start,(v)=>start=v),time('End time',end,(v)=>end=v),
    const EmptyState(icon:Icons.notifications_outlined,title:'Notification preview',subtitle:'Reminder preferences are saved locally. Android notification permission and scheduling will be connected by your teammate.'),
    FilledButton(onPressed:()async{
      if(start==end){toast(context,'Choose different start and end times.');return;}
      final p=widget.c.profile;p.reminders=on;p.interval=interval;p.reminderStart=start;p.reminderEnd=end;
      await widget.c.save();if(mounted){toast(context,'Reminder preferences saved.');widget.done();}
    },child:Text(tr(context,'Save reminders'))),
  ]);
}
class NotificationsPage extends StatelessWidget{
  final SiplyController c;final VoidCallback reminders;
  final bool previewSent;
  final VoidCallback sendPreview;
  const NotificationsPage({super.key,required this.c,required this.reminders,required this.previewSent,required this.sendPreview});
  @override Widget build(BuildContext context){
    final p=c.profile;
    final span=(p.reminderEnd-p.reminderStart+1440)%1440;
    final schedule=<int>[for(int i=0;i<span;i+=p.interval.clamp(30,360).toInt())(p.reminderStart+i)%1440];
    return PageBody(children:[
      const Heading('Notifications',subtitle:'Your reminder preview'),
      if(previewSent)const ActionRow(icon:Icons.notifications_active_outlined,title:'Siply reminder (demo)',subtitle:'Your planned water break.',trailing:Icon(Icons.check_circle_outline_rounded,color:SiplyColors.primary)),
      if(!p.reminders)const EmptyState(icon:Icons.notifications_none_rounded,title:'No reminders enabled',subtitle:'Configure reminder preferences to preview scheduled times.')
      else ...[
        Surface(color:SiplyColors.lavenderLight,child:Text(p.isFasting(c.now)?'Fasting is active. Reminder preview is paused.':'Upcoming schedule preview',style:Theme.of(context).textTheme.titleMedium)),
        for(final t in schedule.take(8))ActionRow(icon:Icons.schedule_rounded,title:fmtTime(context,t),subtitle:p.fastingMode(c.now)&&inWindow(t,p.fastStart,p.fastEnd)?'Paused during fasting':'Planned water reminder',trailing:const Icon(Icons.notifications_none_rounded,color:SiplyColors.muted)),
      ],
      OutlinedButton(onPressed:sendPreview,child:const Text('Preview a reminder')),
      FilledButton(onPressed:reminders,child:const Text('Reminder settings')),
      Text('No system notification is sent in this version.',style:Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

class LanguagePage extends StatelessWidget{
  final SiplyController c;
  const LanguagePage({super.key,required this.c});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Language',subtitle:'Choose the display language.'),
    for(final v in [('en','English'),('ms','Bahasa Melayu'),('zh','简体中文')])
      ActionRow(icon:Icons.translate_rounded,title:v.$2,onTap:()async{c.profile.language=v.$1;await c.save();},trailing:Icon(c.profile.language==v.$1?Icons.check_circle_rounded:Icons.circle_outlined,color:SiplyColors.primary)),
    Text('Main navigation, headings, common controls and native date/time pickers follow this selection. Some detailed content remains in English in this preview.',style:Theme.of(context).textTheme.bodySmall),
  ]);
}

class CupSettingsPage extends StatefulWidget{
  final SiplyController c;final OpenPage open;final VoidCallback done;
  const CupSettingsPage({super.key,required this.c,required this.open,required this.done});
  @override State<CupSettingsPage> createState()=>_CupSettingsPageState();
}
class _CupSettingsPageState extends State<CupSettingsPage>{
  late String cup;
  @override void initState(){super.initState();cup=widget.c.profile.cup;}
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Cup design',subtitle:'Personalise the visual on your Home screen.'),
    CupChoices(selected:cup,premium:widget.c.profile.premium,onChoose:(v)=>setState(()=>cup=v),onLocked:()=>widget.open('Siply Premium',(_)=>PremiumPage(c:widget.c))),
    if(widget.c.profile.premium)ActionRow(icon:Icons.palette_outlined,title:'Customise colours',onTap:()=>widget.open('Cup customisation',(_)=>CupCustomPage(c:widget.c))),
    FilledButton(onPressed:()async{
      if(!widget.c.profile.premium&&cup!='Cup'&&cup!='Tumbler'){toast(context,'Choose a free design.');return;}
      if(widget.c.profile.cup!=cup){widget.c.profile.cupColor=cup=='Lavender cup'?'Lavender':cup=='Mint tumbler'?'Mint':'Blue';}
      widget.c.profile.cup=cup;await widget.c.save();if(mounted){toast(context,'Cup design saved.');widget.done();}
    },child:Text(tr(context,'Save cup design'))),
  ]);
}
class CupCustomPage extends StatefulWidget{
  final SiplyController c;
  const CupCustomPage({super.key,required this.c});
  @override State<CupCustomPage> createState()=>_CupCustomPageState();
}
class _CupCustomPageState extends State<CupCustomPage>{
  late String color;
  @override void initState(){super.initState();color=widget.c.profile.cupColor;}
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Cup customisation',subtitle:'Premium preview'),
    if(!widget.c.profile.premium)const EmptyState(icon:Icons.lock_outline_rounded,title:'Premium only',subtitle:'Unlock customisation from Siply Premium.')
    else ...[
      Surface(color:SiplyColors.lavenderLight,child:Center(child:WaterCup(progress:.65,design:widget.c.profile.cup,colorName:color,height:220))),
      Text('Water colour',style:Theme.of(context).textTheme.titleMedium),
      Wrap(spacing:10,runSpacing:10,children:[for(final option in [('Blue',SiplyColors.blue),('Mint',SiplyColors.mint),('Lavender',SiplyColors.lavender),('Rose',SiplyColors.rose)])ChoiceChip(avatar:CircleAvatar(backgroundColor:option.$2),label:Text(option.$1),selected:color==option.$1,onSelected:(_)=>setState(()=>color=option.$1))]),
      FilledButton(onPressed:()async{widget.c.profile.cupColor=color;await widget.c.save();if(mounted)toast(context,'Cup colour saved.');},child:const Text('Save customisation')),
    ],
  ]);
}
class PremiumPage extends StatelessWidget{
  final SiplyController c;
  const PremiumPage({super.key,required this.c});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Siply Premium',subtitle:'Premium feature demonstration'),
    Surface(color:SiplyColors.lavenderLight,child:Column(children:[
      const Icon(Icons.workspace_premium_rounded,size:46,color:SiplyColors.primaryDark),
      Text('Make it yours',style:Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height:10),Row(children:[Expanded(child:WaterCup(progress:.65,design:'Lavender cup',height:145)),Expanded(child:WaterCup(progress:.65,design:'Mint tumbler',height:145))]),
      const Text('Unlock more cup designs and colours.',textAlign:TextAlign.center),
      const SizedBox(height:8),Text(c.profile.premium?'Premium preview is active':'Free preview is active',style:const TextStyle(fontWeight:FontWeight.w800,color:SiplyColors.primaryDark)),
    ])),
    const ActionRow(icon:Icons.palette_outlined,title:'Custom colours',subtitle:'Choose your favourite water colour',trailing:Icon(Icons.check_rounded,color:SiplyColors.primary)),
    const ActionRow(icon:Icons.local_drink_outlined,title:'Exclusive designs',subtitle:'Additional cups and tumblers',trailing:Icon(Icons.check_rounded,color:SiplyColors.primary)),
    FilledButton(onPressed:()async{
      final p=c.profile;p.premium=!p.premium;
      if(!p.premium){if(p.cup!='Cup'&&p.cup!='Tumbler')p.cup='Cup';p.cupColor='Blue';}
      await c.save();if(context.mounted)toast(context,p.premium?'Premium preview enabled. No payment taken.':'Free preview enabled.');
    },child:Text(c.profile.premium?'Return to free preview':'Activate premium preview')),
    Text('No payment or subscription service is connected.',style:Theme.of(context).textTheme.bodySmall),
  ]);
}

class FastingPage extends StatefulWidget{
  final SiplyController c;final VoidCallback done;
  const FastingPage({super.key,required this.c,required this.done});
  @override State<FastingPage> createState()=>_FastingPageState();
}
class _FastingPageState extends State<FastingPage>{
  late bool custom,ramadan;late int start,end;late String seasonStart,seasonEnd;late TextEditingController goal;
  @override void initState(){super.initState();final p=widget.c.profile;custom=p.fasting;ramadan=p.ramadan;start=p.fastStart;end=p.fastEnd;seasonStart=p.ramadanStart;seasonEnd=p.ramadanEnd;goal=TextEditingController(text:p.fastingGoal.toString());}
  @override void dispose(){goal.dispose();super.dispose();}
  bool get seasonActive{final a=DateTime.tryParse(seasonStart),b=DateTime.tryParse(seasonEnd);final today=dateOnly(DateTime.now());return a!=null&&b!=null&&!today.isBefore(a)&&!today.isAfter(b);}
  Widget time(String title,int value,ValueChanged<int> update)=>ActionRow(icon:Icons.schedule_rounded,title:title,subtitle:fmtTime(context,value),onTap:()async{final t=await chooseTime(context,value);if(t!=null&&mounted)setState(()=>update(t));});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Fasting settings',subtitle:'Control fasting mode and your own schedule.'),
    Surface(color:SiplyColors.lavenderLight,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Icon(Icons.nights_stay_rounded,color:SiplyColors.primary,size:32),const SizedBox(height:7),Text('Ramadan mode',style:Theme.of(context).textTheme.titleLarge),
      Text(seasonActive?'Ramadan season is active.':'The Ramadan shortcut is visible only during the configured season.',style:Theme.of(context).textTheme.bodySmall),
      const SizedBox(height:10),
      ActionRow(icon:Icons.calendar_month_outlined,title:'Ramadan season dates',subtitle:seasonStart.isEmpty?'Set start and end dates (demo)':'$seasonStart – $seasonEnd',onTap:()async{
        final now=DateTime.now();final a=DateTime.tryParse(seasonStart),b=DateTime.tryParse(seasonEnd);
        final range=await showDateRangePicker(context:context,firstDate:DateTime(2020),lastDate:DateTime(2100),initialDateRange:a!=null&&b!=null?DateTimeRange(start:a,end:b):DateTimeRange(start:dateOnly(now),end:shiftDay(now,29)));
        if(range!=null&&mounted)setState((){seasonStart=dayKey(range.start);seasonEnd=dayKey(range.end);if(!seasonActive)ramadan=false;});
      }),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Ramadan mode'),subtitle:Text(seasonActive?'Enable during this season':'Available during the season'),value:ramadan&&seasonActive,onChanged:seasonActive?(v)=>setState(()=>ramadan=v):null),
    ])),
    Surface(padding:const EdgeInsets.all(5),child:SwitchListTile(title:const Text('Custom fasting'),subtitle:const Text('Available at any time'),value:custom,onChanged:(v)=>setState(()=>custom=v))),
    time('Fasting starts',start,(v)=>start=v),time('Fasting ends',end,(v)=>end=v),
    TextField(controller:goal,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Separate fasting-day goal',suffixText:'mL')),
    const Text('In fasting mode, new logging and reminder previews are paused during the chosen hours. Disable the mode whenever you need to log. Dates and times are user-configured, not live prayer times.'),
    FilledButton(onPressed:()async{
      final ml=parseAmount(goal.text);if(ml==null||start==end){toast(context,'Enter a valid goal and different start/end times.');return;}
      final p=widget.c.profile;p.fasting=custom;p.ramadan=ramadan&&seasonActive;p.ramadanStart=seasonStart;p.ramadanEnd=seasonEnd;p.fastStart=start;p.fastEnd=end;p.fastingGoal=ml;
      await widget.c.save();if(mounted){toast(context,'Fasting preferences saved.');widget.done();}
    },child:Text(tr(context,'Save fasting settings'))),
  ]);
}

class PrivacyPage extends StatelessWidget{
  final SiplyController c;
  const PrivacyPage({super.key,required this.c});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('Privacy and security'),
    const Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Your information',style:TextStyle(fontSize:18,fontWeight:FontWeight.w700)),
      SizedBox(height:8),Text('This frontend uses local preferences to preserve demo profile information and intake entries on the device. No backend, analytics, payment system or external AI service is connected.'),
      SizedBox(height:12),Text('Birth date is used for age and a private birthday greeting. It is not displayed to other users. Do not enter real sensitive information into this preview.'),
    ])),
    ActionRow(icon:Icons.delete_forever_outlined,title:'Delete preview data',subtitle:'Remove this local profile and its records',onTap:()async{
      if(await confirmAction(context,'Delete local preview data?','This removes the current demo profile and its water entries from this device.','Delete data'))await c.clearData();
    }),
  ]);
}
class AboutPage extends StatelessWidget{
  const AboutPage({super.key});
  @override Widget build(BuildContext context)=>PageBody(children:[
    const Heading('About Siply'),
    Surface(color:SiplyColors.lavenderLight,child:Column(children:[const Mascot(size:100),Text('Siply',style:Theme.of(context).textTheme.displaySmall),const Text('Version 1.0.0 • Frontend preview')])),
    const Text('Siply is a hydration tracking application designed to help users record water intake, view their daily progress and build consistent hydration habits.'),
    const Text('This project is a Flutter user interface prototype. Account validation, cloud database, device notifications, AI recommendations and live maps are integration tasks for the project team.'),
  ]);
}
