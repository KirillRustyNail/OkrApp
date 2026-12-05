class MeterReading {
  final String id;
  final DateTime date;
  final double? water;
  final double? gas;
  final double? electricity;
  final bool isDemo;

  MeterReading({
    required this.id,
    required this.date,
    this.water,
    this.gas,
    this.electricity,
    this.isDemo = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'water': water,
      'gas': gas,
      'electricity': electricity,
      'isDemo': isDemo,
    };
  }

  factory MeterReading.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
    bool forceNotDemo = false,
  }) {
    return MeterReading(
      id: json['id']?.toString() ??
          fallbackId ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      date: json['date'] != null
          ? DateTime.parse(json['date'].toString())
          : DateTime.now(),
      water: (json['water'] as num?)?.toDouble(),
      gas: (json['gas'] as num?)?.toDouble(),
      electricity: (json['electricity'] as num?)?.toDouble(),
      isDemo: forceNotDemo ? false : (json['isDemo'] == true),
    );
  }

  MeterReading copyWith({
    String? id,
    DateTime? date,
    double? water,
    double? gas,
    double? electricity,
    bool? isDemo,
    bool clearWater = false,
    bool clearGas = false,
    bool clearElectricity = false,
  }) {
    return MeterReading(
      id: id ?? this.id,
      date: date ?? this.date,
      water: clearWater ? null : (water ?? this.water),
      gas: clearGas ? null : (gas ?? this.gas),
      electricity: clearElectricity ? null : (electricity ?? this.electricity),
      isDemo: isDemo ?? this.isDemo,
    );
  }
}
