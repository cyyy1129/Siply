import 'package:flutter_test/flutter_test.dart';
import 'package:siply/models.dart';
void main(){
  test('tracking day changes at wake-up time',(){
    expect(dayKey(trackingDay(DateTime(2026,12,19,7,29),450)),'2026-12-18');
    expect(dayKey(trackingDay(DateTime(2026,12,19,7,30),450)),'2026-12-19');
  });
  test('fasting windows support overnight periods',(){
    expect(inWindow(720,350,1150),isTrue);
    expect(inWindow(1150,350,1150),isFalse);
    expect(inWindow(60,1320,360),isTrue);
    expect(inWindow(720,1320,360),isFalse);
  });
  test('invalid water amounts rejected',(){
    expect(parseAmount('0'),isNull);
    expect(parseAmount('-10'),isNull);
    expect(parseAmount('abc'),isNull);
    expect(parseAmount('250'),250);
  });
  test('Ramadan is seasonal and custom fasting remains available',(){
    final p=SiplyProfile()..ramadan=true..ramadanStart='2026-03-01'..ramadanEnd='2026-03-30';
    expect(p.inRamadan(DateTime(2026,3,30)),isTrue);
    expect(p.fastingMode(DateTime(2026,4,1)),isFalse);
    p.fasting=true;
    expect(p.fastingMode(DateTime(2026,4,1)),isTrue);
  });
  test('model round-trip preserves profile and entries',(){
    final p=SiplyProfile()..name='Preview'..goal=1750..premium=true;
    p.checkIns.add('2026-12-19');p.dayGoals['2026-12-19']=1750;
    final restored=SiplyProfile.fromMap(p.toMap());
    expect(restored.name,'Preview');expect(restored.goal,1750);expect(restored.premium,isTrue);
    expect(restored.checkIns,contains('2026-12-19'));
    final e=WaterEntry(id:'demo',ml:250,at:DateTime(2026,12,19,8),day:'2026-12-19');
    final r=WaterEntry.fromMap(e.toMap());expect(r.ml,250);expect(r.day,e.day);expect(r.at,e.at);
  });
}
