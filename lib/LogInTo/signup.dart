// import 'package:campushub/service/auth_service.dart';
// import 'package:flutter/material.dart';
//
// class Signup extends StatefulWidget {
//   const Signup({super.key});
//
//   @override
//   State<Signup> createState() => _SignupState();
// }
//
// class _SignupState extends State<Signup> {
//
//   TextEditingController _email = TextEditingController();
//   TextEditingController _name = TextEditingController();
//   TextEditingController _password = TextEditingController();
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text('sign up'),),
//       body: Padding(
//         padding: const EdgeInsets.all(8.0),
//         child: Column(children: [
//           TextField(
//             controller: _email,
//             decoration: InputDecoration(hintText: 'wnter emial'),
//           ),
//           SizedBox(height: 15,),
//           TextField(
//             controller: _name,
//             decoration: InputDecoration(hintText: 'wnter name'),
//           ),
//           SizedBox(height: 15,),
//           TextField(
//             controller: _password,
//             decoration: InputDecoration(hintText: 'wnter password'),
//           ),
//           ElevatedButton(onPressed: ()async{
//            bool isValid= await AuthService.SignUps(_name.text, _email.text, _password.text);
//            if(isValid){
//              // Navigator.pop(context);
//            }else{
//              print('something wrong');
//            }
//           }, child: Text('sign up'),),
//         ],),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:campushub/service/auth_service.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Icon(Icons.flutter_dash, color: Colors.blue, size: 30),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                "Create your account",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 40),

              _buildTwitterTextField(
                controller: _name,
                hint: "Name",
              ),
              const SizedBox(height: 25),

              _buildTwitterTextField(
                controller: _email,
                hint: "Email address",
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 25),

              _buildTwitterTextField(
                controller: _password,
                hint: "Password",
                isPassword: true,
              ),

              const SizedBox(height: 50),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    bool isValid = await AuthService.SignUps(
                        _name.text, _email.text, _password.text);
                    if (isValid) {
                      // Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Something went wrong')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Next',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTwitterTextField({
    required TextEditingController controller,
    required String hint,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      cursorColor: Colors.blue,
      decoration: InputDecoration(
        labelText: hint,
        labelStyle: const TextStyle(color: Colors.grey),
        floatingLabelStyle: const TextStyle(color: Colors.blue),
        contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.grey, width: 0.5),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.blue, width: 2),
        ),
      ),
    );
  }
}