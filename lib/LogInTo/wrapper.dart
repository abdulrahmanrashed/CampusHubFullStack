import 'package:campushub/HomePage/man/homepage.dart';
import 'package:campushub/LogInTo/login.dart';
import 'package:campushub/LogInTo/verify.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
class wrapper extends StatefulWidget {
  const wrapper({super.key});

  @override
  State<wrapper> createState() => _wrapperState();
}

class _wrapperState extends State<wrapper> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder(stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context,snapshot){
        if(snapshot.hasData){
          print(snapshot.hasData);
          if(snapshot.data!.emailVerified){
            return Homepage(currentUserId: snapshot.data!.uid);
          }else{
            return Verify();
          }
        }else{
          return Login();
        }
          }),
      
    );
  }
}
