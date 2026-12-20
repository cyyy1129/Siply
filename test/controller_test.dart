import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siply/controller.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('guest preview supports local create/read/update/delete and reload',() async {
    SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    final c=SiplyController(prefs);
    await c.open('guest');
    c.profile.complete=true;
    await c.save();
    final time=DateTime.now();
    await c.write(ml:250,at:time);
    expect(c.total,250);
    final entry=c.recent.first;
    await c.write(old:entry,ml:400,at:time);
    expect(c.total,400);
    final reopened=SiplyController(prefs);
    await reopened.open('guest');
    expect(reopened.total,400);
    await reopened.delete(reopened.recent.first);
    expect(reopened.total,0);
    c.dispose();reopened.dispose();
  });
}
