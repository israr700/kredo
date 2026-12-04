class Currency {
  final String code;
  final String symbol;
  final String name;
  final String flag;
  const Currency(this.code, this.symbol, this.name, this.flag);
}

/// Popular currencies first. (The full 150+ list comes in a later step.)
const kCurrencies = <Currency>[
  Currency('PKR', 'Rs', 'Pakistani Rupee', '🇵🇰'),
  Currency('USD', '\$', 'US Dollar', '🇺🇸'),
  Currency('EUR', '€', 'Euro', '🇪🇺'),
  Currency('GBP', '£', 'British Pound', '🇬🇧'),
  Currency('INR', '₹', 'Indian Rupee', '🇮🇳'),
  Currency('AED', 'AED', 'UAE Dirham', '🇦🇪'),
  Currency('SAR', 'SAR', 'Saudi Riyal', '🇸🇦'),
  Currency('QAR', 'QAR', 'Qatari Riyal', '🇶🇦'),
  Currency('KWD', 'KWD', 'Kuwaiti Dinar', '🇰🇼'),
  Currency('OMR', 'OMR', 'Omani Rial', '🇴🇲'),
  Currency('BHD', 'BHD', 'Bahraini Dinar', '🇧🇭'),
  Currency('BDT', '৳', 'Bangladeshi Taka', '🇧🇩'),
  Currency('NPR', 'Rs', 'Nepalese Rupee', '🇳🇵'),
  Currency('LKR', 'Rs', 'Sri Lankan Rupee', '🇱🇰'),
  Currency('AFN', '؋', 'Afghan Afghani', '🇦🇫'),
  Currency('TRY', '₺', 'Turkish Lira', '🇹🇷'),
  Currency('EGP', 'E£', 'Egyptian Pound', '🇪🇬'),
  Currency('NGN', '₦', 'Nigerian Naira', '🇳🇬'),
  Currency('KES', 'KSh', 'Kenyan Shilling', '🇰🇪'),
  Currency('ZAR', 'R', 'South African Rand', '🇿🇦'),
  Currency('IDR', 'Rp', 'Indonesian Rupiah', '🇮🇩'),
  Currency('MYR', 'RM', 'Malaysian Ringgit', '🇲🇾'),
  Currency('PHP', '₱', 'Philippine Peso', '🇵🇭'),
  Currency('THB', '฿', 'Thai Baht', '🇹🇭'),
  Currency('VND', '₫', 'Vietnamese Dong', '🇻🇳'),
  Currency('CNY', '¥', 'Chinese Yuan', '🇨🇳'),
  Currency('JPY', '¥', 'Japanese Yen', '🇯🇵'),
  Currency('KRW', '₩', 'South Korean Won', '🇰🇷'),
  Currency('CAD', 'C\$', 'Canadian Dollar', '🇨🇦'),
  Currency('AUD', 'A\$', 'Australian Dollar', '🇦🇺'),
  Currency('BRL', 'R\$', 'Brazilian Real', '🇧🇷'),
  Currency('MXN', 'MX\$', 'Mexican Peso', '🇲🇽'),
];

Currency currencyOf(String code) => kCurrencies.firstWhere((c) => c.code == code, orElse: () => kCurrencies.first);
