import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'theme.dart';
import 'localization.dart';

/// Frosted shared surfaces. Use [blur] on hero/auth/grouped/navigation panels,
/// not on every scrolling list item, to avoid excessive compositing work.
class Surface extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final bool blur;
  const Surface({
    super.key, required this.child, this.color=Colors.white,
    this.padding=const EdgeInsets.all(16), this.onTap,
    this.radius=23, this.blur=false,
  });

  @override Widget build(BuildContext context) {
    final rounded=BorderRadius.circular(radius);
    final bool neutral=color==Colors.white;
    final tint=neutral?SiplyColors.lavenderLight:color;
    // A common composition across cards: softly translucent white with a
    // subtle tinted lower edge. No opaque white blocks over the backdrop.
    final glass=Material(
      color:Colors.transparent,
      child:Ink(
        decoration:BoxDecoration(
          borderRadius:rounded,
          gradient:LinearGradient(
            begin:Alignment.topLeft,end:Alignment.bottomRight,
            colors:[
              Colors.white.withOpacity(.82),
              Color.lerp(Colors.white,tint,.58)!.withOpacity(neutral ? .56 : .73),
            ],
          ),
          border:Border.all(color:SiplyColors.glassEdge,width:1.35),
        ),
        child:onTap==null
          ?Padding(padding:padding,child:child)
          :InkWell(onTap:onTap,borderRadius:rounded,child:Padding(padding:padding,child:child)),
      ),
    );
    return DecoratedBox(
      decoration:BoxDecoration(
        borderRadius:rounded,
        boxShadow:const [
          BoxShadow(color:SiplyColors.shadow,blurRadius:24,spreadRadius:-5,offset:Offset(0,8)),
        ],
      ),
      child:ClipRRect(
        borderRadius:rounded,
        child:blur?BackdropFilter(filter:ui.ImageFilter.blur(sigmaX:12,sigmaY:12),child:glass):glass,
      ),
    );
  }
}

/// Keeps the existing action order while presenting related settings as one card.
class ActionGroup extends StatelessWidget {
  final List<Widget> children;
  const ActionGroup({super.key,required this.children});
  @override Widget build(BuildContext context)=>Surface(
    blur:true,padding:EdgeInsets.zero,
    child:Column(children:[
      for(var i=0;i<children.length;i++) ...[
        if(i>0) const Padding(
          padding:EdgeInsets.only(left:72,right:16),
          child:Divider(height:1,thickness:.7,color:SiplyColors.border),
        ),
        children[i],
      ],
    ]),
  );
}

class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key,required this.children});
  @override Widget build(BuildContext context)=>SingleChildScrollView(
    padding:const EdgeInsets.fromLTRB(20,12,20,28),
    child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        for(int i=0;i<children.length;i++) ...[if(i>0) const SizedBox(height:16),children[i]],
      ]))),
  );
}

class Heading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const Heading(this.title,{super.key,this.subtitle});
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(tr(context,title),style:Theme.of(context).textTheme.headlineMedium),
    if(subtitle!=null) ...[const SizedBox(height:5),Text(subtitle!,style:Theme.of(context).textTheme.bodySmall)],
  ]);
}

class ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool embedded;
  const ActionRow({
    super.key, required this.icon, required this.title, this.subtitle,
    this.trailing, this.onTap, this.embedded=false,
  });

  @override Widget build(BuildContext context){
    final row=Row(children:[
      IconTile(icon:icon,size:44),
      const SizedBox(width:13),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(tr(context,title),style:Theme.of(context).textTheme.titleMedium),
        if(subtitle!=null) Text(subtitle!,style:Theme.of(context).textTheme.bodySmall),
      ])),
      trailing??const Icon(Icons.chevron_right_rounded,color:SiplyColors.primary,size:21),
    ]);
    const padding=EdgeInsets.symmetric(horizontal:15,vertical:13);
    return embedded
      ?InkWell(onTap:onTap,child:Padding(padding:padding,child:row))
      :Surface(onTap:onTap,padding:padding,child:row);
  }
}

class StatCard extends StatelessWidget {
  final String label,value;
  final IconData icon;
  final Color color;
  const StatCard({super.key,required this.label,required this.value,required this.icon,this.color=Colors.white});
  @override Widget build(BuildContext context)=>Surface(color:color,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    IconTile(icon:icon,size:38),const SizedBox(height:10),
    Text(value,style:Theme.of(context).textTheme.titleLarge),Text(tr(context,label),style:Theme.of(context).textTheme.bodySmall),
  ]));
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title,subtitle;
  const EmptyState({super.key,required this.icon,required this.title,required this.subtitle});
  @override Widget build(BuildContext context)=>Surface(child:Column(children:[
    IconTile(icon:icon,size:58),
    const SizedBox(height:12),Text(tr(context,title),style:Theme.of(context).textTheme.titleMedium,textAlign:TextAlign.center),
    const SizedBox(height:5),Text(subtitle,style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center),
  ]));
}

/// A softly tinted icon container used in settings, insights and empty states.
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const IconTile({super.key,required this.icon,this.size=44,this.color});
  @override Widget build(BuildContext context) {
    // An icon does not get a different accent merely because of its meaning.
    // Only an explicit success indicator may request the mint tint.
    final base=color??SiplyColors.lavenderLight;
    return Container(
      width:size,height:size,
      decoration:BoxDecoration(
        gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
          colors:[Color.lerp(Colors.white,base,.60)!,Color.lerp(base,base==SiplyColors.mintLight?SiplyColors.mint:base==SiplyColors.blueLight?SiplyColors.blue:SiplyColors.lavender,.45)!]),
        borderRadius:BorderRadius.circular(size*.32),border:Border.all(color:Colors.white.withOpacity(.8),width:1),
      ),
      child:Icon(icon,size:size*.48,color:base==SiplyColors.mintLight?SiplyColors.mintInk:SiplyColors.primaryDark),
    );
  }
}

class Mascot extends StatelessWidget {
  final double size;
  const Mascot({super.key,this.size=100});
  @override Widget build(BuildContext context)=>Semantics(label:'Siply water drop mascot',image:true,
    child:SizedBox(width:size,height:size,child:CustomPaint(painter:DropPainter())));
}

/// The original Siply droplet, refreshed with glass-like shading.
class DropPainter extends CustomPainter {
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/100,size.height/100);
    final path=Path()..moveTo(50,5)..cubicTo(45,23,16,42,16,64)
      ..cubicTo(16,84,30,96,50,96)..cubicTo(70,96,84,84,84,64)
      ..cubicTo(84,42,55,23,50,5)..close();
    canvas.drawOval(const Rect.fromLTWH(25,91,50,8),Paint()..color=SiplyColors.primary.withOpacity(.12)..maskFilter=const MaskFilter.blur(BlurStyle.normal,3));
    canvas.drawShadow(path,SiplyColors.primary.withOpacity(.23),6,false);
    canvas.drawPath(path,Paint()..shader=const LinearGradient(
      begin:Alignment.topLeft,end:Alignment.bottomRight,
      colors:[Color(0xFFF1FAFF),Color(0xFFAEDFED),Color(0xFFBFEADB),Color(0xFFB9A9E2)],
      stops:[0,.44,.71,1],
    ).createShader(const Rect.fromLTWH(0,0,100,100)));
    canvas.save(); canvas.clipPath(path);
    canvas.drawOval(const Rect.fromLTWH(19,12,49,70),Paint()..shader=RadialGradient(
      colors:[Colors.white.withOpacity(.72),Colors.white.withOpacity(0)],
    ).createShader(const Rect.fromLTWH(19,12,49,70)));
    canvas.drawPath(Path()..moveTo(29,46)..quadraticBezierTo(39,24,49,16),
      Paint()..style=PaintingStyle.stroke..color=Colors.white.withOpacity(.85)..strokeWidth=3.5..strokeCap=StrokeCap.round);
    canvas.drawOval(const Rect.fromLTWH(28,47,9,18),Paint()..color=Colors.white.withOpacity(.85));
    canvas.drawCircle(const Offset(33,42),2.5,Paint()..color=Colors.white.withOpacity(.85));
    canvas.restore();
    canvas.drawPath(path,Paint()..style=PaintingStyle.stroke..strokeWidth=1.45..color=const Color(0xFF8A9FC6).withOpacity(.83));
    final eye=Paint()..color=SiplyColors.ink;
    canvas.drawOval(const Rect.fromLTWH(38,65,6.4,8),eye);
    canvas.drawOval(const Rect.fromLTWH(57,65,6.4,8),eye);
    canvas.drawCircle(const Offset(40,67),1.3,Paint()..color=Colors.white);
    canvas.drawCircle(const Offset(59,67),1.3,Paint()..color=Colors.white);
    canvas.drawArc(const Rect.fromLTWH(44,69,12,10),0,math.pi,false,Paint()..color=SiplyColors.ink..strokeWidth=2.2..strokeCap=StrokeCap.round..style=PaintingStyle.stroke);
    canvas.drawOval(const Rect.fromLTWH(27,75,10,4.2),Paint()..color=SiplyColors.rose.withOpacity(.92));
    canvas.drawOval(const Rect.fromLTWH(64,75,10,4.2),Paint()..color=SiplyColors.rose.withOpacity(.92));
    canvas.restore();
  }
  @override bool shouldRepaint(covariant DropPainter oldDelegate)=>false;
}

/// Brand mark with a finite float-in and soft orbit detail (not a loading bar).
class BrandEmblem extends StatelessWidget {
  final double size;
  const BrandEmblem({super.key,this.size=150});
  @override Widget build(BuildContext context){
    final reduced=MediaQuery.of(context).disableAnimations;
    return SizedBox(width:size,height:size,child:TweenAnimationBuilder<double>(
      tween:Tween<double>(begin:0,end:1),duration:Duration(milliseconds:reduced?0:850),
      curve:Curves.easeOutCubic,
      builder:(context,t,child)=>Stack(alignment:Alignment.center,children:[
        Positioned.fill(child:CustomPaint(painter:_EmblemPainter(t))),
        Transform.translate(offset:Offset(0,10*(1-t)),child:Transform.scale(scale:.91+.09*t,child:child)),
      ]),
      child:Mascot(size:size*.72),
    ));
  }
}

class _EmblemPainter extends CustomPainter {
  final double t;
  _EmblemPainter(this.t);
  @override void paint(Canvas canvas,Size size){
    final c=size.center(Offset.zero),r=size.width*.43;
    final rect=Rect.fromCircle(center:c,radius:r);
    canvas.drawCircle(c,r,Paint()..shader=const LinearGradient(
      begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[SiplyColors.lavenderLight,SiplyColors.blueLight,SiplyColors.mintLight],
    ).createShader(rect));
    canvas.drawCircle(c,r,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=Colors.white);
    canvas.save();canvas.translate(c.dx,c.dy);canvas.rotate(-.33);
    canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:r*2.45,height:r*1.45),Paint()..style=PaintingStyle.stroke..strokeWidth=1.3..color=Colors.white.withOpacity(.95));
    canvas.restore();
    for(final b in [(const Offset(.16,.27),.040,SiplyColors.blueLight),(const Offset(.82,.73),.031,SiplyColors.lavenderLight)]){
      final center=Offset(size.width*b.$1.dx,size.height*b.$1.dy+5*(1-t));
      canvas.drawCircle(center,size.width*b.$2,Paint()..color=b.$3);
      canvas.drawCircle(center,size.width*b.$2,Paint()..color=Colors.white.withOpacity(.85)..style=PaintingStyle.stroke..strokeWidth=1.3);
    }
  }
  @override bool shouldRepaint(covariant _EmblemPainter old)=>old.t!=t;
}

class WaterCup extends StatelessWidget {
  final double progress,height;
  final String design,colorName;
  const WaterCup({super.key,required this.progress,this.height=224,this.design='Cup',this.colorName=''});
  @override Widget build(BuildContext context){
    final reduced=MediaQuery.of(context).disableAnimations;
    return Semantics(
      label:'${(progress*100).round()} percent of daily goal',
      child:TweenAnimationBuilder<double>(
        tween:Tween<double>(end:progress.clamp(0.0,1.0).toDouble()),
        duration:Duration(milliseconds:reduced?0:880),curve:Curves.easeOutCubic,
        builder:(_,v,__)=>SizedBox(height:height,width:height*.91,
          child:CustomPaint(painter:CupPainter(v,design,colorName))),
      ),
    );
  }
}

class CupPainter extends CustomPainter {
  final double progress;
  final String design,colorName;
  CupPainter(this.progress,this.design,this.colorName);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/210,size.height/235);
    final tumbler=design=='Tumbler'||design=='Mint tumbler';
    final picked=colorName.isEmpty?(design=='Mint tumbler'?'Mint':design=='Lavender cup'?'Lavender':'Blue'):colorName;
    final color=picked=='Mint'?SiplyColors.mint:picked=='Lavender'?SiplyColors.lavender:picked=='Rose'?SiplyColors.rose:SiplyColors.blue;
    final deeper=picked=='Mint'?const Color(0xFF73C2B1):picked=='Lavender'?const Color(0xFFAA96DB):picked=='Rose'?const Color(0xFFE9A9BF):const Color(0xFF7DBBD9);
    final outline=Color.lerp(SiplyColors.primary,color,.50)!;
    final left=tumbler?48.0:27.0,right=210-left;
    final cup=Path()..moveTo(left,37)..lineTo(right,37)
      ..lineTo(tumbler?right-5:158,194)..quadraticBezierTo(155,213,140,213)
      ..lineTo(70,213)..quadraticBezierTo(55,213,52,194)..close();
    final aura=Rect.fromCircle(center:const Offset(105,117),radius:101);
    canvas.drawCircle(const Offset(105,117),101,Paint()..shader=RadialGradient(
      colors:[color.withOpacity(.36),Colors.white.withOpacity(0)],
    ).createShader(aura));
    canvas.drawOval(const Rect.fromLTWH(44,217,122,11),Paint()..color=SiplyColors.primary.withOpacity(.17)..maskFilter=const MaskFilter.blur(BlurStyle.normal,5));
    canvas.drawShadow(cup,SiplyColors.primary.withOpacity(.17),8,false);
    final bodyRect=const Rect.fromLTWH(24,30,162,186);
    canvas.drawPath(cup,Paint()..shader=LinearGradient(
      colors:[Colors.white.withOpacity(.9),const Color(0xFFF7FCFF).withOpacity(.42),Colors.white.withOpacity(.84)],
      stops:const [0,.55,1],
    ).createShader(bodyRect));
    canvas.save();canvas.clipPath(cup);
    if(progress>0){
      final y=213-176*progress;
      final amp=math.min(8.0,math.min(progress,1-progress)*80+1.5);
      // Wave shape responds smoothly as the recorded amount changes.
      final slosh=math.sin(progress*16)*amp;
      final water=Path()..moveTo(12,y)
        ..cubicTo(45,y-amp,75,y+slosh,105,y)
        ..cubicTo(135,y-amp,165,y+amp,198,y)
        ..lineTo(198,218)..lineTo(12,218)..close();
      canvas.drawPath(water,Paint()..shader=LinearGradient(
        begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[Color.lerp(color,Colors.white,.22)!,color,deeper],
      ).createShader(Rect.fromLTWH(0,y,210,math.max(1.0,219-y))));
      canvas.drawPath(Path()..moveTo(14,y+5)..cubicTo(48,y+amp+7,78,y-amp+6,105,y+7)..cubicTo(143,y+amp,172,y-amp+7,199,y+5),
        Paint()..color=Colors.white.withOpacity(.56)..style=PaintingStyle.stroke..strokeWidth=2);
      // A few restrained bubbles inside the glass, never outside the water.
      for(final bubble in [(64.0,.69,4.0),(132.0,.46,3.0),(91.0,.23,2.7),(144.0,.82,4.6)]){
        final by=y+(213-y)*bubble.$2;
        if(by>y+10&&by<208){
          canvas.drawCircle(Offset(bubble.$1,by),bubble.$3,Paint()..color=Colors.white.withOpacity(.55)..style=PaintingStyle.stroke..strokeWidth=1.2);
        }
      }
    }
    for(var i=0;i<4;i++){
      final y=68.0+i*35;
      canvas.drawLine(Offset(right-24,y),Offset(right-12,y),Paint()..color=outline.withOpacity(.55)..strokeWidth=2..strokeCap=StrokeCap.round);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left+12,48,9,139),const Radius.circular(6)),Paint()..shader=LinearGradient(
      begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.white.withOpacity(.86),Colors.white.withOpacity(.18)],
    ).createShader(Rect.fromLTWH(left+12,48,9,139)));
    canvas.restore();
    canvas.drawPath(cup,Paint()..style=PaintingStyle.stroke..strokeWidth=2.3..strokeJoin=StrokeJoin.round..color=outline);
    canvas.drawOval(Rect.fromLTWH(left,29,right-left,17),Paint()..shader=const LinearGradient(
      begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.white,Color(0xFFE9EAF9)],
    ).createShader(Rect.fromLTWH(left,29,right-left,17)));
    canvas.drawOval(Rect.fromLTWH(left,29,right-left,17),Paint()..style=PaintingStyle.stroke..strokeWidth=1.7..color=outline);
    if(tumbler){
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left-5,24,right-left+10,15),const Radius.circular(8)),Paint()..color=outline);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left-3,24,right-left+6,8),const Radius.circular(5)),Paint()..color=Color.lerp(outline,Colors.white,.34)!);
      canvas.drawLine(const Offset(130,24),const Offset(141,5),Paint()..color=outline..strokeWidth=7..strokeCap=StrokeCap.round);
    }
    if(design=='Lavender cup'||design=='Mint tumbler'){
      canvas.drawCircle(const Offset(105,130),15,Paint()..color=Colors.white.withOpacity(.8));
      final star=Path()..moveTo(105,121)..lineTo(108,127)..lineTo(115,130)..lineTo(108,133)..lineTo(105,140)..lineTo(102,133)..lineTo(95,130)..lineTo(102,127)..close();
      canvas.drawPath(star,Paint()..color=outline);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant CupPainter old)=>old.progress!=progress||old.design!=design||old.colorName!=colorName;
}

String fmtTime(BuildContext context,int minutes)=>TimeOfDay(hour:minutes~/60,minute:minutes%60).format(context);
String shortDate(DateTime d)=>'${d.day} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month-1]} ${d.year}';
String number(int n)=>n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(m)=>',');
Future<int?> chooseTime(BuildContext context,int current) async {
  final value=await showTimePicker(context:context,initialTime:TimeOfDay(hour:current~/60,minute:current%60));
  return value==null?null:value.hour*60+value.minute;
}

class SparkBarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final int target;
  const SparkBarChart({super.key,required this.values,required this.labels,required this.target});
  @override Widget build(BuildContext context) {
    final maxValue=math.max(1,math.max(target,values.fold<int>(0,(a,b)=>math.max(a,b))));
    final summary=List.generate(values.length,(i)=>'${labels[i]}: ${values[i]} mL').join(', ');
    final textScale=MediaQuery.textScalerOf(context).scale(12)/12;
    final extraHeight=42.0*(textScale-1).clamp(0.0,3.0).toDouble();
    return Semantics(label:'Water intake chart. $summary',
      child:Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.bar_chart_rounded,color:SiplyColors.primary),const SizedBox(width:6),Text(tr(context,'Intake (mL)'),style:Theme.of(context).textTheme.titleMedium)]),
        const SizedBox(height:12),
        SizedBox(height:142+extraHeight,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:List.generate(values.length,(i)=>Expanded(child:Padding(
          padding:const EdgeInsets.symmetric(horizontal:3),child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
            if(values.length<=7) FittedBox(fit:BoxFit.scaleDown,child:Text(values[i].toString(),style:const TextStyle(fontSize:9,color:SiplyColors.muted))),
            const SizedBox(height:4),
            TweenAnimationBuilder<double>(
              tween:Tween<double>(begin:4,end:math.max(4.0,102*values[i]/maxValue)),
              duration:Duration(milliseconds:MediaQuery.of(context).disableAnimations?0:520),
              curve:Curves.easeOutCubic,
              builder:(_,h,__)=>Container(height:h,width:double.infinity,decoration:BoxDecoration(
                gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
                  colors:values[i]>=target?[SiplyColors.mint,const Color(0xFF9CD8C7)]:[SiplyColors.blue,const Color(0xFFB8ACE9)]),
                borderRadius:BorderRadius.circular(8),
              )),
            ),
            const SizedBox(height:5),FittedBox(fit:BoxFit.scaleDown,child:Text(labels[i],maxLines:1,style:const TextStyle(fontSize:10,color:SiplyColors.muted))),
          ]),
        ))))),
      ])),
    );
  }
}
