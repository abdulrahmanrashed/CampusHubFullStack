// import 'package:campushub/LogInTo/signup.dart';
// import 'package:campushub/LogInTo/wrapper.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
//
// class Verify extends StatefulWidget {
//   const Verify({super.key});
//
//   @override
//   State<Verify> createState() => _VerifyState();
// }
//
// class _VerifyState extends State<Verify> {
//   @override
//   void initState() {
//     // TODO: implement initState
//     sendverifylink();
//     super.initState();
//   }
//   sendverifylink()async{
//     final user=FirebaseAuth.instance.currentUser!;
//     await user.sendEmailVerification().then((value)=>{
//       Get.snackbar('Link sent', 'A link has been send to your email',margin: EdgeInsets.all(30),snackPosition: SnackPosition.BOTTOM),
//     });
//     reload();
//
//   }
//
//   // reload()async{
//   //   await FirebaseAuth.instance.currentUser!.reload().then((value)=>{Get.offAll(wrapper())});
//   //
//   // }
//
//   reload() async {
//     final user = FirebaseAuth.instance.currentUser!;
//
//     if (user.emailVerified) {
//       Get.offAll(wrapper());
//     } else {
//       await Future.delayed(Duration(seconds: 5));
//       await user.reload();
//       reload();
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         leading: IconButton(onPressed: (){
//           Navigator.push(context, MaterialPageRoute(builder: (context)=>Signup()));
//         }, icon: Icon(Icons.arrow_back)),
//         title: Text('verfication'),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(28.0),
//         child: Center(
//           child: Text('Open your email and click on the link provided to verify email & reload this page'),
//         ),
//       ),
//       floatingActionButton: FloatingActionButton(onPressed: (()=>reload()),
//       child: Icon(Icons.restart_alt_outlined),
//       ),
//     );
//   }
// }


import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:campushub/LogInTo/wrapper.dart';

class Verify extends StatefulWidget {
  const Verify({super.key});

  @override
  State<Verify> createState() => _VerifyState();
}

class _VerifyState extends State<Verify> {
  bool isEmailVerified = false;
  bool canResendEmail = false;
  int secondsRemaining = 60; // تم رفع المدة إلى 60 ثانية
  Timer? countdownTimer;

  @override
  void initState() {
    super.initState();
    isEmailVerified = FirebaseAuth.instance.currentUser!.emailVerified;

    if (!isEmailVerified) {
      sendVerificationEmail();
      // ملاحظة: دالة sendVerificationEmail هي اللي بتنادي startCooldown
    }
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    super.dispose();
  }

  // دالة العداد التنازلي
  void startCooldown() {
    // نلغي أي تايمر قديم شغال عشان ما يتداخلوا
    countdownTimer?.cancel();

    setState(() {
      canResendEmail = false;
      secondsRemaining = 60; // البدء من 60
    });

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsRemaining > 0) {
        setState(() {
          secondsRemaining--;
        });
      } else {
        setState(() {
          canResendEmail = true;
        });
        t.cancel();
      }
    });
  }

  Future sendVerificationEmail() async {
    try {
      final user = FirebaseAuth.instance.currentUser!;

      // نبدأ العداد فوراً لمنع الضغط المتكرر أثناء عملية الإرسال
      startCooldown();

      await user.sendEmailVerification();

      Get.snackbar(
        'Check your email',
        'Verification link sent to ${user.email}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.blue.withOpacity(0.1),
      );
    } catch (e) {
      // في حال فشل الإرسال (مثلاً بسبب الحظر)، نفعل الزر مرة ثانية
      setState(() => canResendEmail = true);
      countdownTimer?.cancel();

      Get.snackbar('Error', 'Too many requests. Please try again later.',
          backgroundColor: Colors.red.withOpacity(0.1));
    }
  }

  Future checkEmailVerified() async {
    await FirebaseAuth.instance.currentUser?.reload();
    if (FirebaseAuth.instance.currentUser!.emailVerified) {
      Get.offAll(() => const wrapper());
    } else {
      Get.snackbar('Notice', 'Email not verified yet. Please check your inbox.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.withOpacity(0.1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Icon(Icons.flutter_dash, color: Colors.blue, size: 30),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Verify your email",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(
              "Click the link we sent to your email to continue. If you don't see it, check your spam folder.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: checkEmailVerified,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: const Text("I've verified my email",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 20),

            TextButton(
              onPressed: canResendEmail ? sendVerificationEmail : null,
              child: Text(
                canResendEmail
                    ? "Resend email"
                    : "Resend email in $secondsRemaining s",
                style: TextStyle(
                    color: canResendEmail ? Colors.blue : Colors.grey,
                    fontWeight: FontWeight.bold
                ),
              ),
            ),

            const SizedBox(height: 10),

            TextButton(
              onPressed: () => FirebaseAuth.instance.signOut().then((value) => Get.back()),
              child: const Text("Log out", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}