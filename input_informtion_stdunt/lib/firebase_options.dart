import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAiJDVpReJ4el8NdhRH-cE-4DS9s2iaeZ8',
    appId: '1:450494292132:android:77f85c414f0f01e8078631',
    messagingSenderId: '450494292132',
    projectId: 'inputinformation-ac4be',
    storageBucket: 'inputinformation-ac4be.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC9B1AxVB4Rv1BARa5ab6jyThDEZezs3XY',
    appId: '1:450494292132:web:fd6af43f6cf6bf00078631',
    messagingSenderId: '450494292132',
    projectId: 'inputinformation-ac4be',
    authDomain: 'inputinformation-ac4be.firebaseapp.com',
    storageBucket: 'inputinformation-ac4be.firebasestorage.app',
    measurementId: 'G-CVZ65JXXHR',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDyPtAMET9dhzp2fN8FOWUyANVFBKWgmRI',
    appId: '1:450494292132:ios:6bd7264d62e0f42a078631',
    messagingSenderId: '450494292132',
    projectId: 'inputinformation-ac4be',
    storageBucket: 'inputinformation-ac4be.firebasestorage.app',
    iosClientId: '450494292132-lntbd5adn3p9ot7fv53vp1c8i7vg0kqq.apps.googleusercontent.com',
    iosBundleId: 'com.example.inputInformtionStdunt',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDyPtAMET9dhzp2fN8FOWUyANVFBKWgmRI',
    appId: '1:450494292132:ios:6bd7264d62e0f42a078631',
    messagingSenderId: '450494292132',
    projectId: 'inputinformation-ac4be',
    storageBucket: 'inputinformation-ac4be.firebasestorage.app',
    iosClientId: '450494292132-lntbd5adn3p9ot7fv53vp1c8i7vg0kqq.apps.googleusercontent.com',
    iosBundleId: 'com.example.inputInformtionStdunt',
  );

}