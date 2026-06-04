import 'package:flutter/material.dart';

class Business {
  final String id;
  final String name;
  final String type;
  final String area;
  final String street;
  final String building;
  final TimeOfDay? openingTime;
  final TimeOfDay? closingTime;
  final double distance; // in km

  Business({
    required this.id,
    required this.name,
    required this.type,
    required this.area,
    required this.street,
    required this.building,
    this.openingTime,
    this.closingTime,
    this.distance = 0.0,
  });
}
