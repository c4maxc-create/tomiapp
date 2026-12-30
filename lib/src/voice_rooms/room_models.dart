import '../accounts/account_models.dart';

class VoiceMember {
  VoiceMember(Map<String, dynamic> d)
    : user = AccountUser.fromJson(d['user'] as Map<String, dynamic>),
      identity = d['identity'] as String,
      role = d['role'] as String,
      seat = (d['seat'] as num?)?.toInt(),
      micAllowed = d['micAllowed'] == true,
      requestedAt = d['requestedAt'] as String?;
  final AccountUser user;
  final String identity, role;
  final int? seat;
  final bool micAllowed;
  final String? requestedAt;
  int get roleRank => switch (role) {
    'owner' => 3,
    'deputy' => 2,
    'moderator' => 1,
    _ => 0,
  };
  String get roleLabel => switch (role) {
    'owner' => 'المالك',
    'deputy' => 'نائب الروم',
    'moderator' => 'مشرف',
    _ => seat == null ? 'مستمع' : 'متحدث',
  };
}

class RoomSupporter {
  RoomSupporter(Map<String, dynamic> d)
    : rank = (d['rank'] as num?)?.toInt() ?? 0,
      user = AccountUser.fromJson(d['user'] as Map<String, dynamic>),
      points = (d['points'] as num?)?.toInt() ?? 0;
  final int rank;
  final AccountUser user;
  final int points;
}

class VoiceRoom {
  VoiceRoom(this.data);
  final Map<String, dynamic> data;
  Map<String, dynamic> get preferences =>
      data['preferences'] as Map<String, dynamic>? ?? const {};
  bool get favorite => preferences['favorite'] == true;
  bool get following => preferences['following'] == true;
  int get preferenceRevision => (preferences['revision'] as num?)?.toInt() ?? 0;
  int get followers => (preferences['followers'] as num?)?.toInt() ?? 0;
  VoiceRoom preservePreferences(VoiceRoom old) =>
      preferenceRevision >= old.preferenceRevision
      ? this
      : VoiceRoom({...data, 'preferences': old.preferences});
  String get id => data['id'] as String;
  int? get level => (data['level'] as num?)?.toInt();
  int get levelXp => (data['levelXp'] as num?)?.toInt() ?? 0;
  int get levelCoins => (data['levelCoins'] as num?)?.toInt() ?? 0;
  int? get levelNext => (data['levelNext'] as num?)?.toInt();
  int get levelStart => (data['levelStart'] as num?)?.toInt() ?? 0;
  int get levelRemaining =>
      (data['levelRemaining'] as num?)?.toInt() ??
      (levelNext == null ? 0 : (levelNext! - levelXp).clamp(0, levelNext!));
  String? get levelBadge => data['levelBadge'] as String?;
  String? get levelBadgeLabel => data['levelBadgeLabel'] as String?;
  int get maxModerators => (data['maxModerators'] as num?)?.toInt() ?? 2;
  int get maxDeputies => (data['maxDeputies'] as num?)?.toInt() ?? 0;
  bool get companionUnlocked =>
      data['companionUnlocked'] != false &&
      features['companionUnlocked'] != false;
  bool get companionOptionEnabled =>
      features['companionOptionEnabled'] != false;
  bool get customBackgroundUnlocked => data['customBackgroundUnlocked'] == true;
  bool get unlimitedListeners => data['unlimitedListeners'] != false;
  bool get advanced => data['tier'] == 'advanced';
  String? get publicId => data['publicId'] as String?;
  String? get expiresAt => data['expiresAt'] as String?;
  String get title => data['title'] as String;
  String get ownerId => data['ownerId'] as String;
  int get capacity => (data['capacity'] as num?)?.toInt() ?? 30;
  int get seatCount => (data['seatCount'] as num).toInt();
  int get visibleSeats {
    final raw = (features['visibleSeats'] as num?)?.toInt();
    if (raw == null) return seatCount;
    return raw.clamp(2, seatCount);
  }
  int get memberCount => (data['memberCount'] as num).toInt();
  int get revision => (data['revision'] as num).toInt();
  bool get closed => data['state'] != 'open';
  bool get canControl => data['canControl'] == true;
  bool get pending => data['moderationPending'] == true;
  Map<String, dynamic> get features =>
      data['features'] as Map<String, dynamic>? ?? const {};
  AccountUser? get owner => data['owner'] is Map<String, dynamic>
      ? AccountUser.fromJson(data['owner'] as Map<String, dynamic>)
      : member(ownerId)?.user;
  String get announcement => features['announcement'] as String? ?? '';
  String get category => features['category'] as String? ?? 'الأصدقاء';
  String get mode => features['mode'] as String? ?? 'عادي';
  String get background => features['background'] as String? ?? 'ocean';
  String get theme => features['theme'] as String? ?? 'gold';
  String get picture => features['picture'] as String? ?? 'headphones';
  int get totalMembers => (features['totalMembers'] as num?)?.toInt() ?? memberCount;
  int get todayXp => (features['todayXp'] as num?)?.toInt() ?? 0;
  int get todayStayXp => (features['todayStayXp'] as num?)?.toInt() ?? 0;
  int get todayStayMax => (features['todayStayMax'] as num?)?.toInt() ?? 5000;
  int get myTodayStayXp => (features['myTodayStayXp'] as num?)?.toInt() ?? 0;
  int get todayGiftXp => (features['todayGiftXp'] as num?)?.toInt() ?? todayXp;
  int get todayGiftMax => (features['todayGiftMax'] as num?)?.toInt() ?? 120000;
  int get myTodayGiftXp => (features['myTodayGiftXp'] as num?)?.toInt() ?? 0;
  int get todayMaxXp => (features['todayMaxXp'] as num?)?.toInt() ?? 125000;
  String get region => features['region'] as String? ?? 'العراق';
  Map<String, dynamic>? get activeRedPacket =>
      features['activeRedPacket'] as Map<String, dynamic>?;
  Map<String, dynamic>? get image => features['image'] as Map<String, dynamic>?;
  Map<String, dynamic>? get customBackground =>
      features['customBackground'] as Map<String, dynamic>?;
  bool get companionEnabled => features['companionEnabled'] != false;
  bool get chatDisabled => features['chatDisabled'] == true;
  bool get imagesDisabled => features['imagesDisabled'] == true;
  bool get highQuality => features['highQuality'] != false;
  bool get passwordRequired => features['passwordRequired'] == true;
  Map<String, dynamic>? get invitation =>
      features['invitation'] as Map<String, dynamic>?;
  List<RoomSupporter> get topSupporters =>
      (features['topSupporters'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(RoomSupporter.new)
          .toList();
  List<RoomEvent> get events => (features['events'] as List? ?? [])
      .map((d) => RoomEvent(d as Map<String, dynamic>))
      .toList();
  bool seatLocked(int seat) => (features['seats'] as List? ?? []).any(
    (s) => s['seat'] == seat && s['locked'] == true,
  );
  bool seatMuted(int seat) => (features['seats'] as List? ?? []).any(
    (s) => s['seat'] == seat && s['muted'] == true,
  );
  List<VoiceMember> get members => (data['members'] as List? ?? [])
      .map((d) => VoiceMember(d as Map<String, dynamic>))
      .toList();
  VoiceMember? member(String? id) {
    for (final m in members) {
      if (m.user.id == id) return m;
    }
    return null;
  }

  VoiceMember? seated(int seat) {
    for (final m in members) {
      if (m.seat == seat) return m;
    }
    return null;
  }
}

class RoomGift {
  RoomGift(Map<String, dynamic> d)
    : id = d['id'] as String,
      name = d['name'] as String,
      icon = d['icon'] as String,
      category = d['category'] as String,
      price = (d['price'] as num).toInt(),
      charisma =
          (d['charisma'] as num?)?.toDouble() ??
          ((d['price'] as num).toInt() * 0.2);
  final String id, name, icon, category;
  final int price;
  final double charisma;
}

class RoomEvent {
  RoomEvent(this.data);
  final Map<String, dynamic> data;
  int get sequence => (data['sequence'] as num).toInt();
  String get kind => data['kind'] as String;
  bool get isReaction => kind == 'reaction';
  bool get isRedPacket => kind == 'red_packet';
  Map<String, dynamic>? get effect => data['effect'] as Map<String, dynamic>?;
  String get text => data['text'] as String? ?? '';
  String get reactionBadge => text.split('\n').first;
  String get displayBody =>
      text.contains('\n') ? text.split('\n').skip(1).join(' ') : text;
  AccountUser get actor =>
      AccountUser.fromJson(data['actor'] as Map<String, dynamic>);
  Map<String, dynamic>? get gift => data['gift'] as Map<String, dynamic>?;
  AccountUser? get recipient => gift?['recipient'] is Map<String, dynamic>
      ? AccountUser.fromJson(gift!['recipient'] as Map<String, dynamic>)
      : null;
  Map<String, dynamic>? get image => data['image'] as Map<String, dynamic>?;
}
