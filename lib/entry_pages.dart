import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'controller.dart';
import 'models.dart';
import 'theme.dart';
import 'localization.dart';
import 'widgets.dart';

class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  const SplashPage({super.key,required this.onDone});
  @override State<SplashPage> createState()=>_SplashPageState();
}
class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController motion;
  bool started=false;
  @override void initState(){
    super.initState();
    motion=AnimationController(vsync:this,duration:const Duration(milliseconds:2100))
      ..addStatusListener((status){if(status==AnimationStatus.completed&&mounted)widget.onDone();});
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(started)return;
    started=true;
    if(MediaQuery.of(context).disableAnimations){
      WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)widget.onDone();});
    }else{motion.forward();}
  }
  @override void dispose(){motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(body:Container(
    decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFECE7F9),Color(0xFFEFF2FA),Color(0xFFE6F3EF)])),
    child:SafeArea(child:LayoutBuilder(builder:(_,box)=>AnimatedBuilder(animation:motion,builder:(_,__){
      final t=motion.value;
      final drop=Curves.easeIn.transform((t/.38).clamp(0.0,1.0).toDouble());
      final ripple=((t-.34)/.29).clamp(0.0,1.0).toDouble();
      final logo=((t-.50)/.26).clamp(0.0,1.0).toDouble();
      return SizedBox.expand(child:Stack(alignment:Alignment.center,children:[
        if(t<.52) Positioned(top:math.max(0,(box.maxHeight*.43-35)*drop),child:Opacity(opacity:(1-ripple).clamp(0.0,1.0).toDouble(),child:const Mascot(size:54))),
        if(t>.34&&t<.69) Positioned(top:box.maxHeight*.46,child:Opacity(opacity:1-ripple,child:Container(width:32+210*ripple,height:9+60*ripple,decoration:BoxDecoration(border:Border.all(color:SiplyColors.primary,width:2),borderRadius:BorderRadius.circular(150))))),
        Opacity(opacity:logo,child:Transform.scale(scale:.78+.22*logo,child:Column(mainAxisSize:MainAxisSize.min,children:[
          const BrandEmblem(size:162),const SizedBox(height:12),Text('Siply',style:Theme.of(context).textTheme.displaySmall?.copyWith(fontSize:46,color:SiplyColors.primaryDark)),
        ]))),
      ]));
    }))),
  ));
}

class AuthPage extends StatefulWidget {
  final SiplyController controller;
  const AuthPage({super.key,required this.controller});
  @override State<AuthPage> createState()=>_AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final form=GlobalKey<FormState>();
  final name=TextEditingController(),email=TextEditingController(),password=TextEditingController(),confirm=TextEditingController();
  String mode='login'; bool obscure=true,working=false;
  @override void dispose(){name.dispose();email.dispose();password.dispose();confirm.dispose();super.dispose();}
  void change(String m){setState((){mode=m;password.clear();confirm.clear();});}
  String? validateEmail(String? value)=>RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim()??'')?null:'Enter a valid email address';
  Future<void> enter({String? guest}) async{
    if(working)return;
    if(guest==null&&!(form.currentState?.validate()??false))return;
    if(mode=='reset'&&guest==null){
      await showDialog<void>(context:context,builder:(_)=>AlertDialog(title:const Text('Reset password'),content:const Text('This is a frontend preview. No email is sent until your team connects Firebase Authentication.'),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('OK'))]));
      if(mounted)change('login');return;
    }
    setState(()=>working=true);
    try {
      await widget.controller.open(guest??email.text.trim().toLowerCase(),name:guest=='google-demo'?'Google demo user':guest=='guest'?'Guest':mode=='register'?name.text.trim():null);
    } catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Unable to open the local preview. Try again.')));}
    finally {if(mounted)setState(()=>working=false);}
  }
  @override Widget build(BuildContext context){
    final registration=mode=='register',reset=mode=='reset',login=mode=='login';
    return Scaffold(body:SafeArea(child:LayoutBuilder(builder:(context,box){
      final compact=box.maxHeight<650;
      return SingleChildScrollView(
        padding:EdgeInsets.fromLTRB(20,compact?12:28,20,24),
        keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
        child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:446),
          child:TweenAnimationBuilder<double>(
            tween:Tween<double>(begin:0,end:1),
            duration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:470),
            curve:Curves.easeOutCubic,
            builder:(context,t,child)=>Opacity(opacity:t,child:Transform.translate(offset:Offset(0,12*(1-t)),child:child)),
            child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(!login) Align(alignment:Alignment.centerLeft,child:IconButton(onPressed:()=>change('login'),icon:const Icon(Icons.arrow_back_rounded),tooltip:'Back to login')),
      if(login) ...[
        Center(child:BrandEmblem(size:compact?112:154)),
        const SizedBox(height:4),
        Text('Siply',textAlign:TextAlign.center,style:Theme.of(context).textTheme.displaySmall?.copyWith(fontSize:44,fontWeight:FontWeight.w800,letterSpacing:-2.2,color:SiplyColors.primaryDark)),
      ]else Heading(registration?'Create account':'Reset password',subtitle:reset?'Enter your email address.':null),
      SizedBox(height:compact?18:24),
      Surface(
        blur:true,radius:27,
        padding:EdgeInsets.all(compact?16:22),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(registration)...[TextFormField(controller:name,decoration:const InputDecoration(labelText:'Name',prefixIcon:Icon(Icons.person_outline_rounded)),validator:(v)=>v==null||v.trim().isEmpty?'Enter your name':null),const SizedBox(height:12)],
      TextFormField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.mail_outline_rounded)),validator:validateEmail),
      if(!reset)...[
        const SizedBox(height:12),TextFormField(controller:password,obscureText:obscure,decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline_rounded),suffixIcon:IconButton(onPressed:()=>setState(()=>obscure=!obscure),icon:Icon(obscure?Icons.visibility_off_outlined:Icons.visibility_outlined),tooltip:'Show or hide password')),validator:(v)=>(v?.length??0)<6?'Use at least 6 characters':null),
      ],
      if(registration)...[const SizedBox(height:12),TextFormField(controller:confirm,obscureText:true,decoration:const InputDecoration(labelText:'Confirm password'),validator:(v)=>v!=password.text?'Passwords do not match':null)],
      if(login) Align(alignment:Alignment.centerRight,child:TextButton(onPressed:()=>change('reset'),child:const Text('Forgot password?'))),
      const SizedBox(height:12),
      FilledButton(onPressed:working?null:()=>enter(),child:Text(registration?'Create account':reset?'Send reset link':'Log in')),
      if(login)...[
        const SizedBox(height:12),OutlinedButton.icon(onPressed:working?null:()=>enter(guest:'google-demo'),icon:const Text('G',style:TextStyle(fontWeight:FontWeight.w900,fontSize:20,color:Color(0xFF4285F4))),label:const Text('Continue with Google')),
        const SizedBox(height:10),OutlinedButton(onPressed:working?null:()=>enter(guest:'guest'),child:const Text('Continue as guest')),
        Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[const Text('Don’t have an account?'),TextButton(onPressed:()=>change('register'),child:const Text('Register now'))]),
      ]else TextButton(onPressed:()=>change('login'),child:const Text('Back to login')),
        ]),
      ),
      const SizedBox(height:13),
      Text('Frontend preview • Authentication is simulated. Do not enter a real password.',textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
    ])),
    ))));
    })));

  }
}

class CupChoices extends StatelessWidget {
  final String selected;
  final bool premium;
  final ValueChanged<String> onChoose;
  final VoidCallback onLocked;
  const CupChoices({super.key,required this.selected,required this.premium,required this.onChoose,required this.onLocked});
  @override Widget build(BuildContext context){
    const designs=['Cup','Tumbler','Lavender cup','Mint tumbler'];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(int row=0;row<2;row++)...[
        if(row==1)...[const SizedBox(height:15),Text(tr(context,'Premium designs'),style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:9)],
        Row(children:List.generate(2,(col){
          final title=designs[row*2+col];final locked=row==1&&!premium;final active=selected==title;
          return Expanded(child:Padding(padding:EdgeInsets.only(right:col==0?6:0,left:col==1?6:0),child:Surface(
            color:active?SiplyColors.lavenderLight:Colors.white,padding:const EdgeInsets.all(12),onTap:locked?onLocked:()=>onChoose(title),
            child:Column(children:[
              Align(alignment:Alignment.centerRight,child:Icon(locked?Icons.lock_outline_rounded:active?Icons.check_circle_rounded:Icons.circle_outlined,size:20,color:SiplyColors.primary)),
              WaterCup(progress:.60,design:title,height:120),
              const SizedBox(height:4),Text(title,style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),
              Text(row==0?'Free':'Premium',style:Theme.of(context).textTheme.bodySmall),
            ]),
          )));
        })),
      ],
    ]);
  }
}

class OnboardingPage extends StatefulWidget {
  final SiplyController controller;
  const OnboardingPage({super.key,required this.controller});
  @override State<OnboardingPage> createState()=>_OnboardingPageState();
}
class _OnboardingPageState extends State<OnboardingPage> {
  int step=0;
  late final SiplyProfile draft;
  late final TextEditingController height,weight,goal;
  @override void initState(){
    super.initState();draft=SiplyProfile.fromMap(widget.controller.profile.toMap());
    height=TextEditingController(text:draft.height);weight=TextEditingController(text:draft.weight);goal=TextEditingController(text:draft.goal.toString());
  }
  @override void dispose(){height.dispose();weight.dispose();goal.dispose();super.dispose();}
  void message(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  Future<void> next({bool skip=false}) async{
    if(step==0 && draft.gender.isEmpty&&!skip){message('Choose an option or skip.');return;}
    if(step==1 && draft.birth.isEmpty&&!skip){message('Choose a date or skip.');return;}
    if(step==2||step==3){
      final field=step==2?height:weight;
      if(!skip&&field.text.trim().isNotEmpty){
        final value=double.tryParse(field.text);
        if(value==null||!value.isFinite||value<=0){message('Enter a valid positive number.');return;}
      }
      if(step==2)draft.height=skip?'':height.text.trim();
      if(step==3)draft.weight=skip?'':weight.text.trim();
    }
    if(step==7&&draft.exercise.isEmpty&&!skip){message('Choose an option or skip.');return;}
    if(step==8){final v=parseAmount(goal.text);if(v==null){message('Enter a valid daily goal in mL.');return;}draft.goal=v;}
    if(step==10){draft.complete=true;widget.controller.profile=draft;await widget.controller.save();return;}
    setState(()=>step++);
  }
  Widget options(List<String> list,String selected,ValueChanged<String> onSelect)=>Column(children:list.map((value)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Surface(
    color:selected==value?SiplyColors.lavenderLight:Colors.white,onTap:()=>setState(()=>onSelect(value)),
    child:Row(children:[Expanded(child:Text(value,style:Theme.of(context).textTheme.titleMedium)),Icon(selected==value?Icons.check_circle_rounded:Icons.circle_outlined,color:SiplyColors.primary)]),
  ))).toList());
  Widget timeField(String label,int current,ValueChanged<int> set)=>ActionRow(icon:Icons.schedule_rounded,title:label,subtitle:fmtTime(context,current),onTap:()async{final t=await chooseTime(context,current);if(t!=null&&mounted)setState(()=>set(t));});
  @override Widget build(BuildContext context) {
    final heads=['What is your gender?','When is your birthday?','What is your height?','What is your weight?','When do you wake up?','When do you sleep?','When do you eat?','How often do you exercise?','Your hydration goal','Choose your cup','All set!'];
    final sub=['Choose the option that suits you.','Used for age and a private birthday greeting only.','Enter your height in centimetres.','Enter your weight in kilograms.','A new tracking day starts at this time.','Reminders can be set around your routine.','Meal times are optional.','Select your usual weekly activity.','Set your own daily tracking target.','Choose the container shown on Home.','Your preferences are ready.'];
    Widget body;
    switch(step){
      case 0:body=options(['Male','Female','Prefer not to say'],draft.gender,(x)=>draft.gender=x);break;
      case 1:body=ActionRow(icon:Icons.cake_outlined,title:'Birth date',subtitle:draft.birth.isEmpty?'Select a date':shortDate(DateTime.parse(draft.birth)),onTap:()async{
        final now=DateTime.now();final date=await showDatePicker(context:context,initialDate:DateTime.tryParse(draft.birth)??DateTime(now.year-20,now.month,now.day),firstDate:DateTime(1900),lastDate:now);
        if(date!=null&&mounted)setState(()=>draft.birth=dayKey(date));
      });break;
      case 2:body=TextField(controller:height,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Height',suffixText:'cm'));break;
      case 3:body=TextField(controller:weight,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Weight',suffixText:'kg'));break;
      case 4:body=timeField('Wake-up time',draft.wake,(x){draft.wake=x;draft.reminderStart=x;});break;
      case 5:body=timeField('Sleep time',draft.sleep,(x){draft.sleep=x;draft.reminderEnd=x;});break;
      case 6:body=Column(children:[timeField('Breakfast',draft.breakfast,(x)=>draft.breakfast=x),const SizedBox(height:10),timeField('Lunch',draft.lunch,(x)=>draft.lunch=x),const SizedBox(height:10),timeField('Dinner',draft.dinner,(x)=>draft.dinner=x)]);break;
      case 7:body=options(['Every day','4–6 days per week','1–3 days per week','Occasionally','Never'],draft.exercise,(x)=>draft.exercise=x);break;
      case 8:body=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Surface(color:SiplyColors.blueLight,child:Column(children:[const Icon(Icons.water_drop_rounded,size:42,color:SiplyColors.primary),const SizedBox(height:6),Text('Daily goal',style:Theme.of(context).textTheme.titleMedium),Text('Set your own target',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:5),Text('AI recommendations are not connected in this frontend preview.',style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center)])),
        const SizedBox(height:14),TextField(controller:goal,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Daily goal',suffixText:'mL')),
      ]);break;
      case 9:body=CupChoices(selected:draft.cup,premium:draft.premium,onChoose:(x)=>setState(()=>draft.cup=x),onLocked:()=>message('Premium designs unlock in the Premium preview after setup.'));break;
      default:body=Column(children:[const Mascot(size:104),const SizedBox(height:10),Text('${number(draft.goal)} mL daily goal',style:Theme.of(context).textTheme.titleLarge),WaterCup(progress:.52,design:draft.cup,height:200)]);
    }
    return Scaffold(body:SafeArea(child:PageBody(key:ValueKey('ob-$step'),children:[
      Row(children:[
        IconButton(onPressed:()async{if(step>0)setState(()=>step--);else await widget.controller.logout();},icon:const Icon(Icons.arrow_back_rounded),tooltip:'Back'),
        const Spacer(),Text(step<8?'Step ${step+1} of 8':'Setup ${step-7} of 3',style:Theme.of(context).textTheme.bodySmall),
      ]),
      Row(children:List.generate(8,(i)=>Expanded(child:Container(height:5,margin:const EdgeInsets.only(right:4),decoration:BoxDecoration(color:i<=step?SiplyColors.primary:SiplyColors.border,borderRadius:BorderRadius.circular(5)))))),
      Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
        IconTile(size:64,color:SiplyColors.lavenderLight,
          icon:const [Icons.person_outline_rounded,Icons.cake_outlined,Icons.height_rounded,Icons.monitor_weight_outlined,Icons.wb_sunny_outlined,Icons.bedtime_outlined,Icons.restaurant_outlined,Icons.directions_run_rounded,Icons.flag_outlined,Icons.local_drink_outlined,Icons.check_circle_outline_rounded][step]),
        const SizedBox(width:14),
        Expanded(child:Heading(heads[step],subtitle:sub[step])),
      ]),
      const SizedBox(height:4),
      TweenAnimationBuilder<double>(
        key:ValueKey('step-motion-$step'),
        tween:Tween<double>(begin:0,end:1),
        duration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:300),
        curve:Curves.easeOutCubic,
        builder:(context,t,child)=>Opacity(opacity:t,child:Transform.translate(offset:Offset(10*(1-t),0),child:child)),
        child:body,
      ),const SizedBox(height:8),
      FilledButton(onPressed:()=>next(),child:Text(tr(context,step==10?'Start using Siply':step==8?'Confirm goal':step==9?'Continue':'Next'))),
      if(step<8)OutlinedButton(onPressed:()=>next(skip:true),child:Text(tr(context,'Skip for now'))),
    ])));
  }
}
