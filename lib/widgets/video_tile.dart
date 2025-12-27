import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class VideoTile extends StatelessWidget {
  // Медиа-поток для отображения
  final RTCVideoRenderer renderer;
  // Имя участника
  final String participantName;
  // Состояние микрофона (включен/выключен)
  final bool isMicEnabled;
  // Состояние камеры (включена/выключена)
  final bool isCamEnabled;
  // Индикатор, говорит ли участник сейчас (позже будет использоваться для выделения рамки)
  final bool isSpeaking;

  const VideoTile({
    super.key,
    required this.renderer,
    required this.participantName,
    this.isMicEnabled = true,
    this.isCamEnabled = true,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    // Определяем цвет рамки для индикации говорящего
    final double borderWidth = isSpeaking ? 3.0 : 1.0;
    final Color borderColor = isSpeaking ? Colors.greenAccent : Colors.white24;

    return Container(
      decoration: BoxDecoration(
        color: Colors.black, // Черный фон, если видео выключено
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Stack(
        children: [
          // 1. Основное видео
          if (isCamEnabled)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                // Виджет для отображения WebRTC видео
                child: RTCVideoView(
                  renderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover, // Заполнение кадра
                  mirror: true,
                ),
              ),
            )
          else
            // 2. Аватар/Заглушка, если камера выключена
            const Center(
              child: Icon(
                Icons.person,
                size: 64,
                color: Colors.white70,
              ),
            ),

          // 3. Панель с именем и статусами (всегда внизу)
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54, // Полупрозрачный фон
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Иконка микрофона
                  Icon(
                    isMicEnabled ? Icons.mic : Icons.mic_off,
                    color: isMicEnabled ? Colors.white : Colors.red,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  // Имя участника
                  Flexible(
                    child: Text(
                      participantName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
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