import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kenoverse/functionality/firestore_service.dart';

class AdminBuilder extends StatelessWidget {
  final Widget Function(bool isAdmin) builder;

  const AdminBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return builder(false);

    return FutureBuilder<bool>(
      future: FirestoreService().isAdmin(user.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        return builder(snapshot.data!);
      },
    );
  }
}
