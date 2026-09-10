import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String firebaseUid;
  final String name;
  final String email;
  final String? image;

  const User({
    required this.id,
    required this.firebaseUid,
    required this.name,
    required this.email,
    this.image,
  });

  @override
  List<Object?> get props => [id, firebaseUid, name, email, image];
}
