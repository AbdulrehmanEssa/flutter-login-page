import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:gap/gap.dart';
import 'package:test_1/main.dart';



class signupScreen extends StatelessWidget {
  const signupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFFFDF5),
      body: SingleChildScrollView(
        child: Column(
            children: [
              SizedBox(
                height: 50,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      "Sign up",
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),

                    Positioned(
                      left: 0,
                      child: IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: Icon(Icons.arrow_back),
                      ),
                    ),
                  ],
                ),
              ),
                Container(
                  height: 730,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(topLeft:Radius.circular(100),topRight: Radius.circular(0)),
                    color: Colors.lightGreen.shade900,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Gap(45),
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
                            suffixIcon: Icon(Icons.drive_file_rename_outline),
                            border: InputBorder.none,
                            labelText: ("First Name"),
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
                          textAlignVertical: TextAlignVertical.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                          cursorColor: Colors.green.shade900,
                          decoration: InputDecoration(
                            suffixIcon: Icon(Icons.drive_file_rename_outline),
                            border: InputBorder.none,
                            labelText: ("Last Name"),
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
                            labelText: ("Confirm Password"),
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
                        margin: EdgeInsets.only(left: 50,right: 50),
                        height: 50,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child:
                        TextButton(onPressed: (){},
                          child: Text("Sig Up",style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold,fontSize:20),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Already have an account?"),
                          Builder(
                              builder: (context) {
                                return TextButton(onPressed: (){
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const MyApp(),
                                    ),
                                  );
                                },
                                  child:Text("Sign In",style: TextStyle(color: Colors.green.shade500),),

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
    );
  }
}