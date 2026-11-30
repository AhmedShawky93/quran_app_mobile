import 'package:hive/hive.dart';
import '../../domain/entities/verse.dart';

part 'verse_model.g.dart';

@HiveType(typeId: 4)
class VerseModel extends Verse {
  @override
  @HiveField(0)
  final int id;

  @override
  @HiveField(1)
  final int surahId;

  @override
  @HiveField(2)
  final int verseNumber;

  @override
  @HiveField(3)
  final String textUthmani;

  @override
  @HiveField(4)
  final String textSimple;

  const VerseModel({
    required this.id,
    required this.surahId,
    required this.verseNumber,
    required this.textUthmani,
    required this.textSimple,
  }) : super(
          id: id,
          surahId: surahId,
          verseNumber: verseNumber,
          textUthmani: textUthmani,
          textSimple: textSimple,
        );

  factory VerseModel.fromJson(Map<String, dynamic> json, {int? surahId}) {
    return VerseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      surahId: (json['surahId'] as num?)?.toInt() ?? surahId ?? 0,
      verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 0,
      textUthmani: json['textUthmani'] as String? ?? '',
      textSimple: json['textSimple'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'surahId': surahId,
      'verseNumber': verseNumber,
      'textUthmani': textUthmani,
      'textSimple': textSimple,
    };
  }
}
