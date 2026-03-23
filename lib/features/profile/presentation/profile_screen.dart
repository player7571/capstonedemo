import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 정보')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text('프로필 및 내 자서전 관리 화면을 여기에 확장합니다.'),
      ),
    );
  }
}
