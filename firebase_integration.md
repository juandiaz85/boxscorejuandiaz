Firebase integration (Flutter) - quick code snippets

1) Initialize Firebase in main.dart
   import 'package:firebase_core/firebase_core.dart';
   void main() async {
     WidgetsFlutterBinding.ensureInitialized();
     await Firebase.initializeApp();
     runApp(SoftScoreProVisualApp());
   }

2) Example Firestore usage
   import 'package:cloud_firestore/cloud_firestore.dart';
   final gamesCol = FirebaseFirestore.instance.collection('games');
   // Save game:
   await gamesCol.doc(game.id).set(game.toJson());
   // Listen to updates:
   gamesCol.snapshots().listen((snapshot) { ... });

3) Auth example (simple email/password)
   import 'package:firebase_auth/firebase_auth.dart';
   final auth = FirebaseAuth.instance;
   await auth.signInWithEmailAndPassword(email: email, password: pass);

Remember: Add google-services.json to android/app/ and add Firebase SDK Gradle plugin to android/build.gradle and apply plugin in android/app/build.gradle.
