enum HandoverSlot {
  frontOptical,
  rearMount,
  serialLabel,
  damageLog,
}

extension HandoverSlotX on HandoverSlot {
  String get title {
    switch (this) {
      case HandoverSlot.frontOptical:
        return 'Front View / Optical Element';
      case HandoverSlot.rearMount:
        return 'Rear View / Mount & Connectors';
      case HandoverSlot.serialLabel:
        return 'Serial Number Label';
      case HandoverSlot.damageLog:
        return 'Pre-existing Scratches, Dents, or Flaws Log';
    }
  }

  String get shortTitle {
    switch (this) {
      case HandoverSlot.frontOptical:
        return 'Front / Lens';
      case HandoverSlot.rearMount:
        return 'Rear / Mount';
      case HandoverSlot.serialLabel:
        return 'Serial Tag';
      case HandoverSlot.damageLog:
        return 'Flaws Log';
    }
  }

  String get instruction {
    switch (this) {
      case HandoverSlot.frontOptical:
        return 'Frame the front glass, tent canopy, box lid, or faceplate clearly in good lighting.';
      case HandoverSlot.rearMount:
        return 'Capture rear LCD, bayonet mount contacts, zippers, or I/O jacks to document condition.';
      case HandoverSlot.serialLabel:
        return 'Photograph the engraved plate or serial sticker matching the registered gear ID.';
      case HandoverSlot.damageLog:
        return 'Document any pre-existing scuffs, micro-scratches, or confirm mint baseline.';
    }
  }

  String get tagCode {
    switch (this) {
      case HandoverSlot.frontOptical:
        return 'FRONT-OPTICS-OK';
      case HandoverSlot.rearMount:
        return 'REAR-MOUNT-OK';
      case HandoverSlot.serialLabel:
        return 'SERIAL-TAG-OK';
      case HandoverSlot.damageLog:
        return 'BASELINE-FLAW-LOG';
    }
  }
}

enum DamageSeverity {
  none,
  minor,
  notable,
}

extension DamageSeverityX on DamageSeverity {
  String get label {
    switch (this) {
      case DamageSeverity.none:
        return 'Clean / Mint';
      case DamageSeverity.minor:
        return 'Minor Scuffs';
      case DamageSeverity.notable:
        return 'Visible Dent / Flaw';
    }
  }
}

class HandoverPhotoEntry {
  final HandoverSlot slot;
  final String? localFilePath;
  final String? demoImageUrl;
  final String? remoteUrl;
  final bool isDemo;
  final DateTime capturedAt;
  final double latitude;
  final double longitude;
  final String verificationHash;

  const HandoverPhotoEntry({
    required this.slot,
    this.localFilePath,
    this.demoImageUrl,
    this.remoteUrl,
    this.isDemo = false,
    required this.capturedAt,
    required this.latitude,
    required this.longitude,
    required this.verificationHash,
  });

  String get gpsCoordinates =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';

  Map<String, dynamic> toJson() {
    return {
      'slot': slot.name,
      'remote_url': remoteUrl ?? demoImageUrl ?? '',
      'is_demo': isDemo,
      'captured_at': capturedAt.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'verification_hash': verificationHash,
    };
  }
}

class HandoverReport {
  final String id;
  final String bookingId;
  final String itemId;
  final String serialNumberExpected;
  final bool serialMatched;
  final DamageSeverity damageSeverity;
  final String damageNotes;
  final Map<HandoverSlot, HandoverPhotoEntry> entries;
  final DateTime? sealedAt;

  const HandoverReport({
    required this.id,
    required this.bookingId,
    required this.itemId,
    required this.serialNumberExpected,
    this.serialMatched = true,
    this.damageSeverity = DamageSeverity.none,
    this.damageNotes = '',
    this.entries = const {},
    this.sealedAt,
  });

  int get completedPhotoCount => entries.length;
  bool get isComplete => entries.length == HandoverSlot.values.length;

  HandoverReport copyWith({
    bool? serialMatched,
    DamageSeverity? damageSeverity,
    String? damageNotes,
    Map<HandoverSlot, HandoverPhotoEntry>? entries,
    DateTime? sealedAt,
  }) {
    return HandoverReport(
      id: id,
      bookingId: bookingId,
      itemId: itemId,
      serialNumberExpected: serialNumberExpected,
      serialMatched: serialMatched ?? this.serialMatched,
      damageSeverity: damageSeverity ?? this.damageSeverity,
      damageNotes: damageNotes ?? this.damageNotes,
      entries: entries ?? this.entries,
      sealedAt: sealedAt ?? this.sealedAt,
    );
  }
}
