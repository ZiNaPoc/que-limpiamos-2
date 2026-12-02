import 'package:flutter/material.dart';

//REPRESENTARA LA DATA DE LA PROPIEDAD
class PropertyData {
  const PropertyData({
    this.type = 'Casa',
    this.rooms = 0,
    this.fullBaths = 0,
    this.halfBaths = 0,
    this.floors = 1,
    this.address = '',
  });

  final String type;
  final int rooms;
  final int fullBaths;
  final int halfBaths;
  final int floors;
  final String address;

//CONVIERTE EL TIPO DE INMUEBLE EN LOS QUE USA EL BACKEND
  String get apiType {
    switch (type) {
      case 'Oficina':
        return 'OFICINA';
      case 'Departamento':
        return 'DEPARTAMENTO';
      default:
        return 'CASA';
    }
  }
}

//ALMACENA TODOS LOS DATOS DE LA SOLICITUD
class ServiceRequestData {
  const ServiceRequestData({
    required this.serviceTitle,
    required this.areas,
    required this.extras,
    required this.notes,
    required this.priceMin,
    required this.priceMax,
    this.extrasTotal = 0,
    this.property = const PropertyData(),
    this.date,
    this.time,
    this.collaborator,
  });

  final String serviceTitle;
  final List<String> areas;
  final List<String> extras;
  final String notes;
  final int priceMin;
  final int priceMax;
  final int extrasTotal;
  final PropertyData property;
  final DateTime? date;
  final TimeOfDay? time;
  final String? collaborator;

//CREA UNA INSTANCIA Y LA RELLENA CON LOS DATOS RECIBIDOS
  ServiceRequestData copyWith({
    DateTime? date,
    TimeOfDay? time,
    String? collaborator,
  }) {
    return ServiceRequestData(
      serviceTitle: serviceTitle,
      areas: areas,
      extras: extras,
      notes: notes,
      priceMin: priceMin,
      priceMax: priceMax,
      extrasTotal: extrasTotal,
      property: property,
      date: date ?? this.date,
      time: time ?? this.time,
      collaborator: collaborator ?? this.collaborator,
    );
  }

//COMBINA FECHA Y HORA EN UN SOLO TIEMPO
  DateTime? get scheduledAt {
    final d = date;
    final t = time;
    if (d == null || t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

///GENERA LA REPRESENTACION DD/MM/YY
  String get dateText {
    final d = date;
    if (d == null) return '-';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = (d.year % 100).toString().padLeft(2, '0');
    return '$dd/$mm/$yy';
  }

//CONVIERTE LA FECHA AL FORMATO DE 12 HORAS AGREGA EL AM O PM
  String get timeText {
    final t = time;
    if (t == null) return '-';
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final periodo = t.period == DayPeriod.am ? 'am' : 'pm';
    return '$h:$m $periodo';
  }
}
