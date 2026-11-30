import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:test_1/signupScreen.dart';
import 'package:gap/gap.dart';

void main(){

  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.bottom],
  );
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xFFFFFDF5),

        body: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                height: 150,
                width:double.infinity,
                alignment: Alignment.center,
                child:   Image.asset('assets/image/logo.png',
              )
              ),
                  Container(
                  height: 630,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(topLeft:Radius.circular(100),topRight: Radius.circular(0)),
                    color: Colors.lightGreen.shade900,
                  ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text("LOG IN",style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold,fontSize:30),),
                        SizedBox(height: 50,),
                        Container(
                          margin: EdgeInsets.all(12),
                          height: 60,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: Colors.white
                          ),
                          child: TextField(
                            textAlignVertical: TextAlignVertical.center,
                            style: TextStyle(fontWeight: FontWeight.bold),
                              cursorColor: Colors.green.shade900,
                            decoration: InputDecoration(
                              suffixIcon: Icon(Icons.person),
                              border: InputBorder.none,
                              labelText: ("Your Mail"),
                                  labelStyle: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  contentPadding:EdgeInsets.all(10) ,
                                  hintStyle: TextStyle(
                                  ),
                                  isCollapsed: false,
                            ),
                          ),
                        ),
                        Container(
                          margin: EdgeInsets.all(12),
                          height: 60,
                          width: double.infinity,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              color: Colors.white
                          ),
                          child: TextField(
                            obscureText: true,
                            textAlignVertical: TextAlignVertical.center,
                            style: TextStyle(fontWeight: FontWeight.bold),
                            cursorColor: Colors.green.shade900,
                            decoration: InputDecoration(
                              suffixIcon: Icon(Icons.password),
                              border: InputBorder.none,
                              labelText: ("Password"),
                              labelStyle: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                              contentPadding:EdgeInsets.all(10) ,
                              hintStyle: TextStyle(
                              ),
                              isCollapsed: false,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            TextButton(onPressed: (){},
                            child: Text("Forget Password",style: TextStyle(color:Colors.white),),
                            )
                          ],
                        ),
                        Container(
                          margin: EdgeInsets.only(left: 50,right: 50),
                          height: 50,
                          width: double.infinity,
                          decoration: BoxDecoration(
                              color: Colors.black,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child:
                              TextButton(onPressed: (){},
                                  child: Text("Login",style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold,fontSize:20),
                              ),
                            ),
                        ),
                           SizedBox(height: 10,),
                           Text(
                            "Or Login With",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.normal,
                              color: Colors.white,
                            ),
                          ),
                      Gap(10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: (){
                            },
                            child: Container(
                              height: 45,
                              width: 45,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/image/googlelogo.jpg',
                                  height: 35,
                                  width: 35,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 25),
                          InkWell(
                            onTap: (){},
                            child: Container(
                              height: 45,
                              width: 45,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/image/facebooklogo.jpg',
                                  height: 35,
                                  width: 35,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                        Gap(10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Don't have an account?"),
                            Builder(
                              builder: (context) {
                                return TextButton(onPressed: (){
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const signupScreen(),
                                    ),
                                  );
                                },
                                    child:Text("Sign Up",style: TextStyle(color: Colors.green.shade500),),

                                );
                              }
                            )
                          ],
                        )

                      ],
                    ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

