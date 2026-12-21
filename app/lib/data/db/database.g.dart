// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SpeciesTableTable extends SpeciesTable
    with TableInfo<$SpeciesTableTable, SpeciesEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpeciesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameKeyMeta = const VerificationMeta(
    'nameKey',
  );
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
    'name_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, nameKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'species_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpeciesEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(
        _nameKeyMeta,
        nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nameKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpeciesEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpeciesEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_key'],
      )!,
    );
  }

  @override
  $SpeciesTableTable createAlias(String alias) {
    return $SpeciesTableTable(attachedDatabase, alias);
  }
}

class SpeciesEntry extends DataClass implements Insertable<SpeciesEntry> {
  final String id;
  final String name;
  final String nameKey;
  const SpeciesEntry({
    required this.id,
    required this.name,
    required this.nameKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['name_key'] = Variable<String>(nameKey);
    return map;
  }

  SpeciesTableCompanion toCompanion(bool nullToAbsent) {
    return SpeciesTableCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
    );
  }

  factory SpeciesEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpeciesEntry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameKey: serializer.fromJson<String>(json['nameKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'nameKey': serializer.toJson<String>(nameKey),
    };
  }

  SpeciesEntry copyWith({String? id, String? name, String? nameKey}) =>
      SpeciesEntry(
        id: id ?? this.id,
        name: name ?? this.name,
        nameKey: nameKey ?? this.nameKey,
      );
  SpeciesEntry copyWithCompanion(SpeciesTableCompanion data) {
    return SpeciesEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpeciesEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, nameKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpeciesEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameKey == this.nameKey);
}

class SpeciesTableCompanion extends UpdateCompanion<SpeciesEntry> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> nameKey;
  final Value<int> rowid;
  const SpeciesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpeciesTableCompanion.insert({
    required String id,
    required String name,
    required String nameKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nameKey = Value(nameKey);
  static Insertable<SpeciesEntry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? nameKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameKey != null) 'name_key': nameKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpeciesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? nameKey,
    Value<int>? rowid,
  }) {
    return SpeciesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpeciesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpotsTableTable extends SpotsTable
    with TableInfo<$SpotsTableTable, SpotEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpotsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesIdMeta = const VerificationMeta(
    'speciesId',
  );
  @override
  late final GeneratedColumn<String> speciesId = GeneratedColumn<String>(
    'species_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES species_table (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, speciesId, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spots_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpotEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('species_id')) {
      context.handle(
        _speciesIdMeta,
        speciesId.isAcceptableOrUnknown(data['species_id']!, _speciesIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, speciesId},
  ];
  @override
  SpotEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpotEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      speciesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SpotsTableTable createAlias(String alias) {
    return $SpotsTableTable(attachedDatabase, alias);
  }
}

class SpotEntry extends DataClass implements Insertable<SpotEntry> {
  final String id;
  final String? speciesId;
  final String? name;
  final DateTime createdAt;
  const SpotEntry({
    required this.id,
    this.speciesId,
    this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || speciesId != null) {
      map['species_id'] = Variable<String>(speciesId);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SpotsTableCompanion toCompanion(bool nullToAbsent) {
    return SpotsTableCompanion(
      id: Value(id),
      speciesId: speciesId == null && nullToAbsent
          ? const Value.absent()
          : Value(speciesId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory SpotEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpotEntry(
      id: serializer.fromJson<String>(json['id']),
      speciesId: serializer.fromJson<String?>(json['speciesId']),
      name: serializer.fromJson<String?>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'speciesId': serializer.toJson<String?>(speciesId),
      'name': serializer.toJson<String?>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SpotEntry copyWith({
    String? id,
    Value<String?> speciesId = const Value.absent(),
    Value<String?> name = const Value.absent(),
    DateTime? createdAt,
  }) => SpotEntry(
    id: id ?? this.id,
    speciesId: speciesId.present ? speciesId.value : this.speciesId,
    name: name.present ? name.value : this.name,
    createdAt: createdAt ?? this.createdAt,
  );
  SpotEntry copyWithCompanion(SpotsTableCompanion data) {
    return SpotEntry(
      id: data.id.present ? data.id.value : this.id,
      speciesId: data.speciesId.present ? data.speciesId.value : this.speciesId,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpotEntry(')
          ..write('id: $id, ')
          ..write('speciesId: $speciesId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, speciesId, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpotEntry &&
          other.id == this.id &&
          other.speciesId == this.speciesId &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class SpotsTableCompanion extends UpdateCompanion<SpotEntry> {
  final Value<String> id;
  final Value<String?> speciesId;
  final Value<String?> name;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SpotsTableCompanion({
    this.id = const Value.absent(),
    this.speciesId = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpotsTableCompanion.insert({
    required String id,
    this.speciesId = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<SpotEntry> custom({
    Expression<String>? id,
    Expression<String>? speciesId,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (speciesId != null) 'species_id': speciesId,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpotsTableCompanion copyWith({
    Value<String>? id,
    Value<String?>? speciesId,
    Value<String?>? name,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SpotsTableCompanion(
      id: id ?? this.id,
      speciesId: speciesId ?? this.speciesId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (speciesId.present) {
      map['species_id'] = Variable<String>(speciesId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpotsTableCompanion(')
          ..write('id: $id, ')
          ..write('speciesId: $speciesId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpotPartsTableTable extends SpotPartsTable
    with TableInfo<$SpotPartsTableTable, SpotPartEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpotPartsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _spotIdMeta = const VerificationMeta('spotId');
  @override
  late final GeneratedColumn<String> spotId = GeneratedColumn<String>(
    'spot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES spots_table (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centerLatitudeMeta = const VerificationMeta(
    'centerLatitude',
  );
  @override
  late final GeneratedColumn<double> centerLatitude = GeneratedColumn<double>(
    'center_latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _centerLongitudeMeta = const VerificationMeta(
    'centerLongitude',
  );
  @override
  late final GeneratedColumn<double> centerLongitude = GeneratedColumn<double>(
    'center_longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _radiusMetersMeta = const VerificationMeta(
    'radiusMeters',
  );
  @override
  late final GeneratedColumn<double> radiusMeters = GeneratedColumn<double>(
    'radius_meters',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    spotId,
    kind,
    centerLatitude,
    centerLongitude,
    radiusMeters,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spot_parts_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpotPartEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('spot_id')) {
      context.handle(
        _spotIdMeta,
        spotId.isAcceptableOrUnknown(data['spot_id']!, _spotIdMeta),
      );
    } else if (isInserting) {
      context.missing(_spotIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('center_latitude')) {
      context.handle(
        _centerLatitudeMeta,
        centerLatitude.isAcceptableOrUnknown(
          data['center_latitude']!,
          _centerLatitudeMeta,
        ),
      );
    }
    if (data.containsKey('center_longitude')) {
      context.handle(
        _centerLongitudeMeta,
        centerLongitude.isAcceptableOrUnknown(
          data['center_longitude']!,
          _centerLongitudeMeta,
        ),
      );
    }
    if (data.containsKey('radius_meters')) {
      context.handle(
        _radiusMetersMeta,
        radiusMeters.isAcceptableOrUnknown(
          data['radius_meters']!,
          _radiusMetersMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpotPartEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpotPartEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      spotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spot_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      centerLatitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_latitude'],
      ),
      centerLongitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_longitude'],
      ),
      radiusMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}radius_meters'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SpotPartsTableTable createAlias(String alias) {
    return $SpotPartsTableTable(attachedDatabase, alias);
  }
}

class SpotPartEntry extends DataClass implements Insertable<SpotPartEntry> {
  final String id;
  final String spotId;
  final String kind;
  final double? centerLatitude;
  final double? centerLongitude;
  final double? radiusMeters;
  final DateTime createdAt;
  const SpotPartEntry({
    required this.id,
    required this.spotId,
    required this.kind,
    this.centerLatitude,
    this.centerLongitude,
    this.radiusMeters,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['spot_id'] = Variable<String>(spotId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || centerLatitude != null) {
      map['center_latitude'] = Variable<double>(centerLatitude);
    }
    if (!nullToAbsent || centerLongitude != null) {
      map['center_longitude'] = Variable<double>(centerLongitude);
    }
    if (!nullToAbsent || radiusMeters != null) {
      map['radius_meters'] = Variable<double>(radiusMeters);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SpotPartsTableCompanion toCompanion(bool nullToAbsent) {
    return SpotPartsTableCompanion(
      id: Value(id),
      spotId: Value(spotId),
      kind: Value(kind),
      centerLatitude: centerLatitude == null && nullToAbsent
          ? const Value.absent()
          : Value(centerLatitude),
      centerLongitude: centerLongitude == null && nullToAbsent
          ? const Value.absent()
          : Value(centerLongitude),
      radiusMeters: radiusMeters == null && nullToAbsent
          ? const Value.absent()
          : Value(radiusMeters),
      createdAt: Value(createdAt),
    );
  }

  factory SpotPartEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpotPartEntry(
      id: serializer.fromJson<String>(json['id']),
      spotId: serializer.fromJson<String>(json['spotId']),
      kind: serializer.fromJson<String>(json['kind']),
      centerLatitude: serializer.fromJson<double?>(json['centerLatitude']),
      centerLongitude: serializer.fromJson<double?>(json['centerLongitude']),
      radiusMeters: serializer.fromJson<double?>(json['radiusMeters']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'spotId': serializer.toJson<String>(spotId),
      'kind': serializer.toJson<String>(kind),
      'centerLatitude': serializer.toJson<double?>(centerLatitude),
      'centerLongitude': serializer.toJson<double?>(centerLongitude),
      'radiusMeters': serializer.toJson<double?>(radiusMeters),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SpotPartEntry copyWith({
    String? id,
    String? spotId,
    String? kind,
    Value<double?> centerLatitude = const Value.absent(),
    Value<double?> centerLongitude = const Value.absent(),
    Value<double?> radiusMeters = const Value.absent(),
    DateTime? createdAt,
  }) => SpotPartEntry(
    id: id ?? this.id,
    spotId: spotId ?? this.spotId,
    kind: kind ?? this.kind,
    centerLatitude: centerLatitude.present
        ? centerLatitude.value
        : this.centerLatitude,
    centerLongitude: centerLongitude.present
        ? centerLongitude.value
        : this.centerLongitude,
    radiusMeters: radiusMeters.present ? radiusMeters.value : this.radiusMeters,
    createdAt: createdAt ?? this.createdAt,
  );
  SpotPartEntry copyWithCompanion(SpotPartsTableCompanion data) {
    return SpotPartEntry(
      id: data.id.present ? data.id.value : this.id,
      spotId: data.spotId.present ? data.spotId.value : this.spotId,
      kind: data.kind.present ? data.kind.value : this.kind,
      centerLatitude: data.centerLatitude.present
          ? data.centerLatitude.value
          : this.centerLatitude,
      centerLongitude: data.centerLongitude.present
          ? data.centerLongitude.value
          : this.centerLongitude,
      radiusMeters: data.radiusMeters.present
          ? data.radiusMeters.value
          : this.radiusMeters,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpotPartEntry(')
          ..write('id: $id, ')
          ..write('spotId: $spotId, ')
          ..write('kind: $kind, ')
          ..write('centerLatitude: $centerLatitude, ')
          ..write('centerLongitude: $centerLongitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    spotId,
    kind,
    centerLatitude,
    centerLongitude,
    radiusMeters,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpotPartEntry &&
          other.id == this.id &&
          other.spotId == this.spotId &&
          other.kind == this.kind &&
          other.centerLatitude == this.centerLatitude &&
          other.centerLongitude == this.centerLongitude &&
          other.radiusMeters == this.radiusMeters &&
          other.createdAt == this.createdAt);
}

class SpotPartsTableCompanion extends UpdateCompanion<SpotPartEntry> {
  final Value<String> id;
  final Value<String> spotId;
  final Value<String> kind;
  final Value<double?> centerLatitude;
  final Value<double?> centerLongitude;
  final Value<double?> radiusMeters;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SpotPartsTableCompanion({
    this.id = const Value.absent(),
    this.spotId = const Value.absent(),
    this.kind = const Value.absent(),
    this.centerLatitude = const Value.absent(),
    this.centerLongitude = const Value.absent(),
    this.radiusMeters = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpotPartsTableCompanion.insert({
    required String id,
    required String spotId,
    required String kind,
    this.centerLatitude = const Value.absent(),
    this.centerLongitude = const Value.absent(),
    this.radiusMeters = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       spotId = Value(spotId),
       kind = Value(kind);
  static Insertable<SpotPartEntry> custom({
    Expression<String>? id,
    Expression<String>? spotId,
    Expression<String>? kind,
    Expression<double>? centerLatitude,
    Expression<double>? centerLongitude,
    Expression<double>? radiusMeters,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (spotId != null) 'spot_id': spotId,
      if (kind != null) 'kind': kind,
      if (centerLatitude != null) 'center_latitude': centerLatitude,
      if (centerLongitude != null) 'center_longitude': centerLongitude,
      if (radiusMeters != null) 'radius_meters': radiusMeters,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpotPartsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? spotId,
    Value<String>? kind,
    Value<double?>? centerLatitude,
    Value<double?>? centerLongitude,
    Value<double?>? radiusMeters,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SpotPartsTableCompanion(
      id: id ?? this.id,
      spotId: spotId ?? this.spotId,
      kind: kind ?? this.kind,
      centerLatitude: centerLatitude ?? this.centerLatitude,
      centerLongitude: centerLongitude ?? this.centerLongitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (spotId.present) {
      map['spot_id'] = Variable<String>(spotId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (centerLatitude.present) {
      map['center_latitude'] = Variable<double>(centerLatitude.value);
    }
    if (centerLongitude.present) {
      map['center_longitude'] = Variable<double>(centerLongitude.value);
    }
    if (radiusMeters.present) {
      map['radius_meters'] = Variable<double>(radiusMeters.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpotPartsTableCompanion(')
          ..write('id: $id, ')
          ..write('spotId: $spotId, ')
          ..write('kind: $kind, ')
          ..write('centerLatitude: $centerLatitude, ')
          ..write('centerLongitude: $centerLongitude, ')
          ..write('radiusMeters: $radiusMeters, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpotPartVerticesTableTable extends SpotPartVerticesTable
    with TableInfo<$SpotPartVerticesTableTable, SpotPartVertexEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpotPartVerticesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _partIdMeta = const VerificationMeta('partId');
  @override
  late final GeneratedColumn<String> partId = GeneratedColumn<String>(
    'part_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES spot_parts_table (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    partId,
    position,
    latitude,
    longitude,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spot_part_vertices_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SpotPartVertexEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('part_id')) {
      context.handle(
        _partIdMeta,
        partId.isAcceptableOrUnknown(data['part_id']!, _partIdMeta),
      );
    } else if (isInserting) {
      context.missing(_partIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpotPartVertexEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpotPartVertexEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      partId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}part_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
    );
  }

  @override
  $SpotPartVerticesTableTable createAlias(String alias) {
    return $SpotPartVerticesTableTable(attachedDatabase, alias);
  }
}

class SpotPartVertexEntry extends DataClass
    implements Insertable<SpotPartVertexEntry> {
  final String id;
  final String partId;
  final int position;
  final double latitude;
  final double longitude;
  const SpotPartVertexEntry({
    required this.id,
    required this.partId,
    required this.position,
    required this.latitude,
    required this.longitude,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['part_id'] = Variable<String>(partId);
    map['position'] = Variable<int>(position);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    return map;
  }

  SpotPartVerticesTableCompanion toCompanion(bool nullToAbsent) {
    return SpotPartVerticesTableCompanion(
      id: Value(id),
      partId: Value(partId),
      position: Value(position),
      latitude: Value(latitude),
      longitude: Value(longitude),
    );
  }

  factory SpotPartVertexEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpotPartVertexEntry(
      id: serializer.fromJson<String>(json['id']),
      partId: serializer.fromJson<String>(json['partId']),
      position: serializer.fromJson<int>(json['position']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'partId': serializer.toJson<String>(partId),
      'position': serializer.toJson<int>(position),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
    };
  }

  SpotPartVertexEntry copyWith({
    String? id,
    String? partId,
    int? position,
    double? latitude,
    double? longitude,
  }) => SpotPartVertexEntry(
    id: id ?? this.id,
    partId: partId ?? this.partId,
    position: position ?? this.position,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
  );
  SpotPartVertexEntry copyWithCompanion(SpotPartVerticesTableCompanion data) {
    return SpotPartVertexEntry(
      id: data.id.present ? data.id.value : this.id,
      partId: data.partId.present ? data.partId.value : this.partId,
      position: data.position.present ? data.position.value : this.position,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpotPartVertexEntry(')
          ..write('id: $id, ')
          ..write('partId: $partId, ')
          ..write('position: $position, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, partId, position, latitude, longitude);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpotPartVertexEntry &&
          other.id == this.id &&
          other.partId == this.partId &&
          other.position == this.position &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude);
}

class SpotPartVerticesTableCompanion
    extends UpdateCompanion<SpotPartVertexEntry> {
  final Value<String> id;
  final Value<String> partId;
  final Value<int> position;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<int> rowid;
  const SpotPartVerticesTableCompanion({
    this.id = const Value.absent(),
    this.partId = const Value.absent(),
    this.position = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpotPartVerticesTableCompanion.insert({
    required String id,
    required String partId,
    required int position,
    required double latitude,
    required double longitude,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       partId = Value(partId),
       position = Value(position),
       latitude = Value(latitude),
       longitude = Value(longitude);
  static Insertable<SpotPartVertexEntry> custom({
    Expression<String>? id,
    Expression<String>? partId,
    Expression<int>? position,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (partId != null) 'part_id': partId,
      if (position != null) 'position': position,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpotPartVerticesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? partId,
    Value<int>? position,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<int>? rowid,
  }) {
    return SpotPartVerticesTableCompanion(
      id: id ?? this.id,
      partId: partId ?? this.partId,
      position: position ?? this.position,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (partId.present) {
      map['part_id'] = Variable<String>(partId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpotPartVerticesTableCompanion(')
          ..write('id: $id, ')
          ..write('partId: $partId, ')
          ..write('position: $position, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FindsTableTable extends FindsTable
    with TableInfo<$FindsTableTable, FindEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FindsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesIdMeta = const VerificationMeta(
    'speciesId',
  );
  @override
  late final GeneratedColumn<String> speciesId = GeneratedColumn<String>(
    'species_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES species_table (id)',
    ),
  );
  static const VerificationMeta _spotIdMeta = const VerificationMeta('spotId');
  @override
  late final GeneratedColumn<String> spotId = GeneratedColumn<String>(
    'spot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uncertainMeta = const VerificationMeta(
    'uncertain',
  );
  @override
  late final GeneratedColumn<bool> uncertain = GeneratedColumn<bool>(
    'uncertain',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("uncertain" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _foundAtMeta = const VerificationMeta(
    'foundAt',
  );
  @override
  late final GeneratedColumn<DateTime> foundAt = GeneratedColumn<DateTime>(
    'found_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    speciesId,
    spotId,
    latitude,
    longitude,
    quantity,
    uncertain,
    foundAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'finds_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<FindEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('species_id')) {
      context.handle(
        _speciesIdMeta,
        speciesId.isAcceptableOrUnknown(data['species_id']!, _speciesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesIdMeta);
    }
    if (data.containsKey('spot_id')) {
      context.handle(
        _spotIdMeta,
        spotId.isAcceptableOrUnknown(data['spot_id']!, _spotIdMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('uncertain')) {
      context.handle(
        _uncertainMeta,
        uncertain.isAcceptableOrUnknown(data['uncertain']!, _uncertainMeta),
      );
    }
    if (data.containsKey('found_at')) {
      context.handle(
        _foundAtMeta,
        foundAt.isAcceptableOrUnknown(data['found_at']!, _foundAtMeta),
      );
    } else if (isInserting) {
      context.missing(_foundAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FindEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FindEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      speciesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_id'],
      )!,
      spotId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spot_id'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      ),
      uncertain: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uncertain'],
      )!,
      foundAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}found_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FindsTableTable createAlias(String alias) {
    return $FindsTableTable(attachedDatabase, alias);
  }
}

class FindEntry extends DataClass implements Insertable<FindEntry> {
  final String id;
  final String speciesId;
  final String? spotId;
  final double? latitude;
  final double? longitude;
  final int? quantity;
  final bool uncertain;
  final DateTime foundAt;
  final DateTime createdAt;
  const FindEntry({
    required this.id,
    required this.speciesId,
    this.spotId,
    this.latitude,
    this.longitude,
    this.quantity,
    required this.uncertain,
    required this.foundAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['species_id'] = Variable<String>(speciesId);
    if (!nullToAbsent || spotId != null) {
      map['spot_id'] = Variable<String>(spotId);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || quantity != null) {
      map['quantity'] = Variable<int>(quantity);
    }
    map['uncertain'] = Variable<bool>(uncertain);
    map['found_at'] = Variable<DateTime>(foundAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FindsTableCompanion toCompanion(bool nullToAbsent) {
    return FindsTableCompanion(
      id: Value(id),
      speciesId: Value(speciesId),
      spotId: spotId == null && nullToAbsent
          ? const Value.absent()
          : Value(spotId),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      quantity: quantity == null && nullToAbsent
          ? const Value.absent()
          : Value(quantity),
      uncertain: Value(uncertain),
      foundAt: Value(foundAt),
      createdAt: Value(createdAt),
    );
  }

  factory FindEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FindEntry(
      id: serializer.fromJson<String>(json['id']),
      speciesId: serializer.fromJson<String>(json['speciesId']),
      spotId: serializer.fromJson<String?>(json['spotId']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      quantity: serializer.fromJson<int?>(json['quantity']),
      uncertain: serializer.fromJson<bool>(json['uncertain']),
      foundAt: serializer.fromJson<DateTime>(json['foundAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'speciesId': serializer.toJson<String>(speciesId),
      'spotId': serializer.toJson<String?>(spotId),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'quantity': serializer.toJson<int?>(quantity),
      'uncertain': serializer.toJson<bool>(uncertain),
      'foundAt': serializer.toJson<DateTime>(foundAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FindEntry copyWith({
    String? id,
    String? speciesId,
    Value<String?> spotId = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<int?> quantity = const Value.absent(),
    bool? uncertain,
    DateTime? foundAt,
    DateTime? createdAt,
  }) => FindEntry(
    id: id ?? this.id,
    speciesId: speciesId ?? this.speciesId,
    spotId: spotId.present ? spotId.value : this.spotId,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    quantity: quantity.present ? quantity.value : this.quantity,
    uncertain: uncertain ?? this.uncertain,
    foundAt: foundAt ?? this.foundAt,
    createdAt: createdAt ?? this.createdAt,
  );
  FindEntry copyWithCompanion(FindsTableCompanion data) {
    return FindEntry(
      id: data.id.present ? data.id.value : this.id,
      speciesId: data.speciesId.present ? data.speciesId.value : this.speciesId,
      spotId: data.spotId.present ? data.spotId.value : this.spotId,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      uncertain: data.uncertain.present ? data.uncertain.value : this.uncertain,
      foundAt: data.foundAt.present ? data.foundAt.value : this.foundAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FindEntry(')
          ..write('id: $id, ')
          ..write('speciesId: $speciesId, ')
          ..write('spotId: $spotId, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('quantity: $quantity, ')
          ..write('uncertain: $uncertain, ')
          ..write('foundAt: $foundAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    speciesId,
    spotId,
    latitude,
    longitude,
    quantity,
    uncertain,
    foundAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FindEntry &&
          other.id == this.id &&
          other.speciesId == this.speciesId &&
          other.spotId == this.spotId &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.quantity == this.quantity &&
          other.uncertain == this.uncertain &&
          other.foundAt == this.foundAt &&
          other.createdAt == this.createdAt);
}

class FindsTableCompanion extends UpdateCompanion<FindEntry> {
  final Value<String> id;
  final Value<String> speciesId;
  final Value<String?> spotId;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<int?> quantity;
  final Value<bool> uncertain;
  final Value<DateTime> foundAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const FindsTableCompanion({
    this.id = const Value.absent(),
    this.speciesId = const Value.absent(),
    this.spotId = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.quantity = const Value.absent(),
    this.uncertain = const Value.absent(),
    this.foundAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FindsTableCompanion.insert({
    required String id,
    required String speciesId,
    this.spotId = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.quantity = const Value.absent(),
    this.uncertain = const Value.absent(),
    required DateTime foundAt,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       speciesId = Value(speciesId),
       foundAt = Value(foundAt);
  static Insertable<FindEntry> custom({
    Expression<String>? id,
    Expression<String>? speciesId,
    Expression<String>? spotId,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<int>? quantity,
    Expression<bool>? uncertain,
    Expression<DateTime>? foundAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (speciesId != null) 'species_id': speciesId,
      if (spotId != null) 'spot_id': spotId,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (quantity != null) 'quantity': quantity,
      if (uncertain != null) 'uncertain': uncertain,
      if (foundAt != null) 'found_at': foundAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FindsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? speciesId,
    Value<String?>? spotId,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<int?>? quantity,
    Value<bool>? uncertain,
    Value<DateTime>? foundAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return FindsTableCompanion(
      id: id ?? this.id,
      speciesId: speciesId ?? this.speciesId,
      spotId: spotId ?? this.spotId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      quantity: quantity ?? this.quantity,
      uncertain: uncertain ?? this.uncertain,
      foundAt: foundAt ?? this.foundAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (speciesId.present) {
      map['species_id'] = Variable<String>(speciesId.value);
    }
    if (spotId.present) {
      map['spot_id'] = Variable<String>(spotId.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (uncertain.present) {
      map['uncertain'] = Variable<bool>(uncertain.value);
    }
    if (foundAt.present) {
      map['found_at'] = Variable<DateTime>(foundAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FindsTableCompanion(')
          ..write('id: $id, ')
          ..write('speciesId: $speciesId, ')
          ..write('spotId: $spotId, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('quantity: $quantity, ')
          ..write('uncertain: $uncertain, ')
          ..write('foundAt: $foundAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FindPhotosTableTable extends FindPhotosTable
    with TableInfo<$FindPhotosTableTable, FindPhotoEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FindPhotosTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _findIdMeta = const VerificationMeta('findId');
  @override
  late final GeneratedColumn<String> findId = GeneratedColumn<String>(
    'find_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES finds_table (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    findId,
    fileName,
    latitude,
    longitude,
    takenAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'find_photos_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<FindPhotoEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('find_id')) {
      context.handle(
        _findIdMeta,
        findId.isAcceptableOrUnknown(data['find_id']!, _findIdMeta),
      );
    } else if (isInserting) {
      context.missing(_findIdMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FindPhotoEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FindPhotoEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      findId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}find_id'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FindPhotosTableTable createAlias(String alias) {
    return $FindPhotosTableTable(attachedDatabase, alias);
  }
}

class FindPhotoEntry extends DataClass implements Insertable<FindPhotoEntry> {
  final String id;
  final String findId;
  final String fileName;
  final double? latitude;
  final double? longitude;
  final DateTime? takenAt;
  final DateTime createdAt;
  const FindPhotoEntry({
    required this.id,
    required this.findId,
    required this.fileName,
    this.latitude,
    this.longitude,
    this.takenAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['find_id'] = Variable<String>(findId);
    map['file_name'] = Variable<String>(fileName);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || takenAt != null) {
      map['taken_at'] = Variable<DateTime>(takenAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FindPhotosTableCompanion toCompanion(bool nullToAbsent) {
    return FindPhotosTableCompanion(
      id: Value(id),
      findId: Value(findId),
      fileName: Value(fileName),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      takenAt: takenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(takenAt),
      createdAt: Value(createdAt),
    );
  }

  factory FindPhotoEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FindPhotoEntry(
      id: serializer.fromJson<String>(json['id']),
      findId: serializer.fromJson<String>(json['findId']),
      fileName: serializer.fromJson<String>(json['fileName']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      takenAt: serializer.fromJson<DateTime?>(json['takenAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'findId': serializer.toJson<String>(findId),
      'fileName': serializer.toJson<String>(fileName),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'takenAt': serializer.toJson<DateTime?>(takenAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FindPhotoEntry copyWith({
    String? id,
    String? findId,
    String? fileName,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<DateTime?> takenAt = const Value.absent(),
    DateTime? createdAt,
  }) => FindPhotoEntry(
    id: id ?? this.id,
    findId: findId ?? this.findId,
    fileName: fileName ?? this.fileName,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    takenAt: takenAt.present ? takenAt.value : this.takenAt,
    createdAt: createdAt ?? this.createdAt,
  );
  FindPhotoEntry copyWithCompanion(FindPhotosTableCompanion data) {
    return FindPhotoEntry(
      id: data.id.present ? data.id.value : this.id,
      findId: data.findId.present ? data.findId.value : this.findId,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FindPhotoEntry(')
          ..write('id: $id, ')
          ..write('findId: $findId, ')
          ..write('fileName: $fileName, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('takenAt: $takenAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    findId,
    fileName,
    latitude,
    longitude,
    takenAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FindPhotoEntry &&
          other.id == this.id &&
          other.findId == this.findId &&
          other.fileName == this.fileName &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.takenAt == this.takenAt &&
          other.createdAt == this.createdAt);
}

class FindPhotosTableCompanion extends UpdateCompanion<FindPhotoEntry> {
  final Value<String> id;
  final Value<String> findId;
  final Value<String> fileName;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<DateTime?> takenAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const FindPhotosTableCompanion({
    this.id = const Value.absent(),
    this.findId = const Value.absent(),
    this.fileName = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FindPhotosTableCompanion.insert({
    required String id,
    required String findId,
    required String fileName,
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       findId = Value(findId),
       fileName = Value(fileName);
  static Insertable<FindPhotoEntry> custom({
    Expression<String>? id,
    Expression<String>? findId,
    Expression<String>? fileName,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<DateTime>? takenAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (findId != null) 'find_id': findId,
      if (fileName != null) 'file_name': fileName,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (takenAt != null) 'taken_at': takenAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FindPhotosTableCompanion copyWith({
    Value<String>? id,
    Value<String>? findId,
    Value<String>? fileName,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<DateTime?>? takenAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return FindPhotosTableCompanion(
      id: id ?? this.id,
      findId: findId ?? this.findId,
      fileName: fileName ?? this.fileName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      takenAt: takenAt ?? this.takenAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (findId.present) {
      map['find_id'] = Variable<String>(findId.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FindPhotosTableCompanion(')
          ..write('id: $id, ')
          ..write('findId: $findId, ')
          ..write('fileName: $fileName, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('takenAt: $takenAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogFavoritesTableTable extends CatalogFavoritesTable
    with TableInfo<$CatalogFavoritesTableTable, CatalogFavoriteEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogFavoritesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _speciesIdMeta = const VerificationMeta(
    'speciesId',
  );
  @override
  late final GeneratedColumn<String> speciesId = GeneratedColumn<String>(
    'species_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [speciesId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_favorites_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogFavoriteEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('species_id')) {
      context.handle(
        _speciesIdMeta,
        speciesId.isAcceptableOrUnknown(data['species_id']!, _speciesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {speciesId};
  @override
  CatalogFavoriteEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogFavoriteEntry(
      speciesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_id'],
      )!,
    );
  }

  @override
  $CatalogFavoritesTableTable createAlias(String alias) {
    return $CatalogFavoritesTableTable(attachedDatabase, alias);
  }
}

class CatalogFavoriteEntry extends DataClass
    implements Insertable<CatalogFavoriteEntry> {
  final String speciesId;
  const CatalogFavoriteEntry({required this.speciesId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['species_id'] = Variable<String>(speciesId);
    return map;
  }

  CatalogFavoritesTableCompanion toCompanion(bool nullToAbsent) {
    return CatalogFavoritesTableCompanion(speciesId: Value(speciesId));
  }

  factory CatalogFavoriteEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogFavoriteEntry(
      speciesId: serializer.fromJson<String>(json['speciesId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'speciesId': serializer.toJson<String>(speciesId)};
  }

  CatalogFavoriteEntry copyWith({String? speciesId}) =>
      CatalogFavoriteEntry(speciesId: speciesId ?? this.speciesId);
  CatalogFavoriteEntry copyWithCompanion(CatalogFavoritesTableCompanion data) {
    return CatalogFavoriteEntry(
      speciesId: data.speciesId.present ? data.speciesId.value : this.speciesId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogFavoriteEntry(')
          ..write('speciesId: $speciesId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => speciesId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogFavoriteEntry && other.speciesId == this.speciesId);
}

class CatalogFavoritesTableCompanion
    extends UpdateCompanion<CatalogFavoriteEntry> {
  final Value<String> speciesId;
  final Value<int> rowid;
  const CatalogFavoritesTableCompanion({
    this.speciesId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogFavoritesTableCompanion.insert({
    required String speciesId,
    this.rowid = const Value.absent(),
  }) : speciesId = Value(speciesId);
  static Insertable<CatalogFavoriteEntry> custom({
    Expression<String>? speciesId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (speciesId != null) 'species_id': speciesId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogFavoritesTableCompanion copyWith({
    Value<String>? speciesId,
    Value<int>? rowid,
  }) {
    return CatalogFavoritesTableCompanion(
      speciesId: speciesId ?? this.speciesId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (speciesId.present) {
      map['species_id'] = Variable<String>(speciesId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogFavoritesTableCompanion(')
          ..write('speciesId: $speciesId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SpeciesTableTable speciesTable = $SpeciesTableTable(this);
  late final $SpotsTableTable spotsTable = $SpotsTableTable(this);
  late final $SpotPartsTableTable spotPartsTable = $SpotPartsTableTable(this);
  late final $SpotPartVerticesTableTable spotPartVerticesTable =
      $SpotPartVerticesTableTable(this);
  late final $FindsTableTable findsTable = $FindsTableTable(this);
  late final $FindPhotosTableTable findPhotosTable = $FindPhotosTableTable(
    this,
  );
  late final $CatalogFavoritesTableTable catalogFavoritesTable =
      $CatalogFavoritesTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    speciesTable,
    spotsTable,
    spotPartsTable,
    spotPartVerticesTable,
    findsTable,
    findPhotosTable,
    catalogFavoritesTable,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'spots_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('spot_parts_table', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'spot_parts_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('spot_part_vertices_table', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'finds_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('find_photos_table', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SpeciesTableTableCreateCompanionBuilder =
    SpeciesTableCompanion Function({
      required String id,
      required String name,
      required String nameKey,
      Value<int> rowid,
    });
typedef $$SpeciesTableTableUpdateCompanionBuilder =
    SpeciesTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> nameKey,
      Value<int> rowid,
    });

final class $$SpeciesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SpeciesTableTable, SpeciesEntry> {
  $$SpeciesTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SpotsTableTable, List<SpotEntry>>
  _spotsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.spotsTable,
    aliasName: 'species_table__id__spots_table__species_id',
  );

  $$SpotsTableTableProcessedTableManager get spotsTableRefs {
    final manager = $$SpotsTableTableTableManager(
      $_db,
      $_db.spotsTable,
    ).filter((f) => f.speciesId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_spotsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FindsTableTable, List<FindEntry>>
  _findsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.findsTable,
    aliasName: 'species_table__id__finds_table__species_id',
  );

  $$FindsTableTableProcessedTableManager get findsTableRefs {
    final manager = $$FindsTableTableTableManager(
      $_db,
      $_db.findsTable,
    ).filter((f) => f.speciesId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_findsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpeciesTableTableFilterComposer
    extends Composer<_$AppDatabase, $SpeciesTableTable> {
  $$SpeciesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> spotsTableRefs(
    Expression<bool> Function($$SpotsTableTableFilterComposer f) f,
  ) {
    final $$SpotsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.spotsTable,
      getReferencedColumn: (t) => t.speciesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotsTableTableFilterComposer(
            $db: $db,
            $table: $db.spotsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> findsTableRefs(
    Expression<bool> Function($$FindsTableTableFilterComposer f) f,
  ) {
    final $$FindsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.findsTable,
      getReferencedColumn: (t) => t.speciesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindsTableTableFilterComposer(
            $db: $db,
            $table: $db.findsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpeciesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SpeciesTableTable> {
  $$SpeciesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpeciesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpeciesTableTable> {
  $$SpeciesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameKey =>
      $composableBuilder(column: $table.nameKey, builder: (column) => column);

  Expression<T> spotsTableRefs<T extends Object>(
    Expression<T> Function($$SpotsTableTableAnnotationComposer a) f,
  ) {
    final $$SpotsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.spotsTable,
      getReferencedColumn: (t) => t.speciesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.spotsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> findsTableRefs<T extends Object>(
    Expression<T> Function($$FindsTableTableAnnotationComposer a) f,
  ) {
    final $$FindsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.findsTable,
      getReferencedColumn: (t) => t.speciesId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.findsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpeciesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpeciesTableTable,
          SpeciesEntry,
          $$SpeciesTableTableFilterComposer,
          $$SpeciesTableTableOrderingComposer,
          $$SpeciesTableTableAnnotationComposer,
          $$SpeciesTableTableCreateCompanionBuilder,
          $$SpeciesTableTableUpdateCompanionBuilder,
          (SpeciesEntry, $$SpeciesTableTableReferences),
          SpeciesEntry,
          PrefetchHooks Function({bool spotsTableRefs, bool findsTableRefs})
        > {
  $$SpeciesTableTableTableManager(_$AppDatabase db, $SpeciesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpeciesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpeciesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpeciesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> nameKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpeciesTableCompanion(
                id: id,
                name: name,
                nameKey: nameKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String nameKey,
                Value<int> rowid = const Value.absent(),
              }) => SpeciesTableCompanion.insert(
                id: id,
                name: name,
                nameKey: nameKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpeciesTableTable, SpeciesEntry>(table),
                  $$SpeciesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({spotsTableRefs = false, findsTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (spotsTableRefs) db.spotsTable,
                    if (findsTableRefs) db.findsTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (spotsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SpeciesEntry,
                          $SpeciesTableTable,
                          SpotEntry,
                          $SpotsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpeciesTableTableReferences
                              ._spotsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpeciesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).spotsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'species_id',
                          typedResults: items,
                        ),
                      if (findsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SpeciesEntry,
                          $SpeciesTableTable,
                          FindEntry,
                          $FindsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpeciesTableTableReferences
                              ._findsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpeciesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).findsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'species_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SpeciesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpeciesTableTable,
      SpeciesEntry,
      $$SpeciesTableTableFilterComposer,
      $$SpeciesTableTableOrderingComposer,
      $$SpeciesTableTableAnnotationComposer,
      $$SpeciesTableTableCreateCompanionBuilder,
      $$SpeciesTableTableUpdateCompanionBuilder,
      (SpeciesEntry, $$SpeciesTableTableReferences),
      SpeciesEntry,
      PrefetchHooks Function({bool spotsTableRefs, bool findsTableRefs})
    >;
typedef $$SpotsTableTableCreateCompanionBuilder = SpotsTableCompanion Function({
  required String id,
  Value<String?> speciesId,
  Value<String?> name,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$SpotsTableTableUpdateCompanionBuilder = SpotsTableCompanion Function({
  Value<String> id,
  Value<String?> speciesId,
  Value<String?> name,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$SpotsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SpotsTableTable, SpotEntry> {
  $$SpotsTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SpeciesTableTable _speciesIdTable(_$AppDatabase db) =>
      db.speciesTable.createAlias('spots_table__species_id__species_table__id');

  $$SpeciesTableTableProcessedTableManager? get speciesId {
    final $_column = $_itemColumn<String>('species_id');
    if ($_column == null) return null;
    final manager = $$SpeciesTableTableTableManager(
      $_db,
      $_db.speciesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_speciesIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SpotPartsTableTable, List<SpotPartEntry>>
  _spotPartsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.spotPartsTable,
    aliasName: 'spots_table__id__spot_parts_table__spot_id',
  );

  $$SpotPartsTableTableProcessedTableManager get spotPartsTableRefs {
    final manager = $$SpotPartsTableTableTableManager(
      $_db,
      $_db.spotPartsTable,
    ).filter((f) => f.spotId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_spotPartsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpotsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SpotsTableTable> {
  $$SpotsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SpeciesTableTableFilterComposer get speciesId {
    final $$SpeciesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableFilterComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> spotPartsTableRefs(
    Expression<bool> Function($$SpotPartsTableTableFilterComposer f) f,
  ) {
    final $$SpotPartsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.spotPartsTable,
      getReferencedColumn: (t) => t.spotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotPartsTableTableFilterComposer(
            $db: $db,
            $table: $db.spotPartsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpotsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SpotsTableTable> {
  $$SpotsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpeciesTableTableOrderingComposer get speciesId {
    final $$SpeciesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableOrderingComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpotsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpotsTableTable> {
  $$SpotsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SpeciesTableTableAnnotationComposer get speciesId {
    final $$SpeciesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> spotPartsTableRefs<T extends Object>(
    Expression<T> Function($$SpotPartsTableTableAnnotationComposer a) f,
  ) {
    final $$SpotPartsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.spotPartsTable,
      getReferencedColumn: (t) => t.spotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotPartsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.spotPartsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpotsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpotsTableTable,
          SpotEntry,
          $$SpotsTableTableFilterComposer,
          $$SpotsTableTableOrderingComposer,
          $$SpotsTableTableAnnotationComposer,
          $$SpotsTableTableCreateCompanionBuilder,
          $$SpotsTableTableUpdateCompanionBuilder,
          (SpotEntry, $$SpotsTableTableReferences),
          SpotEntry,
          PrefetchHooks Function({bool speciesId, bool spotPartsTableRefs})
        > {
  $$SpotsTableTableTableManager(_$AppDatabase db, $SpotsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpotsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpotsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpotsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> speciesId = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpotsTableCompanion(
                id: id,
                speciesId: speciesId,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> speciesId = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpotsTableCompanion.insert(
                id: id,
                speciesId: speciesId,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpotsTableTable, SpotEntry>(table),
                  $$SpotsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({speciesId = false, spotPartsTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (spotPartsTableRefs) db.spotPartsTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (speciesId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.speciesId,
                            referencedTable: $$SpotsTableTableReferences
                                ._speciesIdTable(db),
                            referencedColumn: $$SpotsTableTableReferences
                                ._speciesIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (spotPartsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SpotEntry,
                          $SpotsTableTable,
                          SpotPartEntry,
                          $SpotPartsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpotsTableTableReferences
                              ._spotPartsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpotsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).spotPartsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'spot_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SpotsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpotsTableTable,
      SpotEntry,
      $$SpotsTableTableFilterComposer,
      $$SpotsTableTableOrderingComposer,
      $$SpotsTableTableAnnotationComposer,
      $$SpotsTableTableCreateCompanionBuilder,
      $$SpotsTableTableUpdateCompanionBuilder,
      (SpotEntry, $$SpotsTableTableReferences),
      SpotEntry,
      PrefetchHooks Function({bool speciesId, bool spotPartsTableRefs})
    >;
typedef $$SpotPartsTableTableCreateCompanionBuilder =
    SpotPartsTableCompanion Function({
      required String id,
      required String spotId,
      required String kind,
      Value<double?> centerLatitude,
      Value<double?> centerLongitude,
      Value<double?> radiusMeters,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$SpotPartsTableTableUpdateCompanionBuilder =
    SpotPartsTableCompanion Function({
      Value<String> id,
      Value<String> spotId,
      Value<String> kind,
      Value<double?> centerLatitude,
      Value<double?> centerLongitude,
      Value<double?> radiusMeters,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$SpotPartsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SpotPartsTableTable, SpotPartEntry> {
  $$SpotPartsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SpotsTableTable _spotIdTable(_$AppDatabase db) =>
      db.spotsTable.createAlias('spot_parts_table__spot_id__spots_table__id');

  $$SpotsTableTableProcessedTableManager get spotId {
    final $_column = $_itemColumn<String>('spot_id')!;

    final manager = $$SpotsTableTableTableManager(
      $_db,
      $_db.spotsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_spotIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $SpotPartVerticesTableTable,
    List<SpotPartVertexEntry>
  >
  _spotPartVerticesTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.spotPartVerticesTable,
        aliasName: 'spot_parts_table__id__spot_part_vertices_table__part_id',
      );

  $$SpotPartVerticesTableTableProcessedTableManager
  get spotPartVerticesTableRefs {
    final manager = $$SpotPartVerticesTableTableTableManager(
      $_db,
      $_db.spotPartVerticesTable,
    ).filter((f) => f.partId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _spotPartVerticesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpotPartsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SpotPartsTableTable> {
  $$SpotPartsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerLatitude => $composableBuilder(
    column: $table.centerLatitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerLongitude => $composableBuilder(
    column: $table.centerLongitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SpotsTableTableFilterComposer get spotId {
    final $$SpotsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spotId,
      referencedTable: $db.spotsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotsTableTableFilterComposer(
            $db: $db,
            $table: $db.spotsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> spotPartVerticesTableRefs(
    Expression<bool> Function($$SpotPartVerticesTableTableFilterComposer f) f,
  ) {
    final $$SpotPartVerticesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.spotPartVerticesTable,
          getReferencedColumn: (t) => t.partId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SpotPartVerticesTableTableFilterComposer(
                $db: $db,
                $table: $db.spotPartVerticesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SpotPartsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SpotPartsTableTable> {
  $$SpotPartsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerLatitude => $composableBuilder(
    column: $table.centerLatitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerLongitude => $composableBuilder(
    column: $table.centerLongitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpotsTableTableOrderingComposer get spotId {
    final $$SpotsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spotId,
      referencedTable: $db.spotsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotsTableTableOrderingComposer(
            $db: $db,
            $table: $db.spotsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpotPartsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpotPartsTableTable> {
  $$SpotPartsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get centerLatitude => $composableBuilder(
    column: $table.centerLatitude,
    builder: (column) => column,
  );

  GeneratedColumn<double> get centerLongitude => $composableBuilder(
    column: $table.centerLongitude,
    builder: (column) => column,
  );

  GeneratedColumn<double> get radiusMeters => $composableBuilder(
    column: $table.radiusMeters,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SpotsTableTableAnnotationComposer get spotId {
    final $$SpotsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spotId,
      referencedTable: $db.spotsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.spotsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> spotPartVerticesTableRefs<T extends Object>(
    Expression<T> Function($$SpotPartVerticesTableTableAnnotationComposer a) f,
  ) {
    final $$SpotPartVerticesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.spotPartVerticesTable,
          getReferencedColumn: (t) => t.partId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SpotPartVerticesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.spotPartVerticesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SpotPartsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpotPartsTableTable,
          SpotPartEntry,
          $$SpotPartsTableTableFilterComposer,
          $$SpotPartsTableTableOrderingComposer,
          $$SpotPartsTableTableAnnotationComposer,
          $$SpotPartsTableTableCreateCompanionBuilder,
          $$SpotPartsTableTableUpdateCompanionBuilder,
          (SpotPartEntry, $$SpotPartsTableTableReferences),
          SpotPartEntry,
          PrefetchHooks Function({bool spotId, bool spotPartVerticesTableRefs})
        > {
  $$SpotPartsTableTableTableManager(
    _$AppDatabase db,
    $SpotPartsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpotPartsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpotPartsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpotPartsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> spotId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<double?> centerLatitude = const Value.absent(),
                Value<double?> centerLongitude = const Value.absent(),
                Value<double?> radiusMeters = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpotPartsTableCompanion(
                id: id,
                spotId: spotId,
                kind: kind,
                centerLatitude: centerLatitude,
                centerLongitude: centerLongitude,
                radiusMeters: radiusMeters,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String spotId,
                required String kind,
                Value<double?> centerLatitude = const Value.absent(),
                Value<double?> centerLongitude = const Value.absent(),
                Value<double?> radiusMeters = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpotPartsTableCompanion.insert(
                id: id,
                spotId: spotId,
                kind: kind,
                centerLatitude: centerLatitude,
                centerLongitude: centerLongitude,
                radiusMeters: radiusMeters,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpotPartsTableTable, SpotPartEntry>(table),
                  $$SpotPartsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({spotId = false, spotPartVerticesTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (spotPartVerticesTableRefs) db.spotPartVerticesTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (spotId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.spotId,
                            referencedTable: $$SpotPartsTableTableReferences
                                ._spotIdTable(db),
                            referencedColumn: $$SpotPartsTableTableReferences
                                ._spotIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (spotPartVerticesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SpotPartEntry,
                          $SpotPartsTableTable,
                          SpotPartVertexEntry,
                          $SpotPartVerticesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpotPartsTableTableReferences
                              ._spotPartVerticesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpotPartsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).spotPartVerticesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'part_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SpotPartsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpotPartsTableTable,
      SpotPartEntry,
      $$SpotPartsTableTableFilterComposer,
      $$SpotPartsTableTableOrderingComposer,
      $$SpotPartsTableTableAnnotationComposer,
      $$SpotPartsTableTableCreateCompanionBuilder,
      $$SpotPartsTableTableUpdateCompanionBuilder,
      (SpotPartEntry, $$SpotPartsTableTableReferences),
      SpotPartEntry,
      PrefetchHooks Function({bool spotId, bool spotPartVerticesTableRefs})
    >;
typedef $$SpotPartVerticesTableTableCreateCompanionBuilder =
    SpotPartVerticesTableCompanion Function({
      required String id,
      required String partId,
      required int position,
      required double latitude,
      required double longitude,
      Value<int> rowid,
    });
typedef $$SpotPartVerticesTableTableUpdateCompanionBuilder =
    SpotPartVerticesTableCompanion Function({
      Value<String> id,
      Value<String> partId,
      Value<int> position,
      Value<double> latitude,
      Value<double> longitude,
      Value<int> rowid,
    });

final class $$SpotPartVerticesTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SpotPartVerticesTableTable,
          SpotPartVertexEntry
        > {
  $$SpotPartVerticesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SpotPartsTableTable _partIdTable(_$AppDatabase db) => db
      .spotPartsTable
      .createAlias('spot_part_vertices_table__part_id__spot_parts_table__id');

  $$SpotPartsTableTableProcessedTableManager get partId {
    final $_column = $_itemColumn<String>('part_id')!;

    final manager = $$SpotPartsTableTableTableManager(
      $_db,
      $_db.spotPartsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_partIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SpotPartVerticesTableTableFilterComposer
    extends Composer<_$AppDatabase, $SpotPartVerticesTableTable> {
  $$SpotPartVerticesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  $$SpotPartsTableTableFilterComposer get partId {
    final $$SpotPartsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.spotPartsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotPartsTableTableFilterComposer(
            $db: $db,
            $table: $db.spotPartsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpotPartVerticesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SpotPartVerticesTableTable> {
  $$SpotPartVerticesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpotPartsTableTableOrderingComposer get partId {
    final $$SpotPartsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.spotPartsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotPartsTableTableOrderingComposer(
            $db: $db,
            $table: $db.spotPartsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpotPartVerticesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpotPartVerticesTableTable> {
  $$SpotPartVerticesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  $$SpotPartsTableTableAnnotationComposer get partId {
    final $$SpotPartsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.partId,
      referencedTable: $db.spotPartsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpotPartsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.spotPartsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpotPartVerticesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpotPartVerticesTableTable,
          SpotPartVertexEntry,
          $$SpotPartVerticesTableTableFilterComposer,
          $$SpotPartVerticesTableTableOrderingComposer,
          $$SpotPartVerticesTableTableAnnotationComposer,
          $$SpotPartVerticesTableTableCreateCompanionBuilder,
          $$SpotPartVerticesTableTableUpdateCompanionBuilder,
          (SpotPartVertexEntry, $$SpotPartVerticesTableTableReferences),
          SpotPartVertexEntry,
          PrefetchHooks Function({bool partId})
        > {
  $$SpotPartVerticesTableTableTableManager(
    _$AppDatabase db,
    $SpotPartVerticesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpotPartVerticesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$SpotPartVerticesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SpotPartVerticesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> partId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpotPartVerticesTableCompanion(
                id: id,
                partId: partId,
                position: position,
                latitude: latitude,
                longitude: longitude,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String partId,
                required int position,
                required double latitude,
                required double longitude,
                Value<int> rowid = const Value.absent(),
              }) => SpotPartVerticesTableCompanion.insert(
                id: id,
                partId: partId,
                position: position,
                latitude: latitude,
                longitude: longitude,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpotPartVerticesTableTable, SpotPartVertexEntry>(
                    table,
                  ),
                  $$SpotPartVerticesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({partId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (partId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.partId,
                        referencedTable: $$SpotPartVerticesTableTableReferences
                            ._partIdTable(db),
                        referencedColumn: $$SpotPartVerticesTableTableReferences
                            ._partIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SpotPartVerticesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpotPartVerticesTableTable,
      SpotPartVertexEntry,
      $$SpotPartVerticesTableTableFilterComposer,
      $$SpotPartVerticesTableTableOrderingComposer,
      $$SpotPartVerticesTableTableAnnotationComposer,
      $$SpotPartVerticesTableTableCreateCompanionBuilder,
      $$SpotPartVerticesTableTableUpdateCompanionBuilder,
      (SpotPartVertexEntry, $$SpotPartVerticesTableTableReferences),
      SpotPartVertexEntry,
      PrefetchHooks Function({bool partId})
    >;
typedef $$FindsTableTableCreateCompanionBuilder = FindsTableCompanion Function({
  required String id,
  required String speciesId,
  Value<String?> spotId,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<int?> quantity,
  Value<bool> uncertain,
  required DateTime foundAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$FindsTableTableUpdateCompanionBuilder = FindsTableCompanion Function({
  Value<String> id,
  Value<String> speciesId,
  Value<String?> spotId,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<int?> quantity,
  Value<bool> uncertain,
  Value<DateTime> foundAt,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$FindsTableTableReferences
    extends BaseReferences<_$AppDatabase, $FindsTableTable, FindEntry> {
  $$FindsTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SpeciesTableTable _speciesIdTable(_$AppDatabase db) =>
      db.speciesTable.createAlias('finds_table__species_id__species_table__id');

  $$SpeciesTableTableProcessedTableManager get speciesId {
    final $_column = $_itemColumn<String>('species_id')!;

    final manager = $$SpeciesTableTableTableManager(
      $_db,
      $_db.speciesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_speciesIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$FindPhotosTableTable, List<FindPhotoEntry>>
  _findPhotosTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.findPhotosTable,
    aliasName: 'finds_table__id__find_photos_table__find_id',
  );

  $$FindPhotosTableTableProcessedTableManager get findPhotosTableRefs {
    final manager = $$FindPhotosTableTableTableManager(
      $_db,
      $_db.findPhotosTable,
    ).filter((f) => f.findId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _findPhotosTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FindsTableTableFilterComposer
    extends Composer<_$AppDatabase, $FindsTableTable> {
  $$FindsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spotId => $composableBuilder(
    column: $table.spotId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get foundAt => $composableBuilder(
    column: $table.foundAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SpeciesTableTableFilterComposer get speciesId {
    final $$SpeciesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableFilterComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> findPhotosTableRefs(
    Expression<bool> Function($$FindPhotosTableTableFilterComposer f) f,
  ) {
    final $$FindPhotosTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.findPhotosTable,
      getReferencedColumn: (t) => t.findId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindPhotosTableTableFilterComposer(
            $db: $db,
            $table: $db.findPhotosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FindsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FindsTableTable> {
  $$FindsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spotId => $composableBuilder(
    column: $table.spotId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get foundAt => $composableBuilder(
    column: $table.foundAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpeciesTableTableOrderingComposer get speciesId {
    final $$SpeciesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableOrderingComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FindsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FindsTableTable> {
  $$FindsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get spotId =>
      $composableBuilder(column: $table.spotId, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<bool> get uncertain =>
      $composableBuilder(column: $table.uncertain, builder: (column) => column);

  GeneratedColumn<DateTime> get foundAt =>
      $composableBuilder(column: $table.foundAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SpeciesTableTableAnnotationComposer get speciesId {
    final $$SpeciesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speciesId,
      referencedTable: $db.speciesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeciesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.speciesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> findPhotosTableRefs<T extends Object>(
    Expression<T> Function($$FindPhotosTableTableAnnotationComposer a) f,
  ) {
    final $$FindPhotosTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.findPhotosTable,
      getReferencedColumn: (t) => t.findId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindPhotosTableTableAnnotationComposer(
            $db: $db,
            $table: $db.findPhotosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FindsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FindsTableTable,
          FindEntry,
          $$FindsTableTableFilterComposer,
          $$FindsTableTableOrderingComposer,
          $$FindsTableTableAnnotationComposer,
          $$FindsTableTableCreateCompanionBuilder,
          $$FindsTableTableUpdateCompanionBuilder,
          (FindEntry, $$FindsTableTableReferences),
          FindEntry,
          PrefetchHooks Function({bool speciesId, bool findPhotosTableRefs})
        > {
  $$FindsTableTableTableManager(_$AppDatabase db, $FindsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FindsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FindsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FindsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> speciesId = const Value.absent(),
                Value<String?> spotId = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int?> quantity = const Value.absent(),
                Value<bool> uncertain = const Value.absent(),
                Value<DateTime> foundAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FindsTableCompanion(
                id: id,
                speciesId: speciesId,
                spotId: spotId,
                latitude: latitude,
                longitude: longitude,
                quantity: quantity,
                uncertain: uncertain,
                foundAt: foundAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String speciesId,
                Value<String?> spotId = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int?> quantity = const Value.absent(),
                Value<bool> uncertain = const Value.absent(),
                required DateTime foundAt,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FindsTableCompanion.insert(
                id: id,
                speciesId: speciesId,
                spotId: spotId,
                latitude: latitude,
                longitude: longitude,
                quantity: quantity,
                uncertain: uncertain,
                foundAt: foundAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FindsTableTable, FindEntry>(table),
                  $$FindsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({speciesId = false, findPhotosTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (findPhotosTableRefs) db.findPhotosTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (speciesId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.speciesId,
                            referencedTable: $$FindsTableTableReferences
                                ._speciesIdTable(db),
                            referencedColumn: $$FindsTableTableReferences
                                ._speciesIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (findPhotosTableRefs)
                        await $_getPrefetchedDataByColumns<
                          FindEntry,
                          $FindsTableTable,
                          FindPhotoEntry,
                          $FindPhotosTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$FindsTableTableReferences
                              ._findPhotosTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FindsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).findPhotosTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'find_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FindsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FindsTableTable,
      FindEntry,
      $$FindsTableTableFilterComposer,
      $$FindsTableTableOrderingComposer,
      $$FindsTableTableAnnotationComposer,
      $$FindsTableTableCreateCompanionBuilder,
      $$FindsTableTableUpdateCompanionBuilder,
      (FindEntry, $$FindsTableTableReferences),
      FindEntry,
      PrefetchHooks Function({bool speciesId, bool findPhotosTableRefs})
    >;
typedef $$FindPhotosTableTableCreateCompanionBuilder =
    FindPhotosTableCompanion Function({
      required String id,
      required String findId,
      required String fileName,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<DateTime?> takenAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$FindPhotosTableTableUpdateCompanionBuilder =
    FindPhotosTableCompanion Function({
      Value<String> id,
      Value<String> findId,
      Value<String> fileName,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<DateTime?> takenAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$FindPhotosTableTableReferences
    extends
        BaseReferences<_$AppDatabase, $FindPhotosTableTable, FindPhotoEntry> {
  $$FindPhotosTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FindsTableTable _findIdTable(_$AppDatabase db) =>
      db.findsTable.createAlias('find_photos_table__find_id__finds_table__id');

  $$FindsTableTableProcessedTableManager get findId {
    final $_column = $_itemColumn<String>('find_id')!;

    final manager = $$FindsTableTableTableManager(
      $_db,
      $_db.findsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_findIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FindPhotosTableTableFilterComposer
    extends Composer<_$AppDatabase, $FindPhotosTableTable> {
  $$FindPhotosTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FindsTableTableFilterComposer get findId {
    final $$FindsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.findId,
      referencedTable: $db.findsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindsTableTableFilterComposer(
            $db: $db,
            $table: $db.findsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FindPhotosTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FindPhotosTableTable> {
  $$FindPhotosTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FindsTableTableOrderingComposer get findId {
    final $$FindsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.findId,
      referencedTable: $db.findsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindsTableTableOrderingComposer(
            $db: $db,
            $table: $db.findsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FindPhotosTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FindPhotosTableTable> {
  $$FindPhotosTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$FindsTableTableAnnotationComposer get findId {
    final $$FindsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.findId,
      referencedTable: $db.findsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FindsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.findsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FindPhotosTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FindPhotosTableTable,
          FindPhotoEntry,
          $$FindPhotosTableTableFilterComposer,
          $$FindPhotosTableTableOrderingComposer,
          $$FindPhotosTableTableAnnotationComposer,
          $$FindPhotosTableTableCreateCompanionBuilder,
          $$FindPhotosTableTableUpdateCompanionBuilder,
          (FindPhotoEntry, $$FindPhotosTableTableReferences),
          FindPhotoEntry,
          PrefetchHooks Function({bool findId})
        > {
  $$FindPhotosTableTableTableManager(
    _$AppDatabase db,
    $FindPhotosTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FindPhotosTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FindPhotosTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FindPhotosTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> findId = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<DateTime?> takenAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FindPhotosTableCompanion(
                id: id,
                findId: findId,
                fileName: fileName,
                latitude: latitude,
                longitude: longitude,
                takenAt: takenAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String findId,
                required String fileName,
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<DateTime?> takenAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FindPhotosTableCompanion.insert(
                id: id,
                findId: findId,
                fileName: fileName,
                latitude: latitude,
                longitude: longitude,
                takenAt: takenAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FindPhotosTableTable, FindPhotoEntry>(table),
                  $$FindPhotosTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({findId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (findId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.findId,
                        referencedTable: $$FindPhotosTableTableReferences
                            ._findIdTable(db),
                        referencedColumn: $$FindPhotosTableTableReferences
                            ._findIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FindPhotosTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FindPhotosTableTable,
      FindPhotoEntry,
      $$FindPhotosTableTableFilterComposer,
      $$FindPhotosTableTableOrderingComposer,
      $$FindPhotosTableTableAnnotationComposer,
      $$FindPhotosTableTableCreateCompanionBuilder,
      $$FindPhotosTableTableUpdateCompanionBuilder,
      (FindPhotoEntry, $$FindPhotosTableTableReferences),
      FindPhotoEntry,
      PrefetchHooks Function({bool findId})
    >;
typedef $$CatalogFavoritesTableTableCreateCompanionBuilder =
    CatalogFavoritesTableCompanion Function({
      required String speciesId,
      Value<int> rowid,
    });
typedef $$CatalogFavoritesTableTableUpdateCompanionBuilder =
    CatalogFavoritesTableCompanion Function({
      Value<String> speciesId,
      Value<int> rowid,
    });

class $$CatalogFavoritesTableTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogFavoritesTableTable> {
  $$CatalogFavoritesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get speciesId => $composableBuilder(
    column: $table.speciesId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CatalogFavoritesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogFavoritesTableTable> {
  $$CatalogFavoritesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get speciesId => $composableBuilder(
    column: $table.speciesId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CatalogFavoritesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogFavoritesTableTable> {
  $$CatalogFavoritesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get speciesId =>
      $composableBuilder(column: $table.speciesId, builder: (column) => column);
}

class $$CatalogFavoritesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogFavoritesTableTable,
          CatalogFavoriteEntry,
          $$CatalogFavoritesTableTableFilterComposer,
          $$CatalogFavoritesTableTableOrderingComposer,
          $$CatalogFavoritesTableTableAnnotationComposer,
          $$CatalogFavoritesTableTableCreateCompanionBuilder,
          $$CatalogFavoritesTableTableUpdateCompanionBuilder,
          (
            CatalogFavoriteEntry,
            BaseReferences<
              _$AppDatabase,
              $CatalogFavoritesTableTable,
              CatalogFavoriteEntry
            >,
          ),
          CatalogFavoriteEntry,
          PrefetchHooks Function()
        > {
  $$CatalogFavoritesTableTableTableManager(
    _$AppDatabase db,
    $CatalogFavoritesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogFavoritesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CatalogFavoritesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CatalogFavoritesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> speciesId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogFavoritesTableCompanion(
                speciesId: speciesId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String speciesId,
                Value<int> rowid = const Value.absent(),
              }) => CatalogFavoritesTableCompanion.insert(
                speciesId: speciesId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CatalogFavoritesTableTable,
                    CatalogFavoriteEntry
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CatalogFavoritesTableTable,
                    CatalogFavoriteEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CatalogFavoritesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogFavoritesTableTable,
      CatalogFavoriteEntry,
      $$CatalogFavoritesTableTableFilterComposer,
      $$CatalogFavoritesTableTableOrderingComposer,
      $$CatalogFavoritesTableTableAnnotationComposer,
      $$CatalogFavoritesTableTableCreateCompanionBuilder,
      $$CatalogFavoritesTableTableUpdateCompanionBuilder,
      (
        CatalogFavoriteEntry,
        BaseReferences<
          _$AppDatabase,
          $CatalogFavoritesTableTable,
          CatalogFavoriteEntry
        >,
      ),
      CatalogFavoriteEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SpeciesTableTableTableManager get speciesTable =>
      $$SpeciesTableTableTableManager(_db, _db.speciesTable);
  $$SpotsTableTableTableManager get spotsTable =>
      $$SpotsTableTableTableManager(_db, _db.spotsTable);
  $$SpotPartsTableTableTableManager get spotPartsTable =>
      $$SpotPartsTableTableTableManager(_db, _db.spotPartsTable);
  $$SpotPartVerticesTableTableTableManager get spotPartVerticesTable =>
      $$SpotPartVerticesTableTableTableManager(_db, _db.spotPartVerticesTable);
  $$FindsTableTableTableManager get findsTable =>
      $$FindsTableTableTableManager(_db, _db.findsTable);
  $$FindPhotosTableTableTableManager get findPhotosTable =>
      $$FindPhotosTableTableTableManager(_db, _db.findPhotosTable);
  $$CatalogFavoritesTableTableTableManager get catalogFavoritesTable =>
      $$CatalogFavoritesTableTableTableManager(_db, _db.catalogFavoritesTable);
}
