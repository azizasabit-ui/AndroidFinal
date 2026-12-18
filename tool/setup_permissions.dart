// LW13: adds the native permissions to the generated platform folders.
//
// Run ONCE after `flutter create .`   (from the project root):
//     dart tool/setup_permissions.dart
//
// It is safe to run again: nothing is added twice.
import 'dart:io';

const androidPermissions = [
  'android.permission.CAMERA',
  'android.permission.ACCESS_FINE_LOCATION',
  'android.permission.ACCESS_COARSE_LOCATION',
  'android.permission.READ_MEDIA_IMAGES',
];

const iosKeys = {
  'NSCameraUsageDescription':
      'Threadly uses the camera to take photos for your diary.',
  'NSPhotoLibraryUsageDescription':
      'Threadly lets you choose photos from your library for the diary.',
  'NSLocationWhenInUseUsageDescription':
      'Threadly uses your location to geotag diary photos.',
};

void main() {
  _patchAndroid();
  _patchAndroidDeepLink();
  _patchIosPlist();
  _patchIosDeepLink();
  _patchIosPodfile();
  stdout.writeln('\nDone. Now run: flutter pub get && flutter run');
}

void _patchAndroid() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stdout.writeln('! android/ not found. Run "flutter create ." first.');
    return;
  }
  var text = file.readAsStringSync();
  final lines = <String>[];

  for (final p in androidPermissions) {
    if (!text.contains('"$p"')) {
      lines.add('    <uses-permission android:name="$p"/>');
    }
  }
  if (!text.contains('READ_EXTERNAL_STORAGE')) {
    // gallery access on Android 12 and older
    lines.add('    <uses-permission '
        'android:name="android.permission.READ_EXTERNAL_STORAGE" '
        'android:maxSdkVersion="32"/>');
  }
  if (!text.contains('android.hardware.camera')) {
    lines.add('    <uses-feature android:name="android.hardware.camera" '
        'android:required="false"/>');
  }

  if (lines.isEmpty) {
    stdout.writeln('= AndroidManifest.xml already configured.');
    return;
  }
  final block = lines.join('\n');
  text = text.replaceFirstMapped(
    RegExp(r'^[ \t]*<application', multiLine: true),
    (m) => '$block\n\n${m[0]}',
  );
  file.writeAsStringSync(text);
  stdout.writeln('+ AndroidManifest.xml: added ${lines.length} line(s).');
}

void _patchIosPlist() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) {
    stdout.writeln('! ios/ not found. Run "flutter create ." first.');
    return;
  }
  var text = file.readAsStringSync();
  final buffer = StringBuffer();
  var added = 0;
  iosKeys.forEach((key, description) {
    if (!text.contains('<key>$key</key>')) {
      buffer.writeln('\t<key>$key</key>');
      buffer.writeln('\t<string>$description</string>');
      added++;
    }
  });
  if (added == 0) {
    stdout.writeln('= Info.plist already configured.');
    return;
  }
  final i = text.lastIndexOf('</dict>');
  text = text.substring(0, i) + buffer.toString() + text.substring(i);
  file.writeAsStringSync(text);
  stdout.writeln('+ Info.plist: added $added key(s).');
}

void _patchIosPodfile() {
  final file = File('ios/Podfile');
  if (!file.existsSync()) {
    stdout.writeln('i ios/Podfile does not exist yet (it is created on the '
        'first iOS build). Re-run this script after that, or see README.');
    return;
  }
  var text = file.readAsStringSync();
  if (text.contains('PERMISSION_CAMERA')) {
    stdout.writeln('= Podfile already configured.');
    return;
  }
  const anchor = 'flutter_additional_ios_build_settings(target)';
  if (!text.contains(anchor)) {
    stdout.writeln('! Podfile has no post_install block, edit it by hand '
        '(see README).');
    return;
  }
  text = text.replaceFirst(anchor, r'''flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= [
        '$(inherited)',
        'PERMISSION_CAMERA=1',
        'PERMISSION_LOCATION=1',
        'PERMISSION_PHOTOS=1',
      ]
    end''');
  file.writeAsStringSync(text);
  stdout.writeln('+ Podfile: enabled camera / location / photos permissions.');
}

/// Deep link  narxoz://store/product/{id}  (Android)
void _patchAndroidDeepLink() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) return;
  var text = file.readAsStringSync();
  if (text.contains('android:scheme="narxoz"')) {
    stdout.writeln('= Deep link already configured (Android).');
    return;
  }
  const block = '''
            <!-- Deep link: narxoz://store/product/{id} -->
            <meta-data android:name="flutter_deeplinking_enabled" android:value="true"/>
            <intent-filter>
                <action android:name="android.intent.action.VIEW"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <category android:name="android.intent.category.BROWSABLE"/>
                <data android:scheme="narxoz" android:host="store"/>
            </intent-filter>
        ''';
  final i = text.indexOf('</activity>');
  if (i < 0) {
    stdout.writeln('! </activity> not found in AndroidManifest.xml');
    return;
  }
  text = text.substring(0, i) + block + text.substring(i);
  file.writeAsStringSync(text);
  stdout.writeln('+ AndroidManifest.xml: deep link narxoz://store/product/{id}');
}

/// Deep link  narxoz://store/product/{id}  (iOS)
void _patchIosDeepLink() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) return;
  var text = file.readAsStringSync();
  if (text.contains('<key>CFBundleURLTypes</key>')) {
    stdout.writeln('= Info.plist already has URL types.');
    return;
  }
  const block = '''\t<key>FlutterDeepLinkingEnabled</key>
\t<true/>
\t<key>CFBundleURLTypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>CFBundleURLName</key>
\t\t\t<string>kz.narxoz.threadly</string>
\t\t\t<key>CFBundleURLSchemes</key>
\t\t\t<array>
\t\t\t\t<string>narxoz</string>
\t\t\t</array>
\t\t</dict>
\t</array>
''';
  final i = text.lastIndexOf('</dict>');
  text = text.substring(0, i) + block + text.substring(i);
  file.writeAsStringSync(text);
  stdout.writeln('+ Info.plist: URL scheme narxoz://');
}
