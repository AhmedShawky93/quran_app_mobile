class ReciterModel {
  final int id;
  final String name;
  final String riwayah;
  final String identifier;
  final int bitrate;
  final String assetImage;
  final String fallbackUrl;

  const ReciterModel({
    required this.id,
    required this.name,
    required this.riwayah,
    required this.identifier,
    required this.bitrate,
    required this.assetImage,
    required this.fallbackUrl,
  });

  String getAudioUrl(int verseId) {
    return 'https://cdn.islamic.network/quran/audio/$bitrate/$identifier/$verseId.mp3';
  }

  static const ReciterModel defaultReciter = ReciterModel(
    id: 2,
    name: 'عبد الباسط عبد الصمد',
    riwayah: 'رواية حفص عن عاصم - مرتل',
    identifier: 'ar.abdulbasitmurattal',
    bitrate: 192,
    assetImage: 'assets/images/sheikhs/abdulbasit.png',
    fallbackUrl: 'https://upload.wikimedia.org/wikipedia/ar/thumb/7/73/%D8%B5%D9%88%D8%B1%D8%A9_%D8%B4%D8%AE%D8%B5%D9%8A%D8%A9_%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%A8%D8%A7%D8%B3%D8%B7_%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%B5%D9%85%D8%AF.png/330px-%D8%B5%D9%88%D8%B1%D8%A9_%D8%B4%D8%AE%D8%B5%D9%8A%D8%A9_%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%A8%D8%A7%D8%B3%D8%B7_%D8%B9%D8%A8%D8%AF_%D8%A7%D9%84%D8%B5%D9%85%D8%AF.png',
  );

  static const List<ReciterModel> defaultReciters = [
    ReciterModel(
      id: 1,
      name: 'مشاري العفاسي',
      riwayah: 'رواية حفص عن عاصم - مرتل',
      identifier: 'ar.alafasy',
      bitrate: 128,
      assetImage: 'assets/images/sheikhs/alafasy.jpg',
      fallbackUrl: 'https://upload.wikimedia.org/wikipedia/commons/thumb/2/24/%D0%9C%D0%B8%D1%88%D0%B0%D1%80%D0%B8_%D0%A0%D0%B0%D1%88%D0%B8%D0%B4.jpg/330px-%D0%9C%D0%B8%D1%88%D0%B0%D1%80%D0%B8_%D0%A0%D0%B0%D1%88%D0%B8%D0%B4.jpg',
    ),
    defaultReciter,
    ReciterModel(
      id: 3,
      name: 'محمود خليل الحصري',
      riwayah: 'رواية حفص عن عاصم - معلم',
      identifier: 'ar.husary',
      bitrate: 128,
      assetImage: 'assets/images/sheikhs/husary.jpg',
      fallbackUrl: 'https://upload.wikimedia.org/wikipedia/commons/7/70/Hussary.jpg',
    ),
    ReciterModel(
      id: 4,
      name: 'محمد صديق المنشاوي',
      riwayah: 'رواية حفص عن عاصم - مرتل',
      identifier: 'ar.minshawi',
      bitrate: 128,
      assetImage: 'assets/images/sheikhs/minshawi.jpg',
      fallbackUrl: 'https://upload.wikimedia.org/wikipedia/commons/thumb/e/ee/Elminshwey.jpg/330px-Elminshwey.jpg',
    ),
    ReciterModel(
      id: 5,
      name: 'ماهر المعيقلي',
      riwayah: 'رواية حفص عن عاصم - مرتل',
      identifier: 'ar.mahermuaiqly',
      bitrate: 128,
      assetImage: 'assets/images/sheikhs/muaiqly.png',
      fallbackUrl: 'https://upload.wikimedia.org/wikipedia/commons/9/90/Maher_Al_Mueaqly.png',
    ),
  ];
}
