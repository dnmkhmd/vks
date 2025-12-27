import 'package:flutter/material.dart';
import 'package:atumeet_web/widgets/calendar_widget.dart';

// --- МОДЕЛЬ ДАННЫХ ДЛЯ ВСТРЕЧИ ---
enum MeetingType { public, private }

class Meeting {
  final String id;
  final String title;
  final DateTime dateTime;
  final MeetingType type;
  final IconData icon; // Иконка для отображения

  Meeting({
    required this.id,
    required this.title,
    required this.dateTime,
    required this.type,
    required this.icon,
  });

  bool get isPublic => type == MeetingType.public;
}

// --- ТЕСТОВЫЕ ДАННЫЕ (Имитация получения данных с сервера) ---
// Сегодняшняя дата для примера
final DateTime _now = DateTime.now();

// Создаем список тестовых встреч
final List<Meeting> mockMeetings = [
  // 1. Публичные встречи (будут отображаться)
  Meeting(
    id: 'm1',
    title: 'Ежедневный Public созвон',
    dateTime: _now.add(const Duration(hours: 1)), // Сегодня
    type: MeetingType.public,
    icon: Icons.public,
  ),
  Meeting(
    id: 'm2',
    title: 'Открытая лекция',
    dateTime: _now.add(const Duration(days: 3)),
    type: MeetingType.public,
    icon: Icons.school,
  ),
  // 2. Приватные встречи (не будут отображаться)
  Meeting(
    id: 'm3',
    title: 'Приватный разговор с заказчиком',
    dateTime: _now.add(const Duration(hours: 2)), // Сегодня
    type: MeetingType.private,
    icon: Icons.lock,
  ),
  Meeting(
    id: 'm4',
    title: 'Внутреннее планирование',
    dateTime: _now.add(const Duration(days: 15)),
    type: MeetingType.private,
    icon: Icons.work,
  ),
  // 3. Публичная встреча в следующем месяце (не будет отображаться в текущем месяце)
  Meeting(
    id: 'm5',
    title: 'Конференция через месяц',
    dateTime: _now.add(const Duration(days: 35)), 
    type: MeetingType.public,
    icon: Icons.event,
  ),
];

// --- КОНСТАНТЫ ДЛЯ СТИЛЕЙ ---
const double _kDesktopBreakpoint = 800; // Точка переключения с Row на Column
const double _kLeftPanelWidthFactor = 0.25; // 25% ширины для левого блока
const Color _kPrimaryColor = Color(0xFF1A73E8); // Синий цвет Google
const Color _kGreenButtonColor = Color(0xFF1E8E3E); // Зеленый цвет кнопки Meet

// -------------------------------------------------------------
// 1. AtuMeetHomePage: Основной адаптивный виджет
// -------------------------------------------------------------

class AtuMeetHomePage extends StatelessWidget {
  const AtuMeetHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AtuMeet',
          style: TextStyle(
            color: Colors.black54,
            fontWeight: FontWeight.w400,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Определяем, достаточно ли места для макета с двумя колонками
          final bool isDesktop = constraints.maxWidth > _kDesktopBreakpoint;

          if (isDesktop) {
            // Режим Wide Screen (Row: 25% слева, 75% справа)
            return Row(
              children: [
                // Левый блок (25%)
                SizedBox(
                  width: constraints.maxWidth * _kLeftPanelWidthFactor,
                  child: const LeftPanel(),
                ),
                // Правый блок (75%)
                Expanded(
                  child: RightPanel(isDesktop: isDesktop),
                ),
              ],
            );
          } else {
            // Режим Narrow Screen (Column: вертикальное расположение)
            return const Column(
              children: [
                // Сначала правый блок (логотип, кнопки)
                Expanded(
                  child: RightPanel(isDesktop: false),
                ),
                // Затем левый блок (конференции, кнопки)
                SizedBox(
                  height: 300, // Фиксированная высота для списка на мобильном
                  child: LeftPanel(),
                ),
              ],
            );
          }
        },
      ),
    );
  }
}

// -------------------------------------------------------------
// 2. LeftPanel: Список Встреч и Кнопки
// -------------------------------------------------------------

// --- ВИДЖЕТ ЛЕВОГО БЛОКА (25% / Нижняя часть на моб.) ---
class LeftPanel extends StatefulWidget {
  const LeftPanel({super.key});

  @override
  State<LeftPanel> createState() => _LeftPanelState();
}

class _LeftPanelState extends State<LeftPanel> {  
  // Отфильтрованный список встреч
  List<Meeting> _filteredMeetings = [];

  bool _showCalendarView = false;

  @override
  void initState() {
    super.initState();
    _filterMeetings();
  }

  // Метод фильтрации
  void _filterMeetings() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0); // Последний день месяца

    // Фильтрация по двум условиям:
    // 1. Встреча должна быть Public (публичной)
    // 2. Встреча должна быть в пределах текущего месяца
    _filteredMeetings = mockMeetings.where((meeting) {
      final inTimeRange = meeting.dateTime.isAfter(startOfMonth) && meeting.dateTime.isBefore(endOfMonth);
      return meeting.isPublic && inTimeRange;
    }).toList();
  }

  // Вспомогательный метод для форматирования времени
  String _formatTime(DateTime dateTime) {
    // Простая проверка: если встреча сегодня, показываем время, иначе "Дата"
    if (dateTime.day == DateTime.now().day && dateTime.month == DateTime.now().month && dateTime.year == DateTime.now().year) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
    return '${dateTime.day.toString().padLeft(2, '0')}.${dateTime.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // Вспомогательный метод для элементов списка
    Widget _buildMeetingItem(Meeting meeting) {
      return ListTile(
        leading: Icon(meeting.icon, color: Colors.grey.shade600),
        title: Text(meeting.title),
        trailing: Text(
          _formatTime(meeting.dateTime),
          style: const TextStyle(color: Colors.grey),
        ),
      );
    }
    
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Список текущих конференций
          const Text(
            'Текущие встречи',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              // *** ПРОВЕРКА СОСТОЯНИЯ ***
              child: _showCalendarView
                  ? CalendarWidget( // 1. Если true: Показываем CalendarWidget
                      onClosed: () {
                        setState(() {
                          _showCalendarView = false; // Функция для кнопки "Закрыть"
                        });
                      },
                    )
                  : ListView( // 2. Если false: Показываем обычный список встреч
                      children: [
                        ..._filteredMeetings.map(_buildMeetingItem).toList(),
                        const Divider(),
                        ListTile(
                          leading: Icon(Icons.calendar_today, color: Colors.grey.shade600),
                          title: const Text('Посмотреть календарь'),
                          onTap: () {
                            setState(() {
                              _showCalendarView = true; // При нажатии переключаем состояние
                            });
                          },
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          // 2. Две зелёные кнопки (Оставлены без изменений)
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed('/camera_check');
            },
            icon: const Icon(Icons.videocam, color: Colors.white),
            label: const Text('Создать встречу'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kGreenButtonColor, 
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              _showJoinDialog(context);
            },
            icon: const Icon(Icons.keyboard, color: _kPrimaryColor),
            label: const Text('Вступить'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _kPrimaryColor,
              side: const BorderSide(color: _kPrimaryColor),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              textStyle: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
  
  // Метод для показа диалогового окна ввода ID встречи (оставлен прежним)
  void _showJoinDialog(BuildContext context) {
    final TextEditingController meetingIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Введите код встречи'),
          content: TextField(
            controller: meetingIdController,
            decoration: const InputDecoration(
              hintText: 'Пример: abc-def-ghij',
              border: OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Отмена'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Вступить'),
              onPressed: () {
                final meetingId = meetingIdController.text.trim();
                if (meetingId.isNotEmpty) {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pushNamed(
                    '/camera_check',
                    arguments: meetingId, 
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }
}

// -------------------------------------------------------------
// 3. RightPanel: Логотип и Инфо
// -------------------------------------------------------------

class RightPanel extends StatelessWidget {
  final bool isDesktop;

  const RightPanel({super.key, required this.isDesktop});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 60.0 : 24.0, // Больше отступов на десктопе
        vertical: 40.0,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: isDesktop ? MainAxisAlignment.center : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. Логотип Atumeet (заглушка)
            Icon(
              Icons.devices_other,
              size: isDesktop ? 200 : 120, // Больше на десктопе
              color: Colors.blue.shade600,
            ),
            SizedBox(height: isDesktop ? 20 : 10),
            Text(
              'AtuMeet',
              style: TextStyle(
                fontSize: isDesktop ? 48 : 36,
                fontWeight: FontWeight.w300,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: isDesktop ? 10 : 5),
            Text(
              'Ваше решение для быстрых и безопасных видеоконференций.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isDesktop ? 18 : 16,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}