import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart'; // Нужен для MediaStream

import 'package:atumeet_web/pages/home_page.dart';
import 'package:atumeet_web/pages/camera_check_page.dart'; 
import 'package:atumeet_web/pages/conference_page.dart'; 
// import 'package:atumeet_web/theme.dart';

import 'package:atumeet_web/pages/calendar_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AtuMeet Web',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A73E8)),
        useMaterial3: true,
      ),
      
      initialRoute: '/',
      routes: {
        '/': (context) => const AtuMeetHomePage(),
        '/camera_check': (context) => const CameraCheckPage(),
        '/calendar': (context) => const CalendarPage(),
      },
      
      // Использование onGenerateRoute для обработки аргументов
      onGenerateRoute: (settings) {
        if (settings.name == '/conference') {
          // 1. Получаем переданный словарь
          final args = settings.arguments as Map<String, dynamic>; 
          
          // 2. Извлекаем все необходимые данные, включая НОВЫЙ аргумент
          final stream = args['stream'] as MediaStream;
          final meetingId = args['meetingId'] as String;
          final micEnabled = args['micEnabled'] as bool;
          final camEnabled = args['camEnabled'] as bool;
          final userName = args['userName'] as String; // <--- ДОБАВЛЕНО!

          return MaterialPageRoute(
            builder: (context) {
              // 3. Передаем все аргументы, включая userName
              return ConferencePage(
                localStream: stream, 
                meetingId: meetingId, 
                initialMicEnabled: micEnabled,
                initialCamEnabled: camEnabled,
                userName: userName, // <--- ИСПРАВЛЕНИЕ: Передача обязательного аргумента
              );
            },
          );
        }
        return null; 
      },
    );
  }
} 