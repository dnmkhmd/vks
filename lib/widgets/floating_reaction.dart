// Файл: lib/widgets/floating_reaction.dart

import 'package:flutter/material.dart';

class FloatingReaction extends StatefulWidget {
  final String emoji;
  final Duration duration; // Время жизни реакции
  
  const FloatingReaction({
    super.key,
    required this.emoji,
    this.duration = const Duration(seconds: 2),
  });

  @override
  State<FloatingReaction> createState() => _FloatingReactionState();
}

class _FloatingReactionState extends State<FloatingReaction> with SingleTickerProviderStateMixin {
  // AnimationController будет управлять всплытием и исчезновением
  late AnimationController _controller; 
  late Animation<Offset> _offsetAnimation; // Анимация движения (снизу вверх)
  late Animation<double> _opacityAnimation; // Анимация прозрачности

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward(); // Запускаем анимацию сразу

    // Анимация подъема (OffsetY: 1.0 -> 0.0)
    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0), // Начинаем снизу
      end: const Offset(0.0, 0.0),   // Перемещаемся вверх
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut), // Поднимаемся в первой половине
    ));
    
    // Анимация прозрачности (исчезаем в последней трети времени)
    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.7, 1.0, curve: Curves.easeIn), // Исчезаем в конце
    ));
    
    // Как только анимация завершится, виджет должен быть удален (это произойдет в ConferencePage)
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Используем FadeTransition и SlideTransition для комбинирования анимаций
    return FadeTransition(
      opacity: _opacityAnimation,
      child: SlideTransition(
        position: _offsetAnimation,
        child: Material( // Используем Material для тени и скруглений
          type: MaterialType.transparency,
          child: Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(color: Colors.white, width: 0.5),
            ),
            child: Text(
              widget.emoji,
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
      ),
    );
  }
}