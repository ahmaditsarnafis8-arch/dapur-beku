class SellerSettings {
  const SellerSettings({
    required this.id,
    required this.storeName,
    required this.paymentInstruction,
    required this.waPhone,
    required this.waPairingCode,
    required this.waStatus,
    required this.aiMode,
    required this.aiPersona,
    required this.dailyOrderLimit,
    required this.stockAlertEnabled,
    required this.overOrderAlertEnabled,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountHolder,
    required this.staticQris,
    required this.shopeepayToken,
    required this.shopeepayStoreId,
    this.acceptCash = true,
    this.acceptTransfer = true,
    this.transferAutoApprove = true,
  });

  final String id;
  final String storeName;
  final String paymentInstruction;
  final String waPhone;
  final String waPairingCode;
  final String waStatus;
  final String aiMode;
  final String aiPersona;
  final int dailyOrderLimit;
  final bool stockAlertEnabled;
  final bool overOrderAlertEnabled;
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountHolder;
  final String staticQris;
  final String shopeepayToken;
  final String shopeepayStoreId;
  final bool acceptCash;
  final bool acceptTransfer;
  final bool transferAutoApprove;

  bool get isWaConnected => waStatus == 'connected';
  bool get isWaPairing => waStatus == 'pairing';
  bool get hasQris => staticQris.isNotEmpty;
  bool get hasShopeePayAuto => shopeepayToken.startsWith('B:');

  factory SellerSettings.empty() => const SellerSettings(
    id: 'default_store',
    storeName: 'Dapur Beku',
    paymentInstruction: '',
    waPhone: '',
    waPairingCode: '',
    waStatus: 'disconnected',
    aiMode: 'Otomatis',
    aiPersona: '',
    dailyOrderLimit: 10,
    stockAlertEnabled: true,
    overOrderAlertEnabled: true,
    bankName: 'BCA',
    bankAccountNumber: '',
    bankAccountHolder: '',
    staticQris: '',
    shopeepayToken: '',
    shopeepayStoreId: '',
    acceptCash: true,
    acceptTransfer: true,
    transferAutoApprove: true,
  );

  factory SellerSettings.fromMap(Map<String, dynamic> map) {
    return SellerSettings(
      id: map['id'] as String? ?? 'default_store',
      storeName: map['store_name'] as String? ?? 'Dapur Beku',
      paymentInstruction: map['payment_instruction'] as String? ?? '',
      waPhone: map['wa_phone'] as String? ?? '',
      waPairingCode: map['wa_pairing_code'] as String? ?? '',
      waStatus: map['wa_status'] as String? ?? 'disconnected',
      aiMode: map['ai_mode'] as String? ?? 'Otomatis',
      aiPersona: map['ai_persona'] as String? ?? '',
      dailyOrderLimit: (map['daily_order_limit'] as num?)?.toInt() ?? 10,
      stockAlertEnabled: map['stock_alert_enabled'] as bool? ?? true,
      overOrderAlertEnabled: map['over_order_alert_enabled'] as bool? ?? true,
      bankName: map['bank_name'] as String? ?? '',
      bankAccountNumber: map['bank_account_number'] as String? ?? '',
      bankAccountHolder: map['bank_account_holder'] as String? ?? '',
      staticQris: map['static_qris'] as String? ?? '',
      shopeepayToken: map['shopeepay_token'] as String? ?? '',
      shopeepayStoreId: map['shopeepay_store_id'] as String? ?? '',
      acceptCash: map['accept_cash'] as bool? ?? true,
      acceptTransfer: map['accept_transfer'] as bool? ?? true,
      transferAutoApprove: map['transfer_auto_approve'] as bool? ?? true,
    );
  }
}

class SellerProfile {
  const SellerProfile({
    required this.id,
    required this.storeName,
    required this.email,
    this.ownerName,
    this.storePhone,
  });

  final String id;
  final String storeName;
  final String email;
  final String? ownerName;
  final String? storePhone;

  factory SellerProfile.fromMap(Map<String, dynamic> map) {
    return SellerProfile(
      id: map['id'] as String? ?? '',
      storeName: map['store_name'] as String? ?? 'Dapur Beku',
      email: map['email'] as String? ?? '',
      ownerName: map['owner_name'] as String?,
      storePhone: map['store_phone'] as String?,
    );
  }
}
