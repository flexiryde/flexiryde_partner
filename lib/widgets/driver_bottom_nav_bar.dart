import 'package:flutter/material.dart';
import '../driver/driver_home_screen.dart';
import '../driver/driver_chat_screen.dart';
import '../theme/app_theme.dart';

class DriverBottomNavBar extends StatelessWidget {
  final int currentIndex;
  const DriverBottomNavBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.surfaceColor,
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          if (index == currentIndex) return;
          Widget page;
          switch (index) {
            case 0:
              page = const DriverHomeScreen();
              break;
            case 1:
              page = const DriverChatScreen();
              break;
            default:
              return;
          }
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => page),
            (route) => false,
          );
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: context.surfaceColor,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: context.textTertiary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            label: 'Chat',
          ),
        ],
      ),
    );
  }
}
