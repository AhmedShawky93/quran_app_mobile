import 'package:flutter/material.dart';

import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';

void showAyahShare(BuildContext context, Verse verse, Surah surah) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('مشاركة الآية كصورة متاحة على تطبيق الهاتف')),
  );
}
