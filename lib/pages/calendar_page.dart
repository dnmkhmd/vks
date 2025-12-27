import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:atumeet_web/pages/home_page.dart'; // Импортируем модель Meeting и данные

// -----------------------------------------------------------------
// Вспомогательная функция для получения списка встреч на заданный день
// -----------------------------------------------------------------
List<Meeting> _getMeetingsForDay(DateTime day) {
  // Находим все публичные встречи, которые происходят в этот день
  return mockMeetings.where((meeting) {
    return meeting.isPublic &&
        meeting.dateTime.year == day.year &&
        meeting.dateTime.month == day.month &&
        meeting.dateTime.day == day.day;
  }).toList();
}

// -----------------------------------------------------------------
// ОСНОВНОЙ КЛАСС КАЛЕНДАРЯ
// -----------------------------------------------------------------
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Календарь AtuMeet'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            TableCalendar<Meeting>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              
              // 1. Обработка выбора даты
              onDaySelected: (selectedDay, focusedDay) {
                if (!isSameDay(_selectedDay, selectedDay)) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                  
                  // Показываем подробности, если есть встречи
                  _showMeetingDetails(selectedDay);
                }
              },
              onFormatChanged: (format) {
                if (_calendarFormat != format) {
                  setState(() {
                    _calendarFormat = format;
                  });
                }
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              
              // 2. Отображение событий (Индикаторы)
              eventLoader: _getMeetingsForDay,
              calendarBuilders: CalendarBuilders(
                // Настройка отображения событий (желтая точка)
                markerBuilder: (context, day, events) {
                  if (events.isNotEmpty) {
                    return Positioned(
                      right: 1,
                      bottom: 1,
                      child: _buildEventMarker(events.length),
                    );
                  }
                  return null;
                },
              ),
              
              // Настройка стилей
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                markersAlignment: Alignment.bottomRight,
              ),
            ),
            
            const Divider(height: 1),
            // Место для отображения списка событий, если не используется модальное окно
            // или если нужно отображать текущий список без нажатия
          ],
        ),
      ),
    );
  }

  // Виджет для маркера событий (желтая точка)
  Widget _buildEventMarker(int count) {
    return Container(
      width: 16.0,
      height: 16.0,
      decoration: BoxDecoration(
        color: Colors.amber, // Желтый цвет для индикации
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.0,
        ),
      ),
    );
  }
  
  // 3. Метод для показа деталей встречи
  void _showMeetingDetails(DateTime day) {
    final meetings = _getMeetingsForDay(day);

    if (meetings.isEmpty) {
      // Если встреч нет, календарь отображается как обычный день. Ничего не показываем.
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Встречи на ${day.day}.${day.month}.${day.year}'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: meetings.map((m) => _buildDetailTile(m)).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Закрыть'),
            ),
          ],
        );
      },
    );
  }
  
  // Вспомогательный виджет для отображения деталей встречи
  Widget _buildDetailTile(Meeting m) {
    final time = '${m.dateTime.hour.toString().padLeft(2, '0')}:${m.dateTime.minute.toString().padLeft(2, '0')}';
    
    return ListTile(
      leading: Icon(m.icon, color: Colors.blue),
      title: Text(m.title),
      subtitle: Text('Время: $time | Тип: Публичная'),
      trailing: const Text('~ 5 чел.'), // Заглушка для количества участников
    );
  }
}