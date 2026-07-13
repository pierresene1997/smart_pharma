import 'package:flutter/material.dart';

class PharmacyMapScreen extends StatelessWidget {
  const PharmacyMapScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        "Carte des pharmacies",
        style: TextStyle(fontSize: 18),
      ),
    );
  }
}