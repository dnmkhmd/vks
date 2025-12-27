// Файл: lib/widgets/calendar_widget.dart

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
// Убедитесь, что этот импорт правильный, чтобы получить Meeting и mockMeetings
import 'package:atumeet_web/pages/home_page.dart'; 

// --- ПОВТОРНОЕ ОПРЕДЕЛЕНИЕ ВСПОМОГАТЕЛЬНЫХ ФУНКЦИЙ ---
// Вставьте сюда функции _getMeetingsForDay и _buildDetailTile из нашего старого кода CalendarPage.

// -----------------------------------------------------------------
// ОСНОВНОЙ КЛАСС ВСТРОЕННОГО КАЛЕНДАРЯ
// -----------------------------------------------------------------
class CalendarWidget extends StatefulWidget {
  final VoidCallback onClosed; // Функция для закрытия календаря

  const CalendarWidget({super.key, required this.onClosed});

  @override
  State<CalendarWidget> createState() => _CalendarWidgetState();
}

class _CalendarWidgetState extends State<CalendarWidget> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  // Вставьте сюда методы _showMeetingDetails и _buildEventMarker из CalendarPage

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 1. Заголовок с кнопкой "Назад"
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Календарь встреч', style: TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                // Кнопка для закрытия, вызывает функцию, переданную из LeftPanel
                icon: const Icon(Icons.close, size: 20),
                onPressed: widget.onClosed, 
              ),
            ],
          ),
        ),
        
        // 2. Встраиваем TableCalendar
        Expanded(
          // Для TableCalendar нужно дать фиксированную высоту или обернуть в Expanded
          // Если контейнер Expanded, он займет все доступное место в LeftPanel.
          child: TableCalendar<Meeting>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            // ... (остальные настройки, которые мы делали для TableCalendar)
            // НЕ ЗАБУДЬТЕ ВКЛЮЧИТЬ onDaySelected, который вызывает _showMeetingDetails(selectedDay)!
            // ...
            
            // Заглушка, пока не перенесете код
            // child: const Center(child: Text('TableCalendar будет здесь')),
            
          ),
        ),
      ],
    );
  }
}