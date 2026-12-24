import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'controller.dart';
import 'models.dart';
import 'theme.dart';
import 'localization.dart';
import 'widgets.dart';
export 'locator_pages.dart';

typedef EditEntry = void Function(WaterEntry? entry);
class HomePage extends StatelessWidget {
  final SiplyController c;
  final EditEntry edit;
  final VoidCallback history,fastingSettings;
  const HomePage({super.key,required this.c,required this.edit,required this.history,required this.fastingSettings});
  @override Widget build(BuildContext context){
    final p=c.profile;
    final progress=c.total/math.max(1,c.dailyGoal);
    final remaining=math.max(0,c.dailyGoal-c.total);
    final fasting=p.isFasting(c.now);
    return PageBody(children:[
      Heading('Daily hydration',subtitle:shortDate(c.today)),
      if(p.birthday(c.now))Surface(color:SiplyColors.mintLight,child:const Row(children:[Icon(Icons.cake_outlined,color:SiplyColors.primaryDark),SizedBox(width:10),Expanded(child:Text('Happy birthday! Have a wonderful day.'))])),
      if(p.fastingMode(c.now))Surface(color:SiplyColors.lavenderLight,onTap:fastingSettings,child:Row(children:[
        const Icon(Icons.nights_stay_outlined,color:SiplyColors.primaryDark),const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(p.ramadan&&p.inRamadan(c.now)?'Ramadan mode':'Custom fasting',style:Theme.of(context).textTheme.titleMedium),
          Text(fasting?'Fasting until ${fmtTime(context,p.fastEnd)} • reminders paused':'Non-fasting hours • tracking available',style:Theme.of(context).textTheme.bodySmall),
        ])),const Icon(Icons.chevron_right_rounded),
      ])),
      Surface(
        blur:true,radius:30,color:SiplyColors.blueLight,
        padding:const EdgeInsets.fromLTRB(20,19,20,22),
        child:CustomPaint(
          painter:const _HydrationRipples(),
          child:Column(children:[
          Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
            Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15)),child:Text('Today’s goal',style:Theme.of(context).textTheme.bodySmall)),
            Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:remaining==0?SiplyColors.mintLight:SiplyColors.lavenderLight,borderRadius:BorderRadius.circular(15)),child:Text('${(progress*100).round()}%',style:TextStyle(fontWeight:FontWeight.w800,color:remaining==0?SiplyColors.mintInk:SiplyColors.primaryDark))),
          ]),
          const SizedBox(height:10),
          WaterCup(progress:progress,design:p.cup,colorName:p.cupColor,height:226),
          const SizedBox(height:7),
          Text.rich(TextSpan(children:[TextSpan(text:number(c.total),style:Theme.of(context).textTheme.displaySmall),TextSpan(text:' / ${number(c.dailyGoal)} mL',style:Theme.of(context).textTheme.titleMedium?.copyWith(color:SiplyColors.muted))])),
          const SizedBox(height:5),Text(remaining==0?'Goal reached!': '${number(remaining)} mL remaining',style:Theme.of(context).textTheme.bodySmall),
          const SizedBox(height:13),
          TweenAnimationBuilder<double>(
            tween:Tween<double>(end:progress.clamp(0.0,1.0).toDouble()),
            duration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:600),
            curve:Curves.easeOutCubic,
            builder:(_,v,__)=>ClipRRect(borderRadius:BorderRadius.circular(9),child:LinearProgressIndicator(value:v,minHeight:8,backgroundColor:Colors.white,color:SiplyColors.primary)),
          ),
          if(remaining==0)...[const SizedBox(height:10),const Text('Great job tracking your intake!',style:TextStyle(color:SiplyColors.primaryDark,fontWeight:FontWeight.w600))],
        ])),
      ),
      FilledButton.icon(onPressed:fasting?null:()=>edit(null),icon:const Icon(Icons.add_rounded),label:Text(tr(context,'Add water'))),
      if(fasting)Text('Logging is paused while fasting mode is active. You can turn this mode off whenever needed.',style:Theme.of(context).textTheme.bodySmall),
      Row(children:[Text(tr(context,'Recent intake'),style:Theme.of(context).textTheme.titleLarge),const Spacer(),TextButton(onPressed:history,child:Text(tr(context,'View history')))]),
      if(c.recent.isEmpty)const EmptyState(icon:Icons.water_drop_outlined,title:'No intake recorded',subtitle:'Add your first water entry to see it here.')
      else ...c.recent.take(3).map((e)=>EntryRow(entry:e,onTap:()=>edit(e))),
    ]);
  }
}

class _HydrationRipples extends CustomPainter {
  const _HydrationRipples();
  @override void paint(Canvas canvas,Size size){
    final center=Offset(size.width/2,size.height*.39);
    for(final factor in [.68,.94]){
      canvas.drawOval(
        Rect.fromCenter(center:center,width:size.width*factor,height:size.height*factor*.72),
        Paint()..style=PaintingStyle.stroke..strokeWidth=1.2..color=Colors.white.withOpacity(.65),
      );
    }

  }
  @override bool shouldRepaint(covariant _HydrationRipples oldDelegate)=>false;
}

class EntryRow extends StatelessWidget {
  final WaterEntry entry;
  final VoidCallback onTap;
  const EntryRow({super.key,required this.entry,required this.onTap});
  @override Widget build(BuildContext context)=>ActionRow(icon:Icons.water_drop_outlined,title:'${number(entry.ml)} mL',subtitle:'${shortDate(entry.at)} • ${TimeOfDay.fromDateTime(entry.at).format(context)}',onTap:onTap,trailing:const Icon(Icons.edit_outlined,color:SiplyColors.primary,size:20));
}

class EntryEditor extends StatefulWidget {
  final SiplyController c;
  final WaterEntry? entry;
  final VoidCallback done;
  const EntryEditor({super.key,required this.c,this.entry,required this.done});
  @override State<EntryEditor> createState()=>_EntryEditorState();
}
class _EntryEditorState extends State<EntryEditor> {
  late final TextEditingController amount;
  late DateTime at;
  bool saving=false;
  @override void initState(){super.initState();amount=TextEditingController(text:widget.entry?.ml.toString()??'250');at=widget.entry?.at??DateTime.now();}
  @override void dispose(){amount.dispose();super.dispose();}
  void notice(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  Future<void> save()async{
    final value=parseAmount(amount.text);if(value==null){notice('Enter a positive amount in mL.');return;}
    setState(()=>saving=true);
    try{await widget.c.write(old:widget.entry,ml:value,at:at);if(mounted){notice(widget.entry==null?'Water added.':'Intake updated.');widget.done();}}
    catch(e){if(mounted)notice(e.toString().replaceFirst('Bad state: ',''));}
    finally{if(mounted)setState(()=>saving=false);}
  }
  Future<void> delete()async{
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Delete water entry?'),content:const Text('This entry will be removed from your history and totals.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(yes==true&&mounted){await widget.c.delete(widget.entry!);if(mounted){notice('Entry deleted.');widget.done();}}
  }
  @override Widget build(BuildContext context)=>PageBody(children:[
    Heading(widget.entry==null?'Add water':'Edit intake'),
    Surface(color:SiplyColors.blueLight,child:Column(children:[
      WaterCup(progress:(parseAmount(amount.text)??0)/math.max(1,widget.c.dailyGoal),design:widget.c.profile.cup,colorName:widget.c.profile.cupColor,height:180),
      Text('${parseAmount(amount.text)??0} mL',style:Theme.of(context).textTheme.headlineMedium),
    ])),
    Row(children:[for(final ml in [150,250,500])Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(label:Center(child:Text('$ml mL')),selected:amount.text==ml.toString(),onSelected:(_)=>setState(()=>amount.text=ml.toString()))))]),
    TextField(controller:amount,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Custom amount',suffixText:'mL'),onChanged:(_)=>setState((){})),
    ActionRow(icon:Icons.calendar_today_outlined,title:'Date',subtitle:shortDate(at),onTap:()async{
      final d=await showDatePicker(context:context,firstDate:DateTime(2000),lastDate:DateTime.now(),initialDate:at);
      if(d!=null&&mounted)setState(()=>at=DateTime(d.year,d.month,d.day,at.hour,at.minute));
    }),
    ActionRow(icon:Icons.schedule_rounded,title:'Time',subtitle:TimeOfDay.fromDateTime(at).format(context),onTap:()async{
      final t=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(at));
      if(t!=null&&mounted)setState(()=>at=DateTime(at.year,at.month,at.day,t.hour,t.minute));
    }),
    FilledButton.icon(onPressed:saving?null:save,icon:Icon(widget.entry==null?Icons.add_rounded:Icons.check_rounded),label:Text(tr(context,widget.entry==null?'Add water':'Save changes'))),
    if(widget.entry!=null)OutlinedButton.icon(onPressed:saving?null:delete,icon:const Icon(Icons.delete_outline_rounded,color:Color(0xFFB23D58)),label:const Text('Delete entry',style:TextStyle(color:Color(0xFFB23D58)))),
  ]);
}

class HistoryPage extends StatefulWidget {
  final SiplyController c;
  final EditEntry edit;
  const HistoryPage({super.key,required this.c,required this.edit});
  @override State<HistoryPage> createState()=>_HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage> {
  String period='Day';DateTime? chosen;
  // Future-date locking is based on the device's local calendar date, not
  // the wake-up-based hydration day (which may still be yesterday).
  DateTime get calendarToday=>dateOnly(widget.c.now);
  DateTime get day {
    final selected=chosen??(period=='Day'?calendarToday:widget.c.today);
    final limit=period=='Day'?calendarToday:widget.c.today;
    return selected.isAfter(limit)?limit:selected;
  }
  DateTime get start=>period=='Week'?shiftDay(day,1-day.weekday):period=='Month'?DateTime(day.year,day.month):day;
  int get days=>period=='Week'?7:period=='Month'?DateTime(day.year,day.month+1,0).day:1;

  Future<void> pickDay() async {
    final date=await showDatePicker(
      context:context,
      firstDate:DateTime(2000),
      lastDate:calendarToday,
      currentDate:calendarToday,
      initialDate:day,
      // Jump straight to years, as the user can also choose the month/day
      // or use the dialog's keyboard input for a direct date jump.
      initialDatePickerMode:DatePickerMode.year,
    );
    if(date!=null&&mounted&&!date.isAfter(calendarToday)){
      setState(()=>chosen=dateOnly(date));
    }
  }

  void moveMonth(int offset){
    final month=DateTime(day.year,day.month+offset);
    if(month.isBefore(DateTime(2000))||month.isAfter(calendarToday))return;
    final last=DateTime(month.year,month.month+1,0).day;
    final candidate=DateTime(month.year,month.month,math.min(day.day,last));
    setState(()=>chosen=candidate.isAfter(calendarToday)?calendarToday:candidate);
  }
  void move(int n){
    final next=period=='Month'?DateTime(day.year,day.month+n,1):shiftDay(day,n*7);
    if(!next.isBefore(DateTime(2000))&&!next.isAfter(widget.c.today))setState(()=>chosen=next);
  }
  @override Widget build(BuildContext context){
    final c=widget.c, dates=List.generate(days,(i)=>shiftDay(start,i));
    final keys=dates.map(dayKey).toSet();
    final records=c.entries.where((e)=>keys.contains(e.day)).toList();
    final total=records.fold<int>(0,(v,e)=>v+e.ml);
    final limit=period=='Day'?calendarToday:c.today;
    final valid=dates.where((d)=>!d.isAfter(limit)).length;
    final target=dates.where((d)=>!d.isAfter(limit)).fold<int>(0,(v,d)=>v+c.goalFor(dayKey(d)));
    List<int> values;List<String> labels;
    if(period=='Day'){
      // Four six-hour segments relative to the actual wake-up boundary.
      values=List.generate(4,(i)=>records.where((e)=>((minuteOfDay(e.at)-c.profile.wake+1440)%1440)~/360==i).fold(0,(v,e)=>v+e.ml));
      labels=List.generate(4,(i)=>fmtTime(context,(c.profile.wake+360*i)%1440));
    }else if(period=='Week'){
      values=dates.map((d)=>c.sum(dayKey(d))).toList();labels=['M','T','W','T','F','S','S'];
    }else{
      values=[];labels=[];
      for(int i=0;i<days;i+=7){
        final end=math.min(i+7,days);
        values.add(dates.sublist(i,end).fold<int>(0,(v,d)=>v+c.sum(dayKey(d))));
        labels.add('${i+1}–$end');
      }
    }
    final dateLabel=period=='Day'?shortDate(day):period=='Week'?'${shortDate(start)} – ${shortDate(shiftDay(start,6))}':shortDate(start).split(' ').skip(1).join(' ');
    return PageBody(children:[
      const Heading('History'),
      SegmentedButton<String>(showSelectedIcon:false,segments:[ButtonSegment(value:'Day',label:Text(tr(context,'Day'))),ButtonSegment(value:'Week',label:Text(tr(context,'Week'))),ButtonSegment(value:'Month',label:Text(tr(context,'Month')))],selected:{period},onSelectionChanged:(s)=>setState(()=>period=s.first)),
      if(period=='Day')
        HistoryCalendar(
          selected:day,
          today:calendarToday,
          loggedDays:c.entries.map((entry)=>entry.day).toSet(),
          onSelect:(date)=>setState(()=>chosen=date),
          onPickDate:pickDay,
          onPrevious:DateTime(day.year,day.month).isAfter(DateTime(2000))?()=>moveMonth(-1):null,
          onNext:DateTime(day.year,day.month).isBefore(DateTime(calendarToday.year,calendarToday.month))?()=>moveMonth(1):null,
        )
      else Surface(padding:const EdgeInsets.symmetric(horizontal:3,vertical:2),child:Row(children:[
        IconButton(onPressed:()=>move(-1),icon:const Icon(Icons.chevron_left_rounded),tooltip:'Previous period'),
        Expanded(child:InkWell(onTap:()async{
          final d=await showDatePicker(context:context,firstDate:DateTime(2000),lastDate:c.today,initialDate:day);
          if(d!=null&&mounted)setState(()=>chosen=d);
        },child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.calendar_month_outlined,size:17,color:SiplyColors.primary),const SizedBox(width:6),Flexible(child:Text(dateLabel,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)))]))),
        IconButton(onPressed:()=>move(1),icon:const Icon(Icons.chevron_right_rounded),tooltip:'Next period'),
      ])),
      Row(children:[
        Expanded(child:StatCard(label:'Consumed',value:'${number(total)} mL',icon:Icons.water_drop_outlined,color:Colors.white)),
        const SizedBox(width:10),
        Expanded(child:StatCard(label:period=='Day'?'Daily goal':'Average per day',value:'${number(period=='Day'?c.goalFor(dayKey(day)):valid==0?0:(total/valid).round())} mL',icon:Icons.flag_outlined,color:Colors.white)),
      ]),
      Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Text(tr(context,'Goal progress'),style:Theme.of(context).textTheme.titleMedium),const Spacer(),Text(target==0?'0%':'${(100*total/target).round()}%',style:const TextStyle(fontWeight:FontWeight.w800,color:SiplyColors.primaryDark))]),
        const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:target==0?0:(total/target).clamp(0.0,1.0).toDouble(),minHeight:10,backgroundColor:SiplyColors.lavenderLight,color:SiplyColors.primary)),
      ])),
      SparkBarChart(values:values,labels:labels,target:period=='Month'?c.dailyGoal*7:c.dailyGoal),
      Text(tr(context,'Intake records'),style:Theme.of(context).textTheme.titleLarge),
      if(records.isEmpty)const EmptyState(icon:Icons.calendar_today_outlined,title:'No records for this period',subtitle:'Your logged drinks will appear here.')
      else ...records.map((e)=>EntryRow(entry:e,onTap:()=>widget.edit(e))),
    ]);
  }
}

/// Embedded full-month grid for History / Day. Dots are derived from actual
/// water records (not streak check-ins) and share the history's day keys.
class HistoryCalendar extends StatelessWidget {
  final DateTime selected,today;
  final Set<String> loggedDays;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback? onPrevious,onNext,onPickDate;

  const HistoryCalendar({super.key,required this.selected,required this.today,
    required this.loggedDays,required this.onSelect,this.onPrevious,this.onNext,
    this.onPickDate});

  @override Widget build(BuildContext context){
    final first=DateTime(selected.year,selected.month);
    final count=DateTime(selected.year,selected.month+1,0).day;
    final offset=first.weekday-1; // Monday-first, matching weekly statistics.
    final rows=(offset+count+6)~/7;
    final local=MaterialLocalizations.of(context);
    final weekdays=local.narrowWeekdays;
    final heading=Localizations.localeOf(context).languageCode=='en'
      ?'${selected.day} ${local.formatMonthYear(selected)}'
      :local.formatMediumDate(selected);

    Widget cell(int index){
      final number=index-offset+1;
      if(number<1||number>count)return const SizedBox(height:44);
      final date=DateTime(first.year,first.month,number);
      final key=dayKey(date);
      final locked=date.isAfter(today);
      final active=!locked&&key==dayKey(selected);
      final logged=!locked&&loggedDays.contains(key);
      final todayCell=key==dayKey(today);
      final fill=active?SiplyColors.primaryDark:locked
        ?SiplyColors.lavenderLight.withOpacity(.30)
        :SiplyColors.lavenderLight.withOpacity(.86);
      final foreground=active?Colors.white:locked
        ?SiplyColors.muted.withOpacity(.46):SiplyColors.ink;
      final radius=BorderRadius.circular(11);
      final state=locked?'Future date, unavailable':logged?'Water logged':'No water logged';
      return Semantics(
        label:'${local.formatFullDate(date)}, $state',
        button:true,selected:active,enabled:!locked,
        excludeSemantics:true,
        onTap:locked?null:()=>onSelect(date),
        child:Material(
          color:Colors.transparent,
          child:Ink(
            height:44,
            decoration:BoxDecoration(
              color:fill,borderRadius:radius,
              border:todayCell&&!active?Border.all(color:SiplyColors.primary,width:1.3):null,
            ),
            child:InkWell(
              key:ValueKey('history-date-$key'),
              borderRadius:radius,
              onTap:locked?null:()=>onSelect(date),
              child:Stack(children:[
                Center(child:Text('$number',style:TextStyle(color:foreground,
                  fontWeight:active||todayCell?FontWeight.w700:FontWeight.w500,fontSize:14))),
                if(logged)Positioned(
                  top:5,right:5,
                  child:Container(
                    key:ValueKey('history-dot-$key'),width:6,height:6,
                    decoration:BoxDecoration(shape:BoxShape.circle,
                      color:active?Colors.white:SiplyColors.primaryDark),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Surface(
      key:const ValueKey('history-calendar'),
      blur:true,radius:24,padding:const EdgeInsets.fromLTRB(10,5,10,12),
      child:Column(children:[
        Row(children:[
          IconButton(onPressed:onPrevious,tooltip:'Previous month',
            icon:const Icon(Icons.chevron_left_rounded)),
          Expanded(child:Tooltip(
            message:local.datePickerHelpText,
            child:InkWell(
              key:const ValueKey('history-date-picker'),
              onTap:onPickDate,
              borderRadius:BorderRadius.circular(12),
              child:ConstrainedBox(
                constraints:const BoxConstraints(minHeight:44),
                child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                  Flexible(child:Text(heading,textAlign:TextAlign.center,
                    style:const TextStyle(fontWeight:FontWeight.w700,fontSize:14))),
                  const SizedBox(width:3),
                  const Icon(Icons.expand_more_rounded,size:18,color:SiplyColors.primary),
                ]),
              ),
            ),
          )),
          IconButton(onPressed:onNext,tooltip:'Next month',
            icon:const Icon(Icons.chevron_right_rounded)),
        ]),
        Row(children:[
          for(final i in [1,2,3,4,5,6,0])
            Expanded(child:Center(child:Text(weekdays[i],
              style:const TextStyle(color:SiplyColors.muted,fontWeight:FontWeight.w600,fontSize:11)))),
        ]),
        const SizedBox(height:8),
        for(int row=0;row<rows;row++) ...[
          if(row>0)const SizedBox(height:5),
          Row(children:[
            for(int col=0;col<7;col++) Expanded(
              child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),
                child:cell(row*7+col)),
            ),
          ]),
        ],
      ]),
    );
  }
}

class WeekStrip extends StatelessWidget{
  final SiplyController c;
  const WeekStrip({super.key,required this.c});
  @override Widget build(BuildContext context)=>Row(children:List.generate(7,(i){
    final day=c.week[i];final checked=c.profile.checkIns.contains(dayKey(day));final today=dayKey(day)==c.todayKey;
    return Expanded(child:Column(children:[
      Text(const ['M','T','W','T','F','S','S'][i],style:Theme.of(context).textTheme.bodySmall),
      const SizedBox(height:6),
      Semantics(label:'${shortDate(day)}: ${checked?'checked in':'not checked in'}',child:Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,color:checked?SiplyColors.mint:SiplyColors.lavenderLight,border:today?Border.all(color:SiplyColors.primary,width:1.5):null),child:Icon(checked?Icons.check_rounded:Icons.remove_rounded,size:18,color:checked?SiplyColors.mintInk:SiplyColors.muted))),
    ]));
  }));
}
class StreaksPage extends StatelessWidget {
  final SiplyController c;
  const StreaksPage({super.key,required this.c});
  @override Widget build(BuildContext context){
    final count=c.week.where((d)=>c.profile.checkIns.contains(dayKey(d))).length;
    final checked=c.profile.checkIns.contains(c.todayKey);
    return PageBody(children:[
      const Heading('Streaks'),
      Surface(color:SiplyColors.lavenderLight,child:Column(children:[
        TweenAnimationBuilder<double>(
          key:ValueKey('streak-icon-${c.currentStreak}'),
          tween:Tween<double>(begin:.78,end:1),
          duration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:500),
          curve:Curves.easeOutBack,
          builder:(_,scale,child)=>Transform.scale(scale:scale,child:child),
          child:const IconTile(icon:Icons.local_fire_department_rounded,size:76,color:SiplyColors.lavenderLight),
        ),
        const SizedBox(height:8),
        Text('${c.currentStreak} days',style:Theme.of(context).textTheme.displaySmall),
        const Text('Current streak',style:TextStyle(color:SiplyColors.muted)),const SizedBox(height:16),WeekStrip(c:c),
      ])),
      Row(children:[
        Expanded(child:StatCard(label:'Longest streak',value:'${c.longestStreak} days',icon:Icons.emoji_events_outlined)),
        const SizedBox(width:10),Expanded(child:StatCard(label:'This week',value:'$count / 7',icon:Icons.calendar_month_outlined,color:Colors.white)),
      ]),
      FilledButton.icon(onPressed:checked?null:()async{
        try{await c.checkIn();if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Checked in for today!')));}
        catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Bad state: ',''))));}
      },icon:Icon(checked?Icons.check_circle_outline_rounded:Icons.check_circle_rounded),label:Text(tr(context,checked?'Checked in today':'Daily check-in'))),
      Text(tr(context,'Achievements'),style:Theme.of(context).textTheme.titleLarge),
      for(final a in [('First Sip',c.entries.isNotEmpty,Icons.water_drop_rounded),('7-Day Streak',c.longestStreak>=7,Icons.emoji_events_rounded),('30-Day Milestone',c.longestStreak>=30,Icons.workspace_premium_rounded)])
        ActionRow(icon:a.$2?a.$3:Icons.lock_outline_rounded,title:a.$1,subtitle:a.$2?'Earned':'Locked',trailing:Icon(a.$2?Icons.check_circle_rounded:Icons.lock_outline_rounded,color:SiplyColors.primary)),
    ]);
  }
}

/// Profile photo controls use the existing local account state.
/// Guests always see the original mascot, without an edit button.
class _ProfilePhoto extends StatefulWidget{
  final SiplyController c;
  const _ProfilePhoto({required this.c});
  @override State<_ProfilePhoto> createState()=>_ProfilePhotoState();
}

class _ProfilePhotoState extends State<_ProfilePhoto>{
  final picker=ImagePicker();
  bool working=false;
  SiplyController get c=>widget.c;

  void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

  Future<void> editPhoto() async {
    if(working||!c.canEditProfilePhoto)return;
    final owner=c.owner;
    final action=await showModalBottomSheet<String>(
      context:context,showDragHandle:true,
      builder:(sheet)=>SafeArea(child:Column(
        mainAxisSize:MainAxisSize.min,children:[
          Padding(padding:const EdgeInsets.fromLTRB(20,0,20,8),
            child:Text('Profile photo',style:Theme.of(sheet).textTheme.titleLarge)),
          ListTile(leading:const Icon(Icons.photo_library_outlined),
            title:const Text('Choose from gallery'),
            onTap:()=>Navigator.pop(sheet,'gallery')),
          if(c.profilePhoto!=null)ListTile(
            leading:const Icon(Icons.delete_outline_rounded),
            title:const Text('Remove photo'),
            onTap:()=>Navigator.pop(sheet,'remove')),
          ListTile(leading:const Icon(Icons.close_rounded),
            title:const Text('Cancel'),onTap:()=>Navigator.pop(sheet)),
        ],
      )),
    );
    if(!mounted||action==null||c.owner!=owner||!c.canEditProfilePhoto)return;
    setState(()=>working=true);
    try{
      if(action=='remove'){
        await c.setProfilePhoto(null,expectedOwner:owner);
      }else{
        final file=await picker.pickImage(source:ImageSource.gallery,
          maxWidth:384,maxHeight:384,imageQuality:75,requestFullMetadata:false);
        if(file==null||!mounted||c.owner!=owner)return;
        if(await file.length()>512*1024){
          if(mounted)toast(context,'Please choose a smaller image (up to 512 KB after resizing).');
          return;
        }
        final bytes=await file.readAsBytes();
        // Validate the image before storing it. This also rejects corrupt files.
        final buffer=await decodeImageFromList(bytes);
        buffer.dispose();
        if(!mounted||c.owner!=owner)return;
        await c.setProfilePhoto(bytes,expectedOwner:owner);
      }
      if(mounted)toast(context,action=='remove'?'Profile photo removed.':'Profile photo updated.');
    }catch(_){
      if(mounted)toast(context,'Could not update the photo. Choose a supported image and try again.');
    }finally{
      if(mounted)setState(()=>working=false);
    }
  }

  @override Widget build(BuildContext context){
    final photo=c.canEditProfilePhoto?c.profilePhoto:null;
    final Widget avatar=photo==null
      ?const BrandEmblem(size:75)
      :Container(width:75,height:75,padding:const EdgeInsets.all(2),
        decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white,
          border:Border.all(color:SiplyColors.primary.withOpacity(.35))),
        child:ClipOval(child:Image.memory(photo,fit:BoxFit.cover,
          gaplessPlayback:true,errorBuilder:(_,__,___)=>const BrandEmblem(size:71))));
    if(!c.canEditProfilePhoto)return avatar;
    return Semantics(button:true,label:'Change profile photo',
      child:Tooltip(message:'Change profile photo',
        child:InkWell(
          customBorder:const CircleBorder(),onTap:working?null:editPhoto,
          child:Stack(clipBehavior:Clip.none,children:[
            avatar,
            Positioned(right:0,bottom:0,child:Container(
              width:28,height:28,alignment:Alignment.center,
              decoration:BoxDecoration(shape:BoxShape.circle,color:SiplyColors.primaryDark,
                border:Border.all(color:Colors.white,width:2)),
              child:working
                ?const SizedBox(width:13,height:13,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
                :const Icon(Icons.photo_camera_outlined,color:Colors.white,size:15),
            )),
          ]),
        ),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  final SiplyController c;
  final VoidCallback history;
  const ProfilePage({super.key,required this.c,required this.history});
  @override Widget build(BuildContext context){
    final count=c.week.where((d)=>c.profile.checkIns.contains(dayKey(d))).length;
    final total=c.week.fold<int>(0,(v,d)=>v+c.sum(dayKey(d)));
    return PageBody(children:[
      const Heading('Profile'),
      Surface(child:Row(children:[
        _ProfilePhoto(c:c),
        const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(c.profile.name,style:Theme.of(context).textTheme.titleLarge),Text(c.profile.premium?'Premium access':c.guest?'Guest profile':'Local profile',style:Theme.of(context).textTheme.bodySmall)])),
      ])),
      Surface(color:SiplyColors.blueLight,child:Row(children:[const IconTile(icon:Icons.water_drop_rounded,size:44),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr(context,'Today'),style:Theme.of(context).textTheme.bodySmall),Text('${number(c.total)} / ${number(c.dailyGoal)} mL',style:Theme.of(context).textTheme.titleLarge)]))])),
      Text(tr(context,'This week'),style:Theme.of(context).textTheme.titleLarge),
      Surface(child:WeekStrip(c:c)),
      Row(children:[
        Expanded(child:StatCard(label:'Days checked in',value:'$count days',icon:Icons.local_fire_department_outlined)),
        const SizedBox(width:10),Expanded(child:StatCard(label:'Total this week',value:'${number(total)} mL',icon:Icons.water_drop_outlined,color:Colors.white)),
      ]),
      SparkBarChart(values:c.week.map((d)=>c.sum(dayKey(d))).toList(),labels:const ['M','T','W','T','F','S','S'],target:c.dailyGoal),
      OutlinedButton.icon(onPressed:history,icon:const Icon(Icons.history_rounded),label:Text(tr(context,'View history'))),
    ]);
  }
}
