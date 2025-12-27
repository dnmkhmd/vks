import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class CameraCheckPage extends StatefulWidget {
  const CameraCheckPage({super.key});

  @override
  State<CameraCheckPage> createState() => _CameraCheckPageState();
}

class _CameraCheckPageState extends State<CameraCheckPage> {
  // 1. WebRTC-переменные
  final _localRenderer = RTCVideoRenderer();
  MediaStream? _localStream;

  // 2. Переменные состояния и аргументы маршрута
  bool _isCameraReady = false;
  bool _isMicMuted = false;
  String _meetingId = ''; // Переменная для хранения ID встречи

  @override
  void initState() {
    super.initState();
    _initRenderers();
    _startLocalStream();
  }
  
  // Метод для извлечения аргументов (Meeting ID)
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Извлекаем аргументы из маршрута. Аргумент может быть либо String (ID), либо null.
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args != null && args is String) {
      setState(() {
        _meetingId = args;
        // ignore: avoid_print
        print('Принят ID встречи: $_meetingId'); 
      });
    }
  }

  void _initRenderers() async {
    await _localRenderer.initialize();
  }

  void _startLocalStream() async {
    try {
      final Map<String, dynamic> mediaConstraints = {
        'audio': true,
        'video': {
          'mandatory': {'minWidth': '640', 'minHeight': '480', 'minFrameRate': '30'},
          'facingMode': 'user',
        }
      };

      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      _localRenderer.srcObject = _localStream;

      // Инициализируем состояние микрофона на основе его текущей доступности
      if (_localStream != null && _localStream!.getAudioTracks().isNotEmpty) {
        // По умолчанию микрофон включен (enabled == true). _isMicMuted будет false.
        _isMicMuted = !(_localStream!.getAudioTracks().first.enabled);
      }
      
      setState(() {
        _isCameraReady = true;
      });
      
    } catch (e) {
      // ignore: avoid_print
      print('Ошибка при получении медиа-потока: $e');
      setState(() {
        _isCameraReady = false;
      });
    }
  }

  void _toggleMute() {
    if (_localStream != null && _localStream!.getAudioTracks().isNotEmpty) {
      final audioTrack = _localStream!.getAudioTracks().first;

      audioTrack.enabled = !audioTrack.enabled; 
    
      setState(() {
        _isMicMuted = !audioTrack.enabled; // Если трек включен, _isMicMuted = false
      });
    }
  }

  void _toggleCamera() {
    if (_localStream != null && _localStream!.getVideoTracks().isNotEmpty) {
      bool enabled = _localStream!.getVideoTracks().first.enabled = !_isCameraReady;
      setState(() {
        _isCameraReady = enabled;
      });
    }
  }

  void _disposeLocalStream() {
    _localStream?.getTracks().forEach((track) => track.stop());
    _localStream?.dispose();
    _localRenderer.dispose();
  }

  @override
  void dispose() {
    _disposeLocalStream();
    super.dispose();
  }

  // НОВЫЙ МЕТОД: Диалоговое окно для ввода имени
  Future<String?> _showNameInputDialog(BuildContext context) {
    TextEditingController nameController = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false, // Запретить закрытие по клику вне диалога
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Ваше имя в AtuMeet'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(hintText: "Введите ваше имя"),
            autofocus: true,
            // Позволяет нажать Enter для подтверждения
            onSubmitted: (value) => Navigator.of(context).pop(value), 
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Отмена'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton( // Используем Elevated, чтобы выделить "Войти"
              child: const Text('Войти'),
              onPressed: () {
                Navigator.of(context).pop(nameController.text);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Проверка устройств')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Показываем ID, если он есть
            if (_meetingId.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 15.0),
                child: Text('Код встречи: $_meetingId', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
              ),

            // Область для отображения видео
            SizedBox(
              width: 300,
              height: 200,
              child: _isCameraReady && _localStream != null
                  ? RTCVideoView(_localRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: Text('Камера выключена или недоступна', style: TextStyle(color: Colors.white)),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            
            // Кнопки управления
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Кнопка микрофона
                FloatingActionButton(
                  heroTag: 'mic',
                  onPressed: _toggleMute,
                  backgroundColor: _isMicMuted ? Colors.red : Colors.green,
                  child: Icon(_isMicMuted ? Icons.mic_off : Icons.mic),
                ),
                const SizedBox(width: 20),
                // Кнопка камеры
                FloatingActionButton(
                  heroTag: 'cam',
                  onPressed: _toggleCamera,
                  backgroundColor: _isCameraReady ? Colors.green : Colors.red,
                  child: Icon(_isCameraReady ? Icons.videocam : Icons.videocam_off),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // Кнопка перехода к конференции
            ElevatedButton(
              onPressed: () async { // <--- ДОБАВЛЕНО ASYNC
                if (_localStream == null) {
                  // Показываем ошибку, если поток не готов
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Камера недоступна. Невозможно присоединиться.')),
                  );
                  return;
                }

                // 1. ЗАПРОС ИМЕНИ ПОЛЬЗОВАТЕЛЯ
                final String? userName = await _showNameInputDialog(context);

                if (userName == null || userName.trim().isEmpty) {
                  // Если пользователь отменил или не ввел имя
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Для входа необходимо указать имя.')),
                  );
                  return;
                }

                // 2. ПЕРЕХОД К КОНФЕРЕНЦИИ С ПЕРЕДАЧЕЙ ВСЕХ АРГУМЕНТОВ
                Navigator.of(context).pushReplacementNamed(
                  '/conference',
                  arguments: {
                    'stream': _localStream!,
                    'meetingId': _meetingId,
                    'micEnabled': !_isMicMuted,
                    'camEnabled': _isCameraReady,
                    'userName': userName.trim(), // <--- ПЕРЕДАЕМ ОЧИЩЕННОЕ ИМЯ
                  },
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Присоединиться', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}