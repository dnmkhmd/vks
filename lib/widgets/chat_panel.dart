// Файл: lib/widgets/chat_panel.dart

import 'package:flutter/material.dart';
import 'package:atumeet_web/pages/conference_page.dart'; // Предполагается, что ChatMessage здесь
import 'package:intl/intl.dart'; 

class ChatPanel extends StatefulWidget {
  final List<ChatMessage> messages;
  final Function(String message) onSend;
  final VoidCallback onClose; // Для закрытия окна
  final Function(double width, double height) onResize; // Для изменения размера

  const ChatPanel({
    super.key,
    required this.messages,
    required this.onSend,
    required this.onClose,
    required this.onResize,
  });

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode(); 
  
  // Минимальные размеры для чата
  static const double _minWidth = 250.0;
  static const double _minHeight = 300.0;

  // --- Набор популярных эмодзи (можете расширить!) ---
  final List<String> _popularEmojis = [
    '😀', '😂', '👍', '👎', '❤️', '🔥', '🎉', '💡', '💻', '✅'
  ];

  // --- НОВЫЙ МЕТОД: Отображение панели эмодзи ---
  void _showEmojiPanel() {
    // Вычисляем местоположение и размеры для небольшого модального окна
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    
    // Определяем позицию, чтобы панель появилась над полем ввода
    final double panelWidth = 250.0;
    final double panelHeight = 200.0;

    showDialog(
      context: context,
      // Используем barrierColor: Colors.transparent для имитации плавающего виджета
      barrierColor: Colors.transparent, 
      builder: (BuildContext context) {
        return Stack(
          children: [
            // Размещаем диалог относительно всего экрана.
            Positioned(
              // Позиционируем панель над контейнером чата
              left: offset.dx + 10, 
              top: offset.dy + size.height - panelHeight - 60, // -60 - отступ от низа
              width: panelWidth,
              height: panelHeight,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5, // 5 эмодзи в ряд
                      childAspectRatio: 1.0,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                    ),
                    itemCount: _popularEmojis.length,
                    itemBuilder: (context, index) {
                      final emoji = _popularEmojis[index];
                      return InkWell(
                        onTap: () {
                          // 1. Добавляем эмодзи в поле ввода
                          _controller.text += emoji;
                          // 2. Закрываем панель
                          Navigator.of(context).pop();
                          // 3. Сохраняем фокус на поле ввода
                          _focusNode.requestFocus();
                        },
                        child: Center(
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSend(text);
      _controller.clear();
      _focusNode.requestFocus(); 
    }
  }

  // --- НОВЫЙ МЕТОД: ЗАГОЛОВОК С КНОПКОЙ ЗАКРЫТИЯ ---
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Чат встречи',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: widget.onClose, // <--- ЗАКРЫТИЕ ЧАТА
          ),
        ],
      ),
    );
  }
  
  // --- НОВЫЙ МЕТОД: РУЧКА ИЗМЕНЕНИЯ РАЗМЕРА ---
  Widget _buildResizeHandle() {
    return Positioned(
      bottom: 0,
      right: 0,
      child: GestureDetector(
        onPanUpdate: (details) {
          // Получаем текущие размеры, которые хранятся в родителе (ConferencePage)
          // Мы не знаем их здесь, но можем их получить косвенно:
          // Однако, поскольку изменение размера обрабатывается в ConferencePage (Шаг 1, B),
          // здесь мы просто отправляем изменение, и родитель решает, каким будет новый размер.

          // ВАЖНО: Мы передаем колбэк onResize, но для корректного изменения
          // размера нам нужно передавать фактические размеры из родителя.
          // Поскольку этот виджет не знает своих реальных размеров (только ConstrainedBox),
          // мы будем просто сообщать родителю о смещении.
          
          final double newWidth = context.size!.width + details.delta.dx;
          final double newHeight = context.size!.height + details.delta.dy;

          // Ограничиваем минимальными размерами
          widget.onResize(
            details.delta.dx, // Передаем смещение по X
            details.delta.dy, // Передаем смещение по Y
          );
        },
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade700,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              bottomRight: Radius.circular(12),
            ),
          ),
          child: const Icon(Icons.touch_app, size: 16, color: Colors.white),
        ),
      ),
    );
  }

  // --- ОБНОВЛЕННЫЙ BUILD МЕТОД ---
  @override
  Widget build(BuildContext context) {
    final List<ChatMessage> displayMessages = widget.messages; 

    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.zero,
      child: Stack( // Используем Stack, чтобы разместить ручку изменения размера
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // 1. Заголовок
                _buildHeader(), // <--- Используем новый заголовок

                // 2. Список сообщений
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                    reverse: true, 
                    itemCount: displayMessages.length,
                    itemBuilder: (context, index) {
                      final message = displayMessages[displayMessages.length - 1 - index];
                      return _buildMessageBubble(context, message);
                    },
                  ),
                ),

                // 3. Поле ввода
                _buildInputBar(),
              ],
            ),
          ),
          
          // 4. Ручка изменения размера
          _buildResizeHandle(), // <--- Добавляем ручку
        ],
      ),
    );
  }
  
  // --- ОБНОВЛЕННЫЙ _buildInputBar (с эмодзи) ---
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          // Кнопка Эмодзи
          IconButton(
            icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.grey),
            onPressed: _showEmojiPanel,
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode, 
              autofocus: true, 
              decoration: InputDecoration(
                hintText: 'Введите сообщение...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              ),
              onSubmitted: (_) => _handleSend(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Color(0xFF007AFF)), 
            onPressed: _handleSend,
          ),
        ],
      ),
    );
  }

  // --- (МЕТОД _buildMessageBubble ОСТАЕТСЯ БЕЗ ИЗМЕНЕНИЙ) ---
  Widget _buildMessageBubble(BuildContext context, ChatMessage message) {
    // ... (код _buildMessageBubble)
    String senderName = message.isLocal ? 'Вы' : 'Участник ${message.senderId.substring(0, 4)}';
    final timeFormat = DateFormat('HH:mm');
    final timeString = timeFormat.format(message.timestamp);
    
    final bool isSystem = message.senderId == 'server';

    if (isSystem) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            message.message,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    
    return Align(
      alignment: message.isLocal ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(10),
        constraints: const BoxConstraints(maxWidth: 240),
        decoration: BoxDecoration(
          color: message.isLocal ? const Color(0xFF007AFF) : Colors.grey.shade200, 
          borderRadius: BorderRadius.circular(15).copyWith(
            bottomRight: message.isLocal ? const Radius.circular(5) : const Radius.circular(15),
            bottomLeft: message.isLocal ? const Radius.circular(15) : const Radius.circular(5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.isLocal)
              Padding(
                padding: const EdgeInsets.only(bottom: 4.0),
                child: Text(
                  senderName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: message.isLocal ? Colors.white70 : Colors.blueGrey.shade700,
                  ),
                ),
              ),
            Text(
              message.message,
              style: TextStyle(color: message.isLocal ? Colors.white : Colors.black87),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                timeString,
                style: TextStyle(
                  fontSize: 10,
                  color: message.isLocal ? Colors.white70 : Colors.grey.shade600,
                  
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}