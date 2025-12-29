class Kiosk {
  final int id;
  final String name;
  final String? managerName;
  final String? phone;
  final String? wilaya;
  final String? commune;

  Kiosk({
    required this.id,
    required this.name,
    this.managerName,
    this.phone,
    this.wilaya,
    this.commune,
  });

  factory Kiosk.fromJson(Map<String, dynamic> json) {
    return Kiosk(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? 'Kiosque sans nom',
      managerName: json['manager_name']?.toString(),
      phone: json['phone']?.toString(),
      wilaya: json['wilaya']?.toString(),
      commune: json['commune']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'manager_name': managerName,
      'phone': phone,
      'wilaya': wilaya,
      'commune': commune,
    };
  }
}