
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'scanner_screen.dart';

class dashboard_screen extends StatefulWidget {
  const dashboard_screen({super.key});

  @override
  State<dashboard_screen> createState() => _dashboard_screenState();
}

class _dashboard_screenState extends State<dashboard_screen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const scanner_screen(),
                    ),
                  );
                },
                icon: Icon(
                  Icons.qr_code,
                  color: Colors.green.shade900,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 10, right: 10),
              ),
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ScanHistoryScreen(),
                    ),
                  );
                },
                icon: Icon(
                  Icons.timelapse_rounded,
                  color: Colors.green.shade900,
                ),
              ),
            ],
          ),

          const Gap(100),

          SizedBox(
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE8F5E9),
              ),
              child: Image.asset(
                'assets/image/qrlogo.png',
                height: 200,
                width: 200,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const Gap(10),

          const Text(
            "Scan QR Code",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 30,
            ),
          ),

          const Text(
            "Point your camera at a QR Code or Select\nan Image.",
            style: TextStyle(
              color: Colors.black87,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),

          const Gap(60),

          Container(
            margin: const EdgeInsets.only(left: 50, right: 50),
            height: 50,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.green.shade900,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const scanner_screen(),
                  ),
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    Icons.camera_alt,
                    size: 25,
                    color: Colors.white,
                  ),
                  Gap(20),
                  Text(
                    "Scan with Camera",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Gap(20),

          Container(
            margin: const EdgeInsets.only(left: 50, right: 50),
            height: 50,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.green.shade900,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextButton(
              onPressed: () {
                pickAndScanGallery(context);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    Icons.photo_library,
                    size: 25,
                    color: Colors.white,
                  ),
                  Gap(20),
                  Text(
                    "Choose from Gallery",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
