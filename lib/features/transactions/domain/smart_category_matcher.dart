import '../../wallets/models/category_model.dart';
import '../models/transaction_model.dart';

/// Helper murni untuk mencocokkan teks (hasil dikte suara / OCR struk)
/// terhadap daftar kategori dan kontak milik pengguna secara offline.
class SmartCategoryMatcher {
  const SmartCategoryMatcher._();

  static const Map<String, List<String>> _keywordBuckets =
      <String, List<String>>{
    'utensils': <String>[
      'makan',
      'minum',
      'nasi',
      'bakso',
      'mie',
      'soto',
      'ayam',
      'sate',
      'kopi',
      'coffee',
      'teh',
      'boba',
      'sarapan',
      'lunch',
      'dinner',
      'breakfast',
      'resto',
      'restaurant',
      'warung',
      'cafe',
      'kafe',
      'bakery',
      'roti',
      'kfc',
      'mcd',
      'mcdonald',
      'starbucks',
      'jco',
      'chatime',
      'mixue',
      'gofood',
      'grabfood',
      'shopeefood',
      'jajanan',
      'jajan',
      'snack',
      'kantin',
      'padang',
      'geprek',
      'pecel',
      'warteg',
    ],
    'car': <String>[
      'bensin',
      'pertamax',
      'pertalite',
      'solar',
      'bbm',
      'spbu',
      'pertamina',
      'shell',
      'vivo',
      'parkir',
      'parking',
      'tol',
      'toll',
      'ojek',
      'ojol',
      'gojek',
      'grab',
      'goride',
      'gocar',
      'maxim',
      'indrive',
      'taksi',
      'taxi',
      'bluebird',
      'kereta',
      'krl',
      'mrt',
      'lrt',
      'bus',
      'transjakarta',
      'tiket',
      'pesawat',
      'servis',
      'bengkel',
      'oli',
      'cuci motor',
      'cuci mobil',
      'transport',
      'fuel',
      'gas',
    ],
    'shopping_bag': <String>[
      'belanja',
      'indomaret',
      'alfamart',
      'alfamidi',
      'superindo',
      'hypermart',
      'transmart',
      'lottemart',
      'minimarket',
      'supermarket',
      'pasar',
      'groceries',
      'grocery',
      'sabun',
      'sampo',
      'odol',
      'detergen',
      'beras',
      'telur',
      'minyak goreng',
      'galon',
      'aqua',
      'tisu',
      'tokopedia',
      'shopee',
      'lazada',
      'blibli',
      'baju',
      'sepatu',
      'apotek',
      'obat',
      'kimia farma',
      'guardian',
      'watsons',
    ],
    'zap': <String>[
      'listrik',
      'pln',
      'token',
      'pulsa',
      'kuota',
      'paket data',
      'internet',
      'wifi',
      'indihome',
      'biznet',
      'firstmedia',
      'telkomsel',
      'indosat',
      'xl',
      'tri',
      'smartfren',
      'pdam',
      'air',
      'tagihan',
      'bill',
      'bpjs',
      'kos',
      'kost',
      'kontrakan',
      'sewa',
      'rent',
      'cicilan',
      'pajak',
      'admin',
    ],
    'coffee': <String>[
      'hiburan',
      'nongkrong',
      'nonton',
      'bioskop',
      'xxi',
      'cgv',
      'cinepolis',
      'movie',
      'film',
      'netflix',
      'spotify',
      'youtube',
      'game',
      'steam',
      'topup',
      'karaoke',
      'wisata',
      'liburan',
      'hotel',
      'rekreasi',
      'gym',
      'futsal',
      'badminton',
    ],
    'briefcase': <String>[
      'gaji',
      'upah',
      'salary',
      'payroll',
      'honor',
      'tunjangan',
      'uang makan',
      'lembur',
      'thr',
    ],
    'store': <String>[
      'usaha',
      'jualan',
      'omzet',
      'dagang',
      'penjualan',
      'profit',
      'komisi',
      'freelance',
      'proyek',
      'project',
      'klien',
      'client',
      'business',
    ],
    'gift': <String>[
      'bonus',
      'hadiah',
      'kado',
      'angpao',
      'cashback',
      'reimburse',
      'pemberian',
      'gift',
      'reward',
      'dividen',
    ],
    'sparkles': <String>[
      'kecantikan',
      'skincare',
      'makeup',
      'kosmetik',
      'cosmetic',
      'serum',
      'sunscreen',
      'facial',
      'parfum',
      'sociolla',
      'beauty',
    ],
    'scissors': <String>[
      'salon',
      'barbershop',
      'potong rambut',
      'pangkas',
      'creambath',
      'haircut',
    ],
    'washing_machine': <String>['laundry', 'cuci baju', 'setrika'],
    'heart_handshake': <String>[
      'donasi',
      'sedekah',
      'zakat',
      'infaq',
      'sumbangan',
      'charity',
    ],
    'book_open': <String>['buku', 'kursus', 'les', 'spp', 'kuliah', 'sekolah'],
  };

  /// Mencari ID kategori paling relevan untuk [trxType] berdasarkan [rawText].
  static int? matchCategoryId({
    required String rawText,
    required String trxType,
    required List<CategoryModel> categories,
  }) {
    if (trxType != 'EXPENSE' && trxType != 'INCOME') {
      return null;
    }
    final List<CategoryModel> scoped =
        categories.where((CategoryModel c) => c.type == trxType).toList();
    if (scoped.isEmpty) {
      return null;
    }

    final String lower = rawText.toLowerCase();

    // 1. Kecocokan langsung terhadap nama kategori kustom/bawaan pengguna
    for (final CategoryModel cat in scoped) {
      final String catLower = cat.name.toLowerCase().trim();
      if (catLower.length >= 3 && lower.contains(catLower)) {
        return cat.id;
      }
      final List<String> nameWords = catLower
          .split(RegExp(r'[^a-z0-9]+'))
          .where((String w) => w.length >= 4 && w != 'lainnya' && w != 'other')
          .toList();
      for (final String w in nameWords) {
        if (_containsWord(lower, w)) {
          return cat.id;
        }
      }
    }

    // 2. Kecocokan melalui kamus kata kunci -> icon_name
    int bestScore = 0;
    String? bestIcon;
    for (final MapEntry<String, List<String>> entry in _keywordBuckets.entries) {
      int score = 0;
      for (final String keyword in entry.value) {
        if (keyword.contains(' ')) {
          if (lower.contains(keyword)) {
            score += 2;
          }
        } else if (_containsWord(lower, keyword)) {
          score += 1;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestIcon = entry.key;
      }
    }

    if (bestIcon != null && bestScore > 0) {
      for (final CategoryModel cat in scoped) {
        if (cat.iconName == bestIcon) {
          return cat.id;
        }
      }
    }

    return null;
  }

  /// Mencari kontak yang namanya disebut di dalam transkrip suara.
  static ContactOptionModel? matchContact({
    required String rawText,
    required List<ContactOptionModel> contacts,
  }) {
    if (contacts.isEmpty) {
      return null;
    }
    final String lower = rawText.toLowerCase();
    // Urutkan dari nama terpanjang agar "Budi Santoso" menang atas "Budi"
    final List<ContactOptionModel> sorted = List<ContactOptionModel>.of(contacts)
      ..sort((ContactOptionModel a, ContactOptionModel b) =>
          b.name.length.compareTo(a.name.length));

    for (final ContactOptionModel contact in sorted) {
      final String name = contact.name.trim().toLowerCase();
      if (name.length < 2) {
        continue;
      }
      if (_containsWord(lower, name)) {
        return contact;
      }
    }
    return null;
  }

  static bool _containsWord(String haystack, String needle) {
    final String escaped = RegExp.escape(needle);
    return RegExp('(?:^|[^a-z0-9])$escaped(?:[^a-z0-9]|\$)').hasMatch(haystack);
  }
}
