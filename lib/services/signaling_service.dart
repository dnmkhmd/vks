// Файл: lib/services/signaling_service.dart

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart'; // Не забудьте добавить в pubspec.yaml

// Определяем типы колбэков для обработки событий
typedef SignalingCallback = void Function(dynamic data);
typedef NewRendererCallback = void Function(RTCSessionDescription offer);

class SignalingService {
  // 1. WebSocket Channel
  WebSocketChannel? _channel;
  
  // 2. Колбэки для уведомления страницы конференции
  SignalingCallback? onOpen; // Соединение установлено
  SignalingCallback? onMessage; // Получено новое сообщение
  SignalingCallback? onRemoteDescription; // Получено удаленное SDP
  SignalingCallback? onRemoteIceCandidate; // Получен новый ICE-кандидат
  SignalingCallback? onAddStream; // Добавлен удаленный медиа-поток
  SignalingCallback? onReaction; //Получена реакция
  SignalingCallback? onChatMessage;
  // URL вашего сервера сигнализации (замените на реальный адрес)
  static const String _signalingUrl = 'ws://127.0.0.1:8080/ws'; 

  // --- Инициализация и Подключение ---

  void connect(String meetingId) {
    // 1. Устанавливаем соединение с WebSocket-сервером
    _channel = WebSocketChannel.connect(Uri.parse(_signalingUrl));

    // 2. Обработка открытия соединения
    _channel?.stream.listen(
      _handleMessage,
      onDone: () => print('WebSocket закрыт'),
      onError: (error) => print('Ошибка WebSocket: $error'),
    );

    // 3. Отправляем сообщение о присоединении к комнате
    _channel?.ready.then((_) {
      _send(
        'join', 
        {'room': meetingId, 'name': 'ParticipantName'} // Имя участника будет динамическим
      );
      onOpen?.call(null); // Уведомляем страницу, что мы подключены
    });
  }

  void sendChatMessage(String message) {
    _send(
      'chat_message',
      {
        'message': message,
        // Сервер должен добавить ID отправителя
      }
    );
  }
  
  // --- Отправка данных ---

  void _send(String type, Map<String, dynamic> data) {
    final message = jsonEncode({'type': type, 'data': data});
    _channel?.sink.add(message);
  }

  // Отправка SDP (Offer или Answer)
  void sendSDP(RTCSessionDescription sdp, String targetId) {
    _send(
      sdp.type!, 
      {
        // ИСПРАВЛЕНО: используем только sdp.sdp!
        'sdp': sdp.sdp!, 
        'targetId': targetId
      }
    );
  }

  // Отправка ICE-кандидата
  void sendIceCandidate(RTCIceCandidate candidate, String targetId) {
    _send(
      'candidate',
      {
        'sdpMid': candidate.sdpMid!,
        'sdpMLineIndex': candidate.sdpMLineIndex,
        'candidate': candidate.candidate!,
        'targetId': targetId,
      }
    );
  }

  void sendReaction(String reactionEmoji) {
    _send(
      'reaction',
      {
        'emoji': reactionEmoji,
        // В реальном коде сервер добавит сюда наш ID отправителя.
      }
    );
  }
  // --- Получение данных ---

  void _handleMessage(dynamic message) {
    try {
      final Map<String, dynamic> map = jsonDecode(message);
      final String type = map['type'];
      final dynamic data = map['data'];

      switch (type) {
        case 'offer':
          // Безопасно извлекаем SDP (может быть String?)
          final sdpOffer = (data['sdp'] as String?) ?? ''; 
          onRemoteDescription?.call(RTCSessionDescription(sdpOffer, 'offer'));
          break;
        case 'answer':
          // Безопасно извлекаем SDP (может быть String?)
          final sdpAnswer = (data['sdp'] as String?) ?? '';
          onRemoteDescription?.call(RTCSessionDescription(sdpAnswer, 'answer'));
          break;
        case 'candidate':
          // Безопасно извлекаем все поля кандидата
          final candidate = (data['candidate'] as String?) ?? '';
          final sdpMid = (data['sdpMid'] as String?) ?? '';
          final sdpMLineIndex = (data['sdpMLineIndex'] as int?) ?? 0;
        
          
          onRemoteIceCandidate?.call(
            RTCIceCandidate(
              candidate, 
              sdpMid, 
              sdpMLineIndex
            )
          );
          break;

          case 'reaction': // <-- НОВЫЙ ТИП СООБЩЕНИЯ
          // Предполагается, что сервер передает ID отправителя
          final String senderId = (data['senderId'] as String?) ?? 'unknown'; 
          final String emoji = (data['emoji'] as String?) ?? '❓';
          
          onReaction?.call({'senderId': senderId, 'emoji': emoji});
          break;

          case 'chat_message': // <--- НОВЫЙ БЛОК ДЛЯ ЧАТА
          final String senderId = (data['senderId'] as String?) ?? 'unknown'; 
          final String message = (data['message'] as String?) ?? '';
          
          onChatMessage?.call({'senderId': senderId, 'message': message});
          break;

        case 'new_participant':
          // id участника
          onMessage?.call(data['id']); 
          break;
        case 'left_participant':
          // id участника
          onMessage?.call(data['id']); 
          break;
      }
    } catch (e) {
      print('Ошибка парсинга сообщения: $e');
    }
}

  void close() {
    _channel?.sink.close();
  }
}