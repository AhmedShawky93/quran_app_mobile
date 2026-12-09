import 'package:flutter/material.dart';

import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import 'ayah_share_modal.dart';

void showAyahShare(BuildContext context, Verse verse, Surah surah) {
  AyahShareModal.show(context, verse, surah);
}
