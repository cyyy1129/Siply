// Run once from project root: dart tool/setup_android.dart
// Creates the native Android runner using the installed Flutter SDK version.
import 'dart:io';

Future<void> main() async {
  final root=Directory.current;
  if(!File('${root.path}/pubspec.yaml').existsSync() || !File('${root.path}/lib/main.dart').existsSync()){
    stderr.writeln('Run this command from the siply project folder.');
    exitCode=1;return;
  }
  if(Directory('${root.path}/android').existsSync()){
    stdout.writeln('Android runner already exists. No files were overwritten.');
    return;
  }
  final temp=await Directory.systemTemp.createTemp('siply_android_');
  final generated=Directory('${temp.path}/siply');
  try{
    final result=await Process.run('flutter',[
      'create','--platforms=android','--org','com.siply','--project-name','siply','--no-pub',generated.path,
    ],runInShell:Platform.isWindows);
    stdout.write(result.stdout);
    if(result.exitCode!=0){stderr.write(result.stderr);exitCode=result.exitCode;return;}
    final from=Directory('${generated.path}/android');
    await copyTree(from,Directory('${root.path}/android'));
    final manifest=File('${root.path}/android/app/src/main/AndroidManifest.xml');
    if(manifest.existsSync()){
      final contents=await manifest.readAsString();
      await manifest.writeAsString(contents.replaceFirst('android:label="siply"','android:label="Siply"'));
    }
    final metadata=File('${generated.path}/.metadata');
    if(metadata.existsSync()&&!File('${root.path}/.metadata').existsSync()){
      await metadata.copy('${root.path}/.metadata');
    }
    final iconSource=Directory('${root.path}/tool/launcher_icons');
    if(iconSource.existsSync()){
      await for(final entry in iconSource.list()){
        if(entry is Directory){
          final name=entry.uri.pathSegments.where((s)=>s.isNotEmpty).last;
          final src=File('${entry.path}/ic_launcher.png');
          if(src.existsSync())await src.copy('${root.path}/android/app/src/main/res/$name/ic_launcher.png');
        }
      }
    }
    stdout.writeln('Android runner ready. Next: flutter pub get, flutter run.');
  } on ProcessException catch(e){stderr.writeln('Flutter command failed: ${e.message}. Install Flutter and add it to PATH.');exitCode=1;}
  finally{await temp.delete(recursive:true);}
}
Future<void> copyTree(Directory source,Directory destination)async{
  await destination.create(recursive:true);
  await for(final entry in source.list(followLinks:false)){
    final name=entry.uri.pathSegments.where((s)=>s.isNotEmpty).last;
    if(entry is Directory)await copyTree(entry,Directory('${destination.path}/$name'));
    if(entry is File)await entry.copy('${destination.path}/$name');
  }
}
