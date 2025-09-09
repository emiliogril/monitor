class UserProfile {
  final String name;
  final int gender; // 0 = female, 1 = male
  final DateTime birthDate;
  final int height; // cm
  final int weight; // kg

  UserProfile({
    required this.name,
    required this.gender,
    required this.birthDate,
    required this.height,
    required this.weight,
  });

  int get age {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month || 
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'gender': gender,
      'birthDate': birthDate.millisecondsSinceEpoch,
      'height': height,
      'weight': weight,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'],
      gender: json['gender'],
      birthDate: DateTime.fromMillisecondsSinceEpoch(json['birthDate']),
      height: json['height'],
      weight: json['weight'],
    );
  }

  UserProfile copyWith({
    String? name,
    int? gender,
    DateTime? birthDate,
    int? height,
    int? weight,
  }) {
    return UserProfile(
      name: name ?? this.name,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      height: height ?? this.height,
      weight: weight ?? this.weight,
    );
  }
}