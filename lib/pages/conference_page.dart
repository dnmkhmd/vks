import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:atumeet_web/services/signaling_service.dart';
import 'package:atumeet_web/widgets/floating_reaction.dart';
import 'package:atumeet_web/widgets/video_tile.dart';
import 'package:atumeet_web/widgets/chat_panel.dart';
import 'dart:async';
// TODO: Импортировать классы для UI из lib/widgets
// import 'package:atumeet_web/widgets/control_button.dart'; 
// import 'package:atumeet_web/widgets/video_tile.dart';

// Для простоты, здесь будет заглушка для логики соединения (PeerConnection)
class ChatMessage {
  final String senderId;
  final String message;
  final bool isLocal; // True, если отправитель - мы
  final DateTime timestamp;

  ChatMessage({
    required this.senderId,
    required this.message,
    required this.isLocal,
    required this.timestamp,
  });
}

class ConferencePage extends StatefulWidget {
  final MediaStream localStream; // Поток, переданный со страницы проверки
  final String meetingId;       // <-- НОВОЕ: ID встречи (пусто, если создана)
  final bool initialMicEnabled;
  final bool initialCamEnabled;
  final String userName;

  const ConferencePage({
    super.key, 
    required this.localStream, 
    required this.meetingId, // <-- НОВОЕ: Требуется ID встречи
    required this.initialMicEnabled,
    required this.initialCamEnabled,
    required this.userName,
  });

  @override
  State<ConferencePage> createState() => _ConferencePageState();
}

class ReactionModel {
  final String senderId;
  final String emoji;
  final UniqueKey key; 

  ReactionModel(this.senderId, this.emoji) : key = UniqueKey();
}

class _ConferencePageState extends State<ConferencePage> {
  // 1. PeerConnection и рендеры
  RTCPeerConnection? _peerConnection;
  final _localRenderer = RTCVideoRenderer();
  final List<RTCVideoRenderer> _remoteRenderers = [];
  
  // 2. Флаги
  bool _isScreenSharing = false;
  MediaStream? _displayStream; // Поток для захвата экрана

  final SignalingService _signalingService = SignalingService(); // Инициализация сервиса
  String _myId = 'local_user'; // Временная заглушка для вашего ID

  // 3. Переменные для Чата
  final List<ChatMessage> _messages = []; // Список сообщений
  bool _isChatVisible = false; // Видимость боковой панели чата

  double _chatWidth = 300.0; // Начальная ширина
  double _chatHeight = 450.0; // Начальная высота
  Offset _chatPosition = const Offset(50, 50); // Начальная позиция (X, Y)

  static const double _minChatWidth = 250.0; 
  static const double _minChatHeight = 300.0;

  List<int> _mockParticipantCount = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]; // Пример
  static const int MAX_VISIBLE_TILES = 9;

  // --- ПЕРЕМЕННЫЕ И ЛОГИКА ДЛЯ РЕАКЦИЙ ---
  final List<String> _reactions = ['👍', '❤️', '😂', '🎉', '🤯', '👋'];
  String? _activeReaction; 
  Timer? _reactionTimer;

  void _toggleChatVisibility() {
    setState(() {
      _isChatVisible = !_isChatVisible;
    });
  }

  // МЕТОД ДЛЯ ИЗМЕНЕНИЯ РАЗМЕРА ЧАТА
  void _handleChatResize(double deltaWidth, double deltaHeight) {
    setState(() {
      final size = MediaQuery.of(context).size;
      
      // 1. Новая желаемая ширина/высота
      final double desiredNewWidth = _chatWidth + deltaWidth;
      final double desiredNewHeight = _chatHeight + deltaHeight; 

      // 2. Максимально допустимая ширина (не должна выходить за правый край)
      final double maxWidth = size.width - _chatPosition.dx; 
      // Максимальная высота (с учетом нижней панели контролов, около 80px)
      final double maxHeight = size.height - _chatPosition.dy - 80; 

      // 3. Ограничиваем размеры
      final newWidth = desiredNewWidth.clamp(_minChatWidth, maxWidth);
      final newHeight = desiredNewHeight.clamp(_minChatHeight, maxHeight);
      
      // 4. Обновляем состояние
      _chatWidth = newWidth;
      _chatHeight = newHeight;
    });
  }

  void _initSignaling() {
    // 1. Получение своего ID при подключении
    _signalingService.onOpen = (dynamic data) {
      if (data is String) {
        _myId = data; 
        // _signalingService.joinRoom(widget.meetingId); // Когда будет реализован join
      }
    };

    // 2. ОБРАБОТЧИК: Прием сообщений чата
    _signalingService.onChatMessage = (dynamic data) {
      // data: { 'senderId': '...', 'message': '...' }
      final senderId = data['senderId'] as String;
      final message = data['message'] as String;
      
      final isLocal = senderId == _myId; 

      if (!isLocal) { 
        setState(() {
          _messages.add(ChatMessage(
            senderId: senderId,
            message: message,
            isLocal: isLocal, // false
            timestamp: DateTime.now(),
          ));
        });
      }
    };

    // TODO: Добавьте здесь остальную логику сигнализации (onMessage, onRemoteDescription, onIceCandidate)
    
    // _signalingService.connect('ws://your-server-url'); // Когда будет реализован connect
  }

  // МЕТОД: ОТПРАВКА СООБЩЕНИЯ ЧАТА
  void _sendChatMessage(String message) {
    // 1. Добавляем сообщение в локальный список немедленно для мгновенного отображения
    setState(() {
      _messages.add(ChatMessage(
        senderId: _myId, // Используем свой ID, чтобы пометить как "Вы"
        message: message,
        isLocal: true, // Всегда TRUE для сообщений, которые мы только что написали
        timestamp: DateTime.now(),
      ));
    });

    // 2. Отправляем сообщение всем участникам (включая сервер, который, возможно, нам его отразит)
    _signalingService.sendChatMessage(message);
  }

  @override
  void initState() {
    super.initState();
    
    _initRenderers().then((_) { 
      // 2. Эта логика выполнится ТОЛЬКО ПОСЛЕ ЗАВЕРШЕНИЯ _initRenderers()!
      
      // Инициализация локального потока, переданного извне
      _localRenderer.srcObject = widget.localStream;
      
      // УСТАНОВКА НАЧАЛЬНОГО СОСТОЯНИЯ ТРЕКОВ
      if (widget.localStream.getVideoTracks().isNotEmpty) {
        widget.localStream.getVideoTracks().first.enabled = widget.initialCamEnabled;
      }
      
      if (widget.localStream.getAudioTracks().isNotEmpty) {
        widget.localStream.getAudioTracks().first.enabled = widget.initialMicEnabled;
      }
      
      // Вызываем setState, чтобы перерисовать виджет, как только рендерер готов
      setState(() {}); 

      _initSignaling();

      // TODO: Здесь должна быть инициализация PeerConnection
    });
  }

  // Метод _initRenderers() остается без изменений:
  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    // ...
  }

  // --- ЛОГИКА ДЕМОНСТРАЦИИ ЭКРАНА (ЗАХВАТ ОКНА) ---
  void _toggleScreenShare() async {
    if (_isScreenSharing) {
      // 1. Остановка демонстрации
      await _stopScreenShare();
    } else {
      // 2. Начало демонстрации
      await _startScreenShare();
    }
  }

  Future<void> _startScreenShare() async {
    try {
      // MediaDevices.getDisplayMedia используется для захвата экрана/окна
      _displayStream = await navigator.mediaDevices.getDisplayMedia({
        'video': true, 
        'audio': false // Обычно захват аудио с экрана не нужен
      });

      if (_displayStream != null) {
        // Заменяем текущий видеотрек на трек захвата экрана
        final videoTrack = _displayStream!.getVideoTracks().first;
        
        // Отображаем захваченный поток в локальном рендере
        _localRenderer.srcObject = _displayStream;
        
        // TODO: Отправка нового потока всем участникам через PeerConnection
        /*
        _peerConnection?.addTrack(
          videoTrack, 
          _displayStream!
        );
        */
        
        setState(() {
          _isScreenSharing = true;
        });
        
        // Отслеживание остановки демонстрации через интерфейс браузера
        videoTrack.onEnded = () {
          _stopScreenShare();
        };
      }
    } catch (e) {
      print('Ошибка при захвате экрана: $e');
    }
  }

  Future<void> _stopScreenShare() async {
    // Возвращаем локальный поток с камеры
    _localRenderer.srcObject = widget.localStream;
    
    // Останавливаем все треки захваченного потока
    _displayStream?.getTracks().forEach((track) => track.stop());
    _displayStream = null;
    
    // TODO: Вернуть PeerConnection к использованию потока с камеры
    /*
    _peerConnection?.addTrack(
      widget.localStream.getVideoTracks().first, 
      widget.localStream
    );
    */
    
    setState(() {
      _isScreenSharing = false;
    });
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderers.forEach((r) => r.dispose());
    _peerConnection?.close();
    _reactionTimer?.cancel();
    super.dispose();
  }

  // --- МЕТОДЫ ДЛЯ РЕАКЦИЙ (ИСПРАВЛЕННЫЙ ПЕРЕНОС) ---
  void _showLocalReactionAnimation(String reaction) {
    _reactionTimer?.cancel(); 

    setState(() {
      _activeReaction = reaction;
    });

    _reactionTimer = Timer(const Duration(seconds: 2), () {
      setState(() {
        _activeReaction = null;
      });
    });
  }

  void _sendReaction(String reaction) {
    // Отправляем реакцию
    _sendChatMessage('[REACTION]:$reaction'); 
    // Локально отображаем анимацию
    _showLocalReactionAnimation(reaction); 
  }

  // 1. Метод для отображения меню реакций
  void _showReactionMenu() {
    final RenderBox? button = context.findRenderObject() as RenderBox?;
    if (button == null) return;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      ),
      items: _reactions.map((reaction) {
        return PopupMenuItem<String>(
          value: reaction,
          child: Text(reaction, style: const TextStyle(fontSize: 24)),
          onTap: () => _sendReaction(reaction),
        );
      }).toList(),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  // 2. Вспомогательный виджет для кнопок с подписью (Чат, Реакции)
  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isActive,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isActive ? Colors.blue.shade700 : Colors.white24,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Встреча: ${widget.meetingId.isEmpty ? "Новая" : widget.meetingId}')),
      body: Stack(
        children: [
          // 1. Сетка видео участников (Основное пространство)
          _buildVideoGrid(),
          
          // 2. Панель управления (Нижняя часть)
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildControls(),
          ),

          // 3. ПЕРЕНОСИМЫЙ ЧАТ (Единственная корректная реализация)
          if (_isChatVisible)
            Positioned( // Используем Positioned для размещения по координатам
              left: _chatPosition.dx,
              top: _chatPosition.dy,
              child: GestureDetector( // Обернем для возможности перетаскивания
                // Обработка перетаскивания (позиционирование)
                onPanUpdate: (details) {
                  setState(() {
                    // Получаем размеры экрана
                    final size = MediaQuery.of(context).size;

                    // Вычисляем новую позицию, добавляя смещение
                    Offset newPosition = _chatPosition + details.delta;

                    // Ограничиваем X: от 0 до (Ширина экрана - Ширина чата)
                    newPosition = Offset(
                      newPosition.dx.clamp(0.0, size.width - _chatWidth),
                      // Ограничиваем Y: от 0 до (Высота экрана - Высота чата - Высота контролов)
                      // Используем поправку, чтобы не перекрывать нижнюю панель управления
                      newPosition.dy.clamp(0.0, size.height - _chatHeight - 80), 
                    );
                    
                    _chatPosition = newPosition;
                  });
                },
                child: SizedBox(
                  width: _chatWidth,
                  height: _chatHeight,
                  child: ChatPanel(
                    messages: _messages,
                    onSend: _sendChatMessage,
                    onClose: _toggleChatVisibility,
                    onResize: _handleChatResize,
                  ),
                ),
              ),
            ),

          // 4. Анимация реакции (если активна)
          if (_activeReaction != null)
            Positioned.fill(
              child: FloatingReaction(
                emoji: _activeReaction!,
              ),
            ),
        ],
      ),
    );
  }

  // НОВЫЙ ВСПОМОГАТЕЛЬНЫЙ МЕТОД: Кнопка "Все участники"
  Widget _buildOverflowTile(int hiddenCount) {
    return InkWell(
      onTap: () {
        // TODO: Здесь будет логика открытия списка всех участников
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Открываем список из $hiddenCount скрытых участников.')),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade800,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '+$hiddenCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Все участники',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Замените существующий _buildVideoGrid() на этот:
  Widget _buildVideoGrid() {
    // В реальном коде это будет: final int totalParticipants = 1 + remoteParticipants.length;
    final int totalParticipants = _mockParticipantCount.length; 
    
    if (totalParticipants == 0) {
      return const Center(child: Text("Ожидание подключения..."));
    }

    // Определяем, сколько тайлов будет в сетке (максимум MAX_VISIBLE_TILES)
    final int tilesInGrid = (totalParticipants > MAX_VISIBLE_TILES)
        ? MAX_VISIBLE_TILES // Если есть переполнение, сетка будет MAX_VISIBLE_TILES (т.е. 9)
        : totalParticipants; // Иначе показываем всех

    // 1. Определение оптимального количества столбцов
    int crossAxisCount;
    double childAspectRatio;

    // Логика определения размера сетки для tilesInGrid
    if (tilesInGrid <= 2) {
      // 1 или 2 участника
      crossAxisCount = 1; 
      childAspectRatio = 16 / 9;
    } else if (tilesInGrid <= 4) {
      // 3 или 4 участника (сетка 2x2)
      crossAxisCount = 2;
      childAspectRatio = 16 / 9; 
    } else if (tilesInGrid <= 9) {
      // 5-9 участников (сетка 3x3)
      crossAxisCount = 3;
      childAspectRatio = 4 / 3; 
    } else {
      // Для более крупных сеток (на всякий случай)
      crossAxisCount = 4;
      childAspectRatio = 1;
    }
    
    // 2. Создание списка тайлов
    final List<Widget> tiles = [];

    // Добавляем локального участника
    tiles.add(
      VideoTile(
        renderer: _localRenderer,
        participantName: 'Вы (${widget.userName})',
        isMicEnabled: widget.localStream.getAudioTracks().first.enabled,
        isCamEnabled: widget.localStream.getVideoTracks().first.enabled,
      ),
    );
    
    // Добавляем удаленные тайлы, пока не заполним сетку
    while (tiles.length < tilesInGrid) {
      // Если текущий индекс - последний в сетке, и есть переполнение
      if (tiles.length == tilesInGrid - 1 && totalParticipants > MAX_VISIBLE_TILES) {
        
        // Рассчитываем, сколько участников скрыто за этой кнопкой
        final int hiddenCount = totalParticipants - tilesInGrid + 1; // 12 - 9 + 1 = 4 (Вы + 3 скрытых)
        
        // Добавляем плитку-кнопку
        tiles.add(
          _buildOverflowTile(hiddenCount)
        );
        
      } else {
        // Добавляем обычный удаленный тайл-заглушку
        final int participantIndex = tiles.length; // Индекс участника (1, 2, 3...)
        tiles.add(
          VideoTile(
            renderer: RTCVideoRenderer(), 
            participantName: 'Участник $participantIndex',
            isCamEnabled: false,
            isMicEnabled: true,
          ),
        );
      }
    }

    // 3. Возвращаем GridView
    return GridView.builder(
      padding: const EdgeInsets.all(8.0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount, // Динамическое число столбцов
        crossAxisSpacing: 8.0,
        mainAxisSpacing: 8.0,
        childAspectRatio: childAspectRatio, // Динамическое соотношение сторон
      ),
      itemCount: tiles.length,
      itemBuilder: (context, index) {
        return tiles[index];
      },
    );
  }
  
  Widget _buildControls() {
    
    // TODO: Использовать ваш виджет control_button.dart здесь
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Кнопка микрофона
          _controlButton(
            icon: widget.localStream.getAudioTracks().first.enabled ? Icons.mic : Icons.mic_off,
            color: widget.localStream.getAudioTracks().first.enabled ? Colors.white : Colors.red,
            onPressed: () {
              setState(() {
                widget.localStream.getAudioTracks().first.enabled = !widget.localStream.getAudioTracks().first.enabled;
              });
            },
          ),
          // Кнопка камеры
          _controlButton(
            icon: widget.localStream.getVideoTracks().first.enabled ? Icons.videocam : Icons.videocam_off,
            color: widget.localStream.getVideoTracks().first.enabled ? Colors.white : Colors.red,
            onPressed: () {
              setState(() {
                  // ПЕРЕКЛЮЧЕНИЕ ТРЕКА
                  widget.localStream.getVideoTracks().first.enabled = !widget.localStream.getVideoTracks().first.enabled;
              });
            },
          ),
          // Кнопка демонстрации экрана
          _controlButton(
            icon: _isScreenSharing ? Icons.screen_share : Icons.mobile_screen_share,
            color: _isScreenSharing ? Colors.green : Colors.white,
            onPressed: _toggleScreenShare,
          ),
          
          // --- Разделитель ---
          const SizedBox(width: 20),

          // 4. КНОПКА РЕАКЦИИ (Используем _buildControlButton с подписью)
          _buildControlButton(
            icon: Icons.emoji_emotions_outlined,
            label: 'Реакции',
            onPressed: _showReactionMenu,
            isActive: false, 
          ),

          // 5. КНОПКА ЧАТА (Используем _buildControlButton с подписью)
          _buildControlButton(
            icon: Icons.chat_bubble_outline,
            label: 'Чат',
            onPressed: _toggleChatVisibility,
            isActive: _isChatVisible,
          ), 
          
          // --- Разделитель ---
          const SizedBox(width: 20),
          
          // 6. Кнопка выхода
          _controlButton(
            icon: Icons.call_end,
            color: Colors.red,
            onPressed: () {
              // TODO: Реализовать логику выхода из PeerConnection перед pop()
              Navigator.of(context).pop(); 
            },
          ),
        ],
      ),
    );
  }

  // Вспомогательный виджет для кнопок
  Widget _controlButton({required IconData icon, required Color color, required VoidCallback onPressed}) {
    return FloatingActionButton(
      mini: true,
      backgroundColor: Colors.white24,
      onPressed: onPressed,
      child: Icon(icon, color: color),
    );
  }
}