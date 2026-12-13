// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_db.dart';

// ignore_for_file: type=lint
class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankIdMeta = const VerificationMeta('bankId');
  @override
  late final GeneratedColumn<String> bankId = GeneratedColumn<String>(
    'bank_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _testIdMeta = const VerificationMeta('testId');
  @override
  late final GeneratedColumn<String> testId = GeneratedColumn<String>(
    'test_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _runningSinceMeta = const VerificationMeta(
    'runningSince',
  );
  @override
  late final GeneratedColumn<DateTime> runningSince = GeneratedColumn<DateTime>(
    'running_since',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _limitSecondsMeta = const VerificationMeta(
    'limitSeconds',
  );
  @override
  late final GeneratedColumn<int> limitSeconds = GeneratedColumn<int>(
    'limit_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passMarkPercentMeta = const VerificationMeta(
    'passMarkPercent',
  );
  @override
  late final GeneratedColumn<int> passMarkPercent = GeneratedColumn<int>(
    'pass_mark_percent',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta(
    'currentIndex',
  );
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scorePercentMeta = const VerificationMeta(
    'scorePercent',
  );
  @override
  late final GeneratedColumn<double> scorePercent = GeneratedColumn<double>(
    'score_percent',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _passedMeta = const VerificationMeta('passed');
  @override
  late final GeneratedColumn<bool> passed = GeneratedColumn<bool>(
    'passed',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("passed" IN (0, 1))',
    ),
  );
  static const VerificationMeta _endedEarlyMeta = const VerificationMeta(
    'endedEarly',
  );
  @override
  late final GeneratedColumn<bool> endedEarly = GeneratedColumn<bool>(
    'ended_early',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ended_early" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mode,
    bankId,
    testId,
    title,
    createdAt,
    elapsedMs,
    runningSince,
    limitSeconds,
    passMarkPercent,
    status,
    currentIndex,
    finishedAt,
    scorePercent,
    passed,
    endedEarly,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Session> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('bank_id')) {
      context.handle(
        _bankIdMeta,
        bankId.isAcceptableOrUnknown(data['bank_id']!, _bankIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bankIdMeta);
    }
    if (data.containsKey('test_id')) {
      context.handle(
        _testIdMeta,
        testId.isAcceptableOrUnknown(data['test_id']!, _testIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    }
    if (data.containsKey('running_since')) {
      context.handle(
        _runningSinceMeta,
        runningSince.isAcceptableOrUnknown(
          data['running_since']!,
          _runningSinceMeta,
        ),
      );
    }
    if (data.containsKey('limit_seconds')) {
      context.handle(
        _limitSecondsMeta,
        limitSeconds.isAcceptableOrUnknown(
          data['limit_seconds']!,
          _limitSecondsMeta,
        ),
      );
    }
    if (data.containsKey('pass_mark_percent')) {
      context.handle(
        _passMarkPercentMeta,
        passMarkPercent.isAcceptableOrUnknown(
          data['pass_mark_percent']!,
          _passMarkPercentMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(
          data['current_index']!,
          _currentIndexMeta,
        ),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('score_percent')) {
      context.handle(
        _scorePercentMeta,
        scorePercent.isAcceptableOrUnknown(
          data['score_percent']!,
          _scorePercentMeta,
        ),
      );
    }
    if (data.containsKey('passed')) {
      context.handle(
        _passedMeta,
        passed.isAcceptableOrUnknown(data['passed']!, _passedMeta),
      );
    }
    if (data.containsKey('ended_early')) {
      context.handle(
        _endedEarlyMeta,
        endedEarly.isAcceptableOrUnknown(data['ended_early']!, _endedEarlyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      bankId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_id'],
      )!,
      testId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}test_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
      runningSince: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}running_since'],
      ),
      limitSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_seconds'],
      ),
      passMarkPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pass_mark_percent'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      scorePercent: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}score_percent'],
      ),
      passed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}passed'],
      ),
      endedEarly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ended_early'],
      ),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  final String id;

  /// `practice` or `mock`.
  final String mode;
  final String bankId;
  final String? testId;
  final String title;
  final DateTime createdAt;

  /// Time used before the current run (see SessionClock).
  final int elapsedMs;

  /// When the current run started; null while paused or finished.
  final DateTime? runningSince;
  final int? limitSeconds;
  final int? passMarkPercent;

  /// `active`, `paused` or `finished`.
  final String status;
  final int currentIndex;
  final DateTime? finishedAt;
  final double? scorePercent;
  final bool? passed;

  /// True when the learner ended a practice session by starting another.
  /// Empty means no.
  final bool? endedEarly;
  const Session({
    required this.id,
    required this.mode,
    required this.bankId,
    this.testId,
    required this.title,
    required this.createdAt,
    required this.elapsedMs,
    this.runningSince,
    this.limitSeconds,
    this.passMarkPercent,
    required this.status,
    required this.currentIndex,
    this.finishedAt,
    this.scorePercent,
    this.passed,
    this.endedEarly,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['mode'] = Variable<String>(mode);
    map['bank_id'] = Variable<String>(bankId);
    if (!nullToAbsent || testId != null) {
      map['test_id'] = Variable<String>(testId);
    }
    map['title'] = Variable<String>(title);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['elapsed_ms'] = Variable<int>(elapsedMs);
    if (!nullToAbsent || runningSince != null) {
      map['running_since'] = Variable<DateTime>(runningSince);
    }
    if (!nullToAbsent || limitSeconds != null) {
      map['limit_seconds'] = Variable<int>(limitSeconds);
    }
    if (!nullToAbsent || passMarkPercent != null) {
      map['pass_mark_percent'] = Variable<int>(passMarkPercent);
    }
    map['status'] = Variable<String>(status);
    map['current_index'] = Variable<int>(currentIndex);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    if (!nullToAbsent || scorePercent != null) {
      map['score_percent'] = Variable<double>(scorePercent);
    }
    if (!nullToAbsent || passed != null) {
      map['passed'] = Variable<bool>(passed);
    }
    if (!nullToAbsent || endedEarly != null) {
      map['ended_early'] = Variable<bool>(endedEarly);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      mode: Value(mode),
      bankId: Value(bankId),
      testId: testId == null && nullToAbsent
          ? const Value.absent()
          : Value(testId),
      title: Value(title),
      createdAt: Value(createdAt),
      elapsedMs: Value(elapsedMs),
      runningSince: runningSince == null && nullToAbsent
          ? const Value.absent()
          : Value(runningSince),
      limitSeconds: limitSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(limitSeconds),
      passMarkPercent: passMarkPercent == null && nullToAbsent
          ? const Value.absent()
          : Value(passMarkPercent),
      status: Value(status),
      currentIndex: Value(currentIndex),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      scorePercent: scorePercent == null && nullToAbsent
          ? const Value.absent()
          : Value(scorePercent),
      passed: passed == null && nullToAbsent
          ? const Value.absent()
          : Value(passed),
      endedEarly: endedEarly == null && nullToAbsent
          ? const Value.absent()
          : Value(endedEarly),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<String>(json['id']),
      mode: serializer.fromJson<String>(json['mode']),
      bankId: serializer.fromJson<String>(json['bankId']),
      testId: serializer.fromJson<String?>(json['testId']),
      title: serializer.fromJson<String>(json['title']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      elapsedMs: serializer.fromJson<int>(json['elapsedMs']),
      runningSince: serializer.fromJson<DateTime?>(json['runningSince']),
      limitSeconds: serializer.fromJson<int?>(json['limitSeconds']),
      passMarkPercent: serializer.fromJson<int?>(json['passMarkPercent']),
      status: serializer.fromJson<String>(json['status']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      scorePercent: serializer.fromJson<double?>(json['scorePercent']),
      passed: serializer.fromJson<bool?>(json['passed']),
      endedEarly: serializer.fromJson<bool?>(json['endedEarly']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'mode': serializer.toJson<String>(mode),
      'bankId': serializer.toJson<String>(bankId),
      'testId': serializer.toJson<String?>(testId),
      'title': serializer.toJson<String>(title),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'elapsedMs': serializer.toJson<int>(elapsedMs),
      'runningSince': serializer.toJson<DateTime?>(runningSince),
      'limitSeconds': serializer.toJson<int?>(limitSeconds),
      'passMarkPercent': serializer.toJson<int?>(passMarkPercent),
      'status': serializer.toJson<String>(status),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'scorePercent': serializer.toJson<double?>(scorePercent),
      'passed': serializer.toJson<bool?>(passed),
      'endedEarly': serializer.toJson<bool?>(endedEarly),
    };
  }

  Session copyWith({
    String? id,
    String? mode,
    String? bankId,
    Value<String?> testId = const Value.absent(),
    String? title,
    DateTime? createdAt,
    int? elapsedMs,
    Value<DateTime?> runningSince = const Value.absent(),
    Value<int?> limitSeconds = const Value.absent(),
    Value<int?> passMarkPercent = const Value.absent(),
    String? status,
    int? currentIndex,
    Value<DateTime?> finishedAt = const Value.absent(),
    Value<double?> scorePercent = const Value.absent(),
    Value<bool?> passed = const Value.absent(),
    Value<bool?> endedEarly = const Value.absent(),
  }) => Session(
    id: id ?? this.id,
    mode: mode ?? this.mode,
    bankId: bankId ?? this.bankId,
    testId: testId.present ? testId.value : this.testId,
    title: title ?? this.title,
    createdAt: createdAt ?? this.createdAt,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    runningSince: runningSince.present ? runningSince.value : this.runningSince,
    limitSeconds: limitSeconds.present ? limitSeconds.value : this.limitSeconds,
    passMarkPercent: passMarkPercent.present
        ? passMarkPercent.value
        : this.passMarkPercent,
    status: status ?? this.status,
    currentIndex: currentIndex ?? this.currentIndex,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    scorePercent: scorePercent.present ? scorePercent.value : this.scorePercent,
    passed: passed.present ? passed.value : this.passed,
    endedEarly: endedEarly.present ? endedEarly.value : this.endedEarly,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      mode: data.mode.present ? data.mode.value : this.mode,
      bankId: data.bankId.present ? data.bankId.value : this.bankId,
      testId: data.testId.present ? data.testId.value : this.testId,
      title: data.title.present ? data.title.value : this.title,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      elapsedMs: data.elapsedMs.present ? data.elapsedMs.value : this.elapsedMs,
      runningSince: data.runningSince.present
          ? data.runningSince.value
          : this.runningSince,
      limitSeconds: data.limitSeconds.present
          ? data.limitSeconds.value
          : this.limitSeconds,
      passMarkPercent: data.passMarkPercent.present
          ? data.passMarkPercent.value
          : this.passMarkPercent,
      status: data.status.present ? data.status.value : this.status,
      currentIndex: data.currentIndex.present
          ? data.currentIndex.value
          : this.currentIndex,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      scorePercent: data.scorePercent.present
          ? data.scorePercent.value
          : this.scorePercent,
      passed: data.passed.present ? data.passed.value : this.passed,
      endedEarly: data.endedEarly.present
          ? data.endedEarly.value
          : this.endedEarly,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('bankId: $bankId, ')
          ..write('testId: $testId, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('runningSince: $runningSince, ')
          ..write('limitSeconds: $limitSeconds, ')
          ..write('passMarkPercent: $passMarkPercent, ')
          ..write('status: $status, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('scorePercent: $scorePercent, ')
          ..write('passed: $passed, ')
          ..write('endedEarly: $endedEarly')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mode,
    bankId,
    testId,
    title,
    createdAt,
    elapsedMs,
    runningSince,
    limitSeconds,
    passMarkPercent,
    status,
    currentIndex,
    finishedAt,
    scorePercent,
    passed,
    endedEarly,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.mode == this.mode &&
          other.bankId == this.bankId &&
          other.testId == this.testId &&
          other.title == this.title &&
          other.createdAt == this.createdAt &&
          other.elapsedMs == this.elapsedMs &&
          other.runningSince == this.runningSince &&
          other.limitSeconds == this.limitSeconds &&
          other.passMarkPercent == this.passMarkPercent &&
          other.status == this.status &&
          other.currentIndex == this.currentIndex &&
          other.finishedAt == this.finishedAt &&
          other.scorePercent == this.scorePercent &&
          other.passed == this.passed &&
          other.endedEarly == this.endedEarly);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<String> id;
  final Value<String> mode;
  final Value<String> bankId;
  final Value<String?> testId;
  final Value<String> title;
  final Value<DateTime> createdAt;
  final Value<int> elapsedMs;
  final Value<DateTime?> runningSince;
  final Value<int?> limitSeconds;
  final Value<int?> passMarkPercent;
  final Value<String> status;
  final Value<int> currentIndex;
  final Value<DateTime?> finishedAt;
  final Value<double?> scorePercent;
  final Value<bool?> passed;
  final Value<bool?> endedEarly;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.mode = const Value.absent(),
    this.bankId = const Value.absent(),
    this.testId = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.runningSince = const Value.absent(),
    this.limitSeconds = const Value.absent(),
    this.passMarkPercent = const Value.absent(),
    this.status = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.scorePercent = const Value.absent(),
    this.passed = const Value.absent(),
    this.endedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String mode,
    required String bankId,
    this.testId = const Value.absent(),
    required String title,
    required DateTime createdAt,
    this.elapsedMs = const Value.absent(),
    this.runningSince = const Value.absent(),
    this.limitSeconds = const Value.absent(),
    this.passMarkPercent = const Value.absent(),
    required String status,
    this.currentIndex = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.scorePercent = const Value.absent(),
    this.passed = const Value.absent(),
    this.endedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       mode = Value(mode),
       bankId = Value(bankId),
       title = Value(title),
       createdAt = Value(createdAt),
       status = Value(status);
  static Insertable<Session> custom({
    Expression<String>? id,
    Expression<String>? mode,
    Expression<String>? bankId,
    Expression<String>? testId,
    Expression<String>? title,
    Expression<DateTime>? createdAt,
    Expression<int>? elapsedMs,
    Expression<DateTime>? runningSince,
    Expression<int>? limitSeconds,
    Expression<int>? passMarkPercent,
    Expression<String>? status,
    Expression<int>? currentIndex,
    Expression<DateTime>? finishedAt,
    Expression<double>? scorePercent,
    Expression<bool>? passed,
    Expression<bool>? endedEarly,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mode != null) 'mode': mode,
      if (bankId != null) 'bank_id': bankId,
      if (testId != null) 'test_id': testId,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (runningSince != null) 'running_since': runningSince,
      if (limitSeconds != null) 'limit_seconds': limitSeconds,
      if (passMarkPercent != null) 'pass_mark_percent': passMarkPercent,
      if (status != null) 'status': status,
      if (currentIndex != null) 'current_index': currentIndex,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (scorePercent != null) 'score_percent': scorePercent,
      if (passed != null) 'passed': passed,
      if (endedEarly != null) 'ended_early': endedEarly,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? mode,
    Value<String>? bankId,
    Value<String?>? testId,
    Value<String>? title,
    Value<DateTime>? createdAt,
    Value<int>? elapsedMs,
    Value<DateTime?>? runningSince,
    Value<int?>? limitSeconds,
    Value<int?>? passMarkPercent,
    Value<String>? status,
    Value<int>? currentIndex,
    Value<DateTime?>? finishedAt,
    Value<double?>? scorePercent,
    Value<bool?>? passed,
    Value<bool?>? endedEarly,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      bankId: bankId ?? this.bankId,
      testId: testId ?? this.testId,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      runningSince: runningSince ?? this.runningSince,
      limitSeconds: limitSeconds ?? this.limitSeconds,
      passMarkPercent: passMarkPercent ?? this.passMarkPercent,
      status: status ?? this.status,
      currentIndex: currentIndex ?? this.currentIndex,
      finishedAt: finishedAt ?? this.finishedAt,
      scorePercent: scorePercent ?? this.scorePercent,
      passed: passed ?? this.passed,
      endedEarly: endedEarly ?? this.endedEarly,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (bankId.present) {
      map['bank_id'] = Variable<String>(bankId.value);
    }
    if (testId.present) {
      map['test_id'] = Variable<String>(testId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (runningSince.present) {
      map['running_since'] = Variable<DateTime>(runningSince.value);
    }
    if (limitSeconds.present) {
      map['limit_seconds'] = Variable<int>(limitSeconds.value);
    }
    if (passMarkPercent.present) {
      map['pass_mark_percent'] = Variable<int>(passMarkPercent.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (scorePercent.present) {
      map['score_percent'] = Variable<double>(scorePercent.value);
    }
    if (passed.present) {
      map['passed'] = Variable<bool>(passed.value);
    }
    if (endedEarly.present) {
      map['ended_early'] = Variable<bool>(endedEarly.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('bankId: $bankId, ')
          ..write('testId: $testId, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('runningSince: $runningSince, ')
          ..write('limitSeconds: $limitSeconds, ')
          ..write('passMarkPercent: $passMarkPercent, ')
          ..write('status: $status, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('scorePercent: $scorePercent, ')
          ..write('passed: $passed, ')
          ..write('endedEarly: $endedEarly, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionItemsTable extends SessionItems
    with TableInfo<$SessionItemsTable, SessionItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _questionIdMeta = const VerificationMeta(
    'questionId',
  );
  @override
  late final GeneratedColumn<String> questionId = GeneratedColumn<String>(
    'question_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  @override
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotJsonMeta = const VerificationMeta(
    'snapshotJson',
  );
  @override
  late final GeneratedColumn<String> snapshotJson = GeneratedColumn<String>(
    'snapshot_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chosenIndexMeta = const VerificationMeta(
    'chosenIndex',
  );
  @override
  late final GeneratedColumn<int> chosenIndex = GeneratedColumn<int>(
    'chosen_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCorrectMeta = const VerificationMeta(
    'isCorrect',
  );
  @override
  late final GeneratedColumn<bool> isCorrect = GeneratedColumn<bool>(
    'is_correct',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_correct" IN (0, 1))',
    ),
  );
  static const VerificationMeta _flaggedMeta = const VerificationMeta(
    'flagged',
  );
  @override
  late final GeneratedColumn<bool> flagged = GeneratedColumn<bool>(
    'flagged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("flagged" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hintUsedMeta = const VerificationMeta(
    'hintUsed',
  );
  @override
  late final GeneratedColumn<bool> hintUsed = GeneratedColumn<bool>(
    'hint_used',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hint_used" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _timeMsMeta = const VerificationMeta('timeMs');
  @override
  late final GeneratedColumn<int> timeMs = GeneratedColumn<int>(
    'time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta(
    'answeredAt',
  );
  @override
  late final GeneratedColumn<DateTime> answeredAt = GeneratedColumn<DateTime>(
    'answered_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _firstChosenIndexMeta = const VerificationMeta(
    'firstChosenIndex',
  );
  @override
  late final GeneratedColumn<int> firstChosenIndex = GeneratedColumn<int>(
    'first_chosen_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keysCheckedMeta = const VerificationMeta(
    'keysChecked',
  );
  @override
  late final GeneratedColumn<bool> keysChecked = GeneratedColumn<bool>(
    'keys_checked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("keys_checked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _chapterChoiceMeta = const VerificationMeta(
    'chapterChoice',
  );
  @override
  late final GeneratedColumn<String> chapterChoice = GeneratedColumn<String>(
    'chapter_choice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sectionChoiceMeta = const VerificationMeta(
    'sectionChoice',
  );
  @override
  late final GeneratedColumn<String> sectionChoice = GeneratedColumn<String>(
    'section_choice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hintStepsMeta = const VerificationMeta(
    'hintSteps',
  );
  @override
  late final GeneratedColumn<int> hintSteps = GeneratedColumn<int>(
    'hint_steps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    position,
    questionId,
    sectionId,
    snapshotJson,
    chosenIndex,
    isCorrect,
    flagged,
    hintUsed,
    timeMs,
    answeredAt,
    firstChosenIndex,
    keysChecked,
    chapterChoice,
    sectionChoice,
    hintSteps,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('question_id')) {
      context.handle(
        _questionIdMeta,
        questionId.isAcceptableOrUnknown(data['question_id']!, _questionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_questionIdMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    }
    if (data.containsKey('snapshot_json')) {
      context.handle(
        _snapshotJsonMeta,
        snapshotJson.isAcceptableOrUnknown(
          data['snapshot_json']!,
          _snapshotJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snapshotJsonMeta);
    }
    if (data.containsKey('chosen_index')) {
      context.handle(
        _chosenIndexMeta,
        chosenIndex.isAcceptableOrUnknown(
          data['chosen_index']!,
          _chosenIndexMeta,
        ),
      );
    }
    if (data.containsKey('is_correct')) {
      context.handle(
        _isCorrectMeta,
        isCorrect.isAcceptableOrUnknown(data['is_correct']!, _isCorrectMeta),
      );
    }
    if (data.containsKey('flagged')) {
      context.handle(
        _flaggedMeta,
        flagged.isAcceptableOrUnknown(data['flagged']!, _flaggedMeta),
      );
    }
    if (data.containsKey('hint_used')) {
      context.handle(
        _hintUsedMeta,
        hintUsed.isAcceptableOrUnknown(data['hint_used']!, _hintUsedMeta),
      );
    }
    if (data.containsKey('time_ms')) {
      context.handle(
        _timeMsMeta,
        timeMs.isAcceptableOrUnknown(data['time_ms']!, _timeMsMeta),
      );
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    }
    if (data.containsKey('first_chosen_index')) {
      context.handle(
        _firstChosenIndexMeta,
        firstChosenIndex.isAcceptableOrUnknown(
          data['first_chosen_index']!,
          _firstChosenIndexMeta,
        ),
      );
    }
    if (data.containsKey('keys_checked')) {
      context.handle(
        _keysCheckedMeta,
        keysChecked.isAcceptableOrUnknown(
          data['keys_checked']!,
          _keysCheckedMeta,
        ),
      );
    }
    if (data.containsKey('chapter_choice')) {
      context.handle(
        _chapterChoiceMeta,
        chapterChoice.isAcceptableOrUnknown(
          data['chapter_choice']!,
          _chapterChoiceMeta,
        ),
      );
    }
    if (data.containsKey('section_choice')) {
      context.handle(
        _sectionChoiceMeta,
        sectionChoice.isAcceptableOrUnknown(
          data['section_choice']!,
          _sectionChoiceMeta,
        ),
      );
    }
    if (data.containsKey('hint_steps')) {
      context.handle(
        _hintStepsMeta,
        hintSteps.isAcceptableOrUnknown(data['hint_steps']!, _hintStepsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      questionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question_id'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      ),
      snapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_json'],
      )!,
      chosenIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chosen_index'],
      ),
      isCorrect: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_correct'],
      ),
      flagged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}flagged'],
      )!,
      hintUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hint_used'],
      )!,
      timeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_ms'],
      )!,
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}answered_at'],
      ),
      firstChosenIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_chosen_index'],
      ),
      keysChecked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}keys_checked'],
      )!,
      chapterChoice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_choice'],
      ),
      sectionChoice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_choice'],
      ),
      hintSteps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hint_steps'],
      )!,
    );
  }

  @override
  $SessionItemsTable createAlias(String alias) {
    return $SessionItemsTable(attachedDatabase, alias);
  }
}

class SessionItem extends DataClass implements Insertable<SessionItem> {
  final String id;
  final String sessionId;
  final int position;
  final String questionId;

  /// The section results are grouped under for this session.
  final String? sectionId;
  final String snapshotJson;

  /// Index into the snapshot's answers, or null if unanswered.
  final int? chosenIndex;
  final bool? isCorrect;
  final bool flagged;
  final bool hintUsed;
  final int timeMs;

  /// When the question was answered (the latest change, in a mock test).
  /// Empty for answers given before version 2.
  final DateTime? answeredAt;

  /// The first answer picked. In a mock test the answer can change, so this
  /// may differ from [chosenIndex]. Empty for answers given before version 2.
  final int? firstChosenIndex;

  /// Where to look: whether the key words were checked, the chapter and
  /// section picked (place ids), and how many steps of the hint were shown.
  final bool keysChecked;
  final String? chapterChoice;
  final String? sectionChoice;
  final int hintSteps;
  const SessionItem({
    required this.id,
    required this.sessionId,
    required this.position,
    required this.questionId,
    this.sectionId,
    required this.snapshotJson,
    this.chosenIndex,
    this.isCorrect,
    required this.flagged,
    required this.hintUsed,
    required this.timeMs,
    this.answeredAt,
    this.firstChosenIndex,
    required this.keysChecked,
    this.chapterChoice,
    this.sectionChoice,
    required this.hintSteps,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['position'] = Variable<int>(position);
    map['question_id'] = Variable<String>(questionId);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<String>(sectionId);
    }
    map['snapshot_json'] = Variable<String>(snapshotJson);
    if (!nullToAbsent || chosenIndex != null) {
      map['chosen_index'] = Variable<int>(chosenIndex);
    }
    if (!nullToAbsent || isCorrect != null) {
      map['is_correct'] = Variable<bool>(isCorrect);
    }
    map['flagged'] = Variable<bool>(flagged);
    map['hint_used'] = Variable<bool>(hintUsed);
    map['time_ms'] = Variable<int>(timeMs);
    if (!nullToAbsent || answeredAt != null) {
      map['answered_at'] = Variable<DateTime>(answeredAt);
    }
    if (!nullToAbsent || firstChosenIndex != null) {
      map['first_chosen_index'] = Variable<int>(firstChosenIndex);
    }
    map['keys_checked'] = Variable<bool>(keysChecked);
    if (!nullToAbsent || chapterChoice != null) {
      map['chapter_choice'] = Variable<String>(chapterChoice);
    }
    if (!nullToAbsent || sectionChoice != null) {
      map['section_choice'] = Variable<String>(sectionChoice);
    }
    map['hint_steps'] = Variable<int>(hintSteps);
    return map;
  }

  SessionItemsCompanion toCompanion(bool nullToAbsent) {
    return SessionItemsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      position: Value(position),
      questionId: Value(questionId),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
      snapshotJson: Value(snapshotJson),
      chosenIndex: chosenIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(chosenIndex),
      isCorrect: isCorrect == null && nullToAbsent
          ? const Value.absent()
          : Value(isCorrect),
      flagged: Value(flagged),
      hintUsed: Value(hintUsed),
      timeMs: Value(timeMs),
      answeredAt: answeredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(answeredAt),
      firstChosenIndex: firstChosenIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(firstChosenIndex),
      keysChecked: Value(keysChecked),
      chapterChoice: chapterChoice == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterChoice),
      sectionChoice: sectionChoice == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionChoice),
      hintSteps: Value(hintSteps),
    );
  }

  factory SessionItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionItem(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      position: serializer.fromJson<int>(json['position']),
      questionId: serializer.fromJson<String>(json['questionId']),
      sectionId: serializer.fromJson<String?>(json['sectionId']),
      snapshotJson: serializer.fromJson<String>(json['snapshotJson']),
      chosenIndex: serializer.fromJson<int?>(json['chosenIndex']),
      isCorrect: serializer.fromJson<bool?>(json['isCorrect']),
      flagged: serializer.fromJson<bool>(json['flagged']),
      hintUsed: serializer.fromJson<bool>(json['hintUsed']),
      timeMs: serializer.fromJson<int>(json['timeMs']),
      answeredAt: serializer.fromJson<DateTime?>(json['answeredAt']),
      firstChosenIndex: serializer.fromJson<int?>(json['firstChosenIndex']),
      keysChecked: serializer.fromJson<bool>(json['keysChecked']),
      chapterChoice: serializer.fromJson<String?>(json['chapterChoice']),
      sectionChoice: serializer.fromJson<String?>(json['sectionChoice']),
      hintSteps: serializer.fromJson<int>(json['hintSteps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'position': serializer.toJson<int>(position),
      'questionId': serializer.toJson<String>(questionId),
      'sectionId': serializer.toJson<String?>(sectionId),
      'snapshotJson': serializer.toJson<String>(snapshotJson),
      'chosenIndex': serializer.toJson<int?>(chosenIndex),
      'isCorrect': serializer.toJson<bool?>(isCorrect),
      'flagged': serializer.toJson<bool>(flagged),
      'hintUsed': serializer.toJson<bool>(hintUsed),
      'timeMs': serializer.toJson<int>(timeMs),
      'answeredAt': serializer.toJson<DateTime?>(answeredAt),
      'firstChosenIndex': serializer.toJson<int?>(firstChosenIndex),
      'keysChecked': serializer.toJson<bool>(keysChecked),
      'chapterChoice': serializer.toJson<String?>(chapterChoice),
      'sectionChoice': serializer.toJson<String?>(sectionChoice),
      'hintSteps': serializer.toJson<int>(hintSteps),
    };
  }

  SessionItem copyWith({
    String? id,
    String? sessionId,
    int? position,
    String? questionId,
    Value<String?> sectionId = const Value.absent(),
    String? snapshotJson,
    Value<int?> chosenIndex = const Value.absent(),
    Value<bool?> isCorrect = const Value.absent(),
    bool? flagged,
    bool? hintUsed,
    int? timeMs,
    Value<DateTime?> answeredAt = const Value.absent(),
    Value<int?> firstChosenIndex = const Value.absent(),
    bool? keysChecked,
    Value<String?> chapterChoice = const Value.absent(),
    Value<String?> sectionChoice = const Value.absent(),
    int? hintSteps,
  }) => SessionItem(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    position: position ?? this.position,
    questionId: questionId ?? this.questionId,
    sectionId: sectionId.present ? sectionId.value : this.sectionId,
    snapshotJson: snapshotJson ?? this.snapshotJson,
    chosenIndex: chosenIndex.present ? chosenIndex.value : this.chosenIndex,
    isCorrect: isCorrect.present ? isCorrect.value : this.isCorrect,
    flagged: flagged ?? this.flagged,
    hintUsed: hintUsed ?? this.hintUsed,
    timeMs: timeMs ?? this.timeMs,
    answeredAt: answeredAt.present ? answeredAt.value : this.answeredAt,
    firstChosenIndex: firstChosenIndex.present
        ? firstChosenIndex.value
        : this.firstChosenIndex,
    keysChecked: keysChecked ?? this.keysChecked,
    chapterChoice: chapterChoice.present
        ? chapterChoice.value
        : this.chapterChoice,
    sectionChoice: sectionChoice.present
        ? sectionChoice.value
        : this.sectionChoice,
    hintSteps: hintSteps ?? this.hintSteps,
  );
  SessionItem copyWithCompanion(SessionItemsCompanion data) {
    return SessionItem(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      position: data.position.present ? data.position.value : this.position,
      questionId: data.questionId.present
          ? data.questionId.value
          : this.questionId,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      snapshotJson: data.snapshotJson.present
          ? data.snapshotJson.value
          : this.snapshotJson,
      chosenIndex: data.chosenIndex.present
          ? data.chosenIndex.value
          : this.chosenIndex,
      isCorrect: data.isCorrect.present ? data.isCorrect.value : this.isCorrect,
      flagged: data.flagged.present ? data.flagged.value : this.flagged,
      hintUsed: data.hintUsed.present ? data.hintUsed.value : this.hintUsed,
      timeMs: data.timeMs.present ? data.timeMs.value : this.timeMs,
      answeredAt: data.answeredAt.present
          ? data.answeredAt.value
          : this.answeredAt,
      firstChosenIndex: data.firstChosenIndex.present
          ? data.firstChosenIndex.value
          : this.firstChosenIndex,
      keysChecked: data.keysChecked.present
          ? data.keysChecked.value
          : this.keysChecked,
      chapterChoice: data.chapterChoice.present
          ? data.chapterChoice.value
          : this.chapterChoice,
      sectionChoice: data.sectionChoice.present
          ? data.sectionChoice.value
          : this.sectionChoice,
      hintSteps: data.hintSteps.present ? data.hintSteps.value : this.hintSteps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionItem(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('questionId: $questionId, ')
          ..write('sectionId: $sectionId, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('chosenIndex: $chosenIndex, ')
          ..write('isCorrect: $isCorrect, ')
          ..write('flagged: $flagged, ')
          ..write('hintUsed: $hintUsed, ')
          ..write('timeMs: $timeMs, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('firstChosenIndex: $firstChosenIndex, ')
          ..write('keysChecked: $keysChecked, ')
          ..write('chapterChoice: $chapterChoice, ')
          ..write('sectionChoice: $sectionChoice, ')
          ..write('hintSteps: $hintSteps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    position,
    questionId,
    sectionId,
    snapshotJson,
    chosenIndex,
    isCorrect,
    flagged,
    hintUsed,
    timeMs,
    answeredAt,
    firstChosenIndex,
    keysChecked,
    chapterChoice,
    sectionChoice,
    hintSteps,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionItem &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.position == this.position &&
          other.questionId == this.questionId &&
          other.sectionId == this.sectionId &&
          other.snapshotJson == this.snapshotJson &&
          other.chosenIndex == this.chosenIndex &&
          other.isCorrect == this.isCorrect &&
          other.flagged == this.flagged &&
          other.hintUsed == this.hintUsed &&
          other.timeMs == this.timeMs &&
          other.answeredAt == this.answeredAt &&
          other.firstChosenIndex == this.firstChosenIndex &&
          other.keysChecked == this.keysChecked &&
          other.chapterChoice == this.chapterChoice &&
          other.sectionChoice == this.sectionChoice &&
          other.hintSteps == this.hintSteps);
}

class SessionItemsCompanion extends UpdateCompanion<SessionItem> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<int> position;
  final Value<String> questionId;
  final Value<String?> sectionId;
  final Value<String> snapshotJson;
  final Value<int?> chosenIndex;
  final Value<bool?> isCorrect;
  final Value<bool> flagged;
  final Value<bool> hintUsed;
  final Value<int> timeMs;
  final Value<DateTime?> answeredAt;
  final Value<int?> firstChosenIndex;
  final Value<bool> keysChecked;
  final Value<String?> chapterChoice;
  final Value<String?> sectionChoice;
  final Value<int> hintSteps;
  final Value<int> rowid;
  const SessionItemsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.position = const Value.absent(),
    this.questionId = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.snapshotJson = const Value.absent(),
    this.chosenIndex = const Value.absent(),
    this.isCorrect = const Value.absent(),
    this.flagged = const Value.absent(),
    this.hintUsed = const Value.absent(),
    this.timeMs = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.firstChosenIndex = const Value.absent(),
    this.keysChecked = const Value.absent(),
    this.chapterChoice = const Value.absent(),
    this.sectionChoice = const Value.absent(),
    this.hintSteps = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionItemsCompanion.insert({
    required String id,
    required String sessionId,
    required int position,
    required String questionId,
    this.sectionId = const Value.absent(),
    required String snapshotJson,
    this.chosenIndex = const Value.absent(),
    this.isCorrect = const Value.absent(),
    this.flagged = const Value.absent(),
    this.hintUsed = const Value.absent(),
    this.timeMs = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.firstChosenIndex = const Value.absent(),
    this.keysChecked = const Value.absent(),
    this.chapterChoice = const Value.absent(),
    this.sectionChoice = const Value.absent(),
    this.hintSteps = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       position = Value(position),
       questionId = Value(questionId),
       snapshotJson = Value(snapshotJson);
  static Insertable<SessionItem> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<int>? position,
    Expression<String>? questionId,
    Expression<String>? sectionId,
    Expression<String>? snapshotJson,
    Expression<int>? chosenIndex,
    Expression<bool>? isCorrect,
    Expression<bool>? flagged,
    Expression<bool>? hintUsed,
    Expression<int>? timeMs,
    Expression<DateTime>? answeredAt,
    Expression<int>? firstChosenIndex,
    Expression<bool>? keysChecked,
    Expression<String>? chapterChoice,
    Expression<String>? sectionChoice,
    Expression<int>? hintSteps,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (position != null) 'position': position,
      if (questionId != null) 'question_id': questionId,
      if (sectionId != null) 'section_id': sectionId,
      if (snapshotJson != null) 'snapshot_json': snapshotJson,
      if (chosenIndex != null) 'chosen_index': chosenIndex,
      if (isCorrect != null) 'is_correct': isCorrect,
      if (flagged != null) 'flagged': flagged,
      if (hintUsed != null) 'hint_used': hintUsed,
      if (timeMs != null) 'time_ms': timeMs,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (firstChosenIndex != null) 'first_chosen_index': firstChosenIndex,
      if (keysChecked != null) 'keys_checked': keysChecked,
      if (chapterChoice != null) 'chapter_choice': chapterChoice,
      if (sectionChoice != null) 'section_choice': sectionChoice,
      if (hintSteps != null) 'hint_steps': hintSteps,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<int>? position,
    Value<String>? questionId,
    Value<String?>? sectionId,
    Value<String>? snapshotJson,
    Value<int?>? chosenIndex,
    Value<bool?>? isCorrect,
    Value<bool>? flagged,
    Value<bool>? hintUsed,
    Value<int>? timeMs,
    Value<DateTime?>? answeredAt,
    Value<int?>? firstChosenIndex,
    Value<bool>? keysChecked,
    Value<String?>? chapterChoice,
    Value<String?>? sectionChoice,
    Value<int>? hintSteps,
    Value<int>? rowid,
  }) {
    return SessionItemsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      position: position ?? this.position,
      questionId: questionId ?? this.questionId,
      sectionId: sectionId ?? this.sectionId,
      snapshotJson: snapshotJson ?? this.snapshotJson,
      chosenIndex: chosenIndex ?? this.chosenIndex,
      isCorrect: isCorrect ?? this.isCorrect,
      flagged: flagged ?? this.flagged,
      hintUsed: hintUsed ?? this.hintUsed,
      timeMs: timeMs ?? this.timeMs,
      answeredAt: answeredAt ?? this.answeredAt,
      firstChosenIndex: firstChosenIndex ?? this.firstChosenIndex,
      keysChecked: keysChecked ?? this.keysChecked,
      chapterChoice: chapterChoice ?? this.chapterChoice,
      sectionChoice: sectionChoice ?? this.sectionChoice,
      hintSteps: hintSteps ?? this.hintSteps,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (questionId.present) {
      map['question_id'] = Variable<String>(questionId.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (snapshotJson.present) {
      map['snapshot_json'] = Variable<String>(snapshotJson.value);
    }
    if (chosenIndex.present) {
      map['chosen_index'] = Variable<int>(chosenIndex.value);
    }
    if (isCorrect.present) {
      map['is_correct'] = Variable<bool>(isCorrect.value);
    }
    if (flagged.present) {
      map['flagged'] = Variable<bool>(flagged.value);
    }
    if (hintUsed.present) {
      map['hint_used'] = Variable<bool>(hintUsed.value);
    }
    if (timeMs.present) {
      map['time_ms'] = Variable<int>(timeMs.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(answeredAt.value);
    }
    if (firstChosenIndex.present) {
      map['first_chosen_index'] = Variable<int>(firstChosenIndex.value);
    }
    if (keysChecked.present) {
      map['keys_checked'] = Variable<bool>(keysChecked.value);
    }
    if (chapterChoice.present) {
      map['chapter_choice'] = Variable<String>(chapterChoice.value);
    }
    if (sectionChoice.present) {
      map['section_choice'] = Variable<String>(sectionChoice.value);
    }
    if (hintSteps.present) {
      map['hint_steps'] = Variable<int>(hintSteps.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionItemsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('questionId: $questionId, ')
          ..write('sectionId: $sectionId, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('chosenIndex: $chosenIndex, ')
          ..write('isCorrect: $isCorrect, ')
          ..write('flagged: $flagged, ')
          ..write('hintUsed: $hintUsed, ')
          ..write('timeMs: $timeMs, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('firstChosenIndex: $firstChosenIndex, ')
          ..write('keysChecked: $keysChecked, ')
          ..write('chapterChoice: $chapterChoice, ')
          ..write('sectionChoice: $sectionChoice, ')
          ..write('hintSteps: $hintSteps, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, Bookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bankIdMeta = const VerificationMeta('bankId');
  @override
  late final GeneratedColumn<String> bankId = GeneratedColumn<String>(
    'bank_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionIdMeta = const VerificationMeta(
    'questionId',
  );
  @override
  late final GeneratedColumn<String> questionId = GeneratedColumn<String>(
    'question_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [bankId, questionId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Bookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('bank_id')) {
      context.handle(
        _bankIdMeta,
        bankId.isAcceptableOrUnknown(data['bank_id']!, _bankIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bankIdMeta);
    }
    if (data.containsKey('question_id')) {
      context.handle(
        _questionIdMeta,
        questionId.isAcceptableOrUnknown(data['question_id']!, _questionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_questionIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bankId, questionId};
  @override
  Bookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bookmark(
      bankId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_id'],
      )!,
      questionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class Bookmark extends DataClass implements Insertable<Bookmark> {
  final String bankId;
  final String questionId;
  final DateTime createdAt;
  const Bookmark({
    required this.bankId,
    required this.questionId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['bank_id'] = Variable<String>(bankId);
    map['question_id'] = Variable<String>(questionId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      bankId: Value(bankId),
      questionId: Value(questionId),
      createdAt: Value(createdAt),
    );
  }

  factory Bookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bookmark(
      bankId: serializer.fromJson<String>(json['bankId']),
      questionId: serializer.fromJson<String>(json['questionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bankId': serializer.toJson<String>(bankId),
      'questionId': serializer.toJson<String>(questionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Bookmark copyWith({
    String? bankId,
    String? questionId,
    DateTime? createdAt,
  }) => Bookmark(
    bankId: bankId ?? this.bankId,
    questionId: questionId ?? this.questionId,
    createdAt: createdAt ?? this.createdAt,
  );
  Bookmark copyWithCompanion(BookmarksCompanion data) {
    return Bookmark(
      bankId: data.bankId.present ? data.bankId.value : this.bankId,
      questionId: data.questionId.present
          ? data.questionId.value
          : this.questionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bookmark(')
          ..write('bankId: $bankId, ')
          ..write('questionId: $questionId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bankId, questionId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bookmark &&
          other.bankId == this.bankId &&
          other.questionId == this.questionId &&
          other.createdAt == this.createdAt);
}

class BookmarksCompanion extends UpdateCompanion<Bookmark> {
  final Value<String> bankId;
  final Value<String> questionId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const BookmarksCompanion({
    this.bankId = const Value.absent(),
    this.questionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookmarksCompanion.insert({
    required String bankId,
    required String questionId,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : bankId = Value(bankId),
       questionId = Value(questionId),
       createdAt = Value(createdAt);
  static Insertable<Bookmark> custom({
    Expression<String>? bankId,
    Expression<String>? questionId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bankId != null) 'bank_id': bankId,
      if (questionId != null) 'question_id': questionId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookmarksCompanion copyWith({
    Value<String>? bankId,
    Value<String>? questionId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return BookmarksCompanion(
      bankId: bankId ?? this.bankId,
      questionId: questionId ?? this.questionId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bankId.present) {
      map['bank_id'] = Variable<String>(bankId.value);
    }
    if (questionId.present) {
      map['question_id'] = Variable<String>(questionId.value);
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
    return (StringBuffer('BookmarksCompanion(')
          ..write('bankId: $bankId, ')
          ..write('questionId: $questionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReportsTable extends Reports with TableInfo<$ReportsTable, Report> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankIdMeta = const VerificationMeta('bankId');
  @override
  late final GeneratedColumn<String> bankId = GeneratedColumn<String>(
    'bank_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionIdMeta = const VerificationMeta(
    'questionId',
  );
  @override
  late final GeneratedColumn<String> questionId = GeneratedColumn<String>(
    'question_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bankId,
    questionId,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<Report> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bank_id')) {
      context.handle(
        _bankIdMeta,
        bankId.isAcceptableOrUnknown(data['bank_id']!, _bankIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bankIdMeta);
    }
    if (data.containsKey('question_id')) {
      context.handle(
        _questionIdMeta,
        questionId.isAcceptableOrUnknown(data['question_id']!, _questionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_questionIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    } else if (isInserting) {
      context.missing(_noteMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Report map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Report(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bankId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_id'],
      )!,
      questionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question_id'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ReportsTable createAlias(String alias) {
    return $ReportsTable(attachedDatabase, alias);
  }
}

class Report extends DataClass implements Insertable<Report> {
  final String id;
  final String bankId;
  final String questionId;
  final String note;
  final DateTime createdAt;
  const Report({
    required this.id,
    required this.bankId,
    required this.questionId,
    required this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bank_id'] = Variable<String>(bankId);
    map['question_id'] = Variable<String>(questionId);
    map['note'] = Variable<String>(note);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ReportsCompanion toCompanion(bool nullToAbsent) {
    return ReportsCompanion(
      id: Value(id),
      bankId: Value(bankId),
      questionId: Value(questionId),
      note: Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Report.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Report(
      id: serializer.fromJson<String>(json['id']),
      bankId: serializer.fromJson<String>(json['bankId']),
      questionId: serializer.fromJson<String>(json['questionId']),
      note: serializer.fromJson<String>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bankId': serializer.toJson<String>(bankId),
      'questionId': serializer.toJson<String>(questionId),
      'note': serializer.toJson<String>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Report copyWith({
    String? id,
    String? bankId,
    String? questionId,
    String? note,
    DateTime? createdAt,
  }) => Report(
    id: id ?? this.id,
    bankId: bankId ?? this.bankId,
    questionId: questionId ?? this.questionId,
    note: note ?? this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  Report copyWithCompanion(ReportsCompanion data) {
    return Report(
      id: data.id.present ? data.id.value : this.id,
      bankId: data.bankId.present ? data.bankId.value : this.bankId,
      questionId: data.questionId.present
          ? data.questionId.value
          : this.questionId,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Report(')
          ..write('id: $id, ')
          ..write('bankId: $bankId, ')
          ..write('questionId: $questionId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, bankId, questionId, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Report &&
          other.id == this.id &&
          other.bankId == this.bankId &&
          other.questionId == this.questionId &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class ReportsCompanion extends UpdateCompanion<Report> {
  final Value<String> id;
  final Value<String> bankId;
  final Value<String> questionId;
  final Value<String> note;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ReportsCompanion({
    this.id = const Value.absent(),
    this.bankId = const Value.absent(),
    this.questionId = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReportsCompanion.insert({
    required String id,
    required String bankId,
    required String questionId,
    required String note,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bankId = Value(bankId),
       questionId = Value(questionId),
       note = Value(note),
       createdAt = Value(createdAt);
  static Insertable<Report> custom({
    Expression<String>? id,
    Expression<String>? bankId,
    Expression<String>? questionId,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bankId != null) 'bank_id': bankId,
      if (questionId != null) 'question_id': questionId,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReportsCompanion copyWith({
    Value<String>? id,
    Value<String>? bankId,
    Value<String>? questionId,
    Value<String>? note,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ReportsCompanion(
      id: id ?? this.id,
      bankId: bankId ?? this.bankId,
      questionId: questionId ?? this.questionId,
      note: note ?? this.note,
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
    if (bankId.present) {
      map['bank_id'] = Variable<String>(bankId.value);
    }
    if (questionId.present) {
      map['question_id'] = Variable<String>(questionId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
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
    return (StringBuffer('ReportsCompanion(')
          ..write('id: $id, ')
          ..write('bankId: $bankId, ')
          ..write('questionId: $questionId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProgressDb extends GeneratedDatabase {
  _$ProgressDb(QueryExecutor e) : super(e);
  $ProgressDbManager get managers => $ProgressDbManager(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $SessionItemsTable sessionItems = $SessionItemsTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $ReportsTable reports = $ReportsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessions,
    sessionItems,
    bookmarks,
    reports,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  required String id,
  required String mode,
  required String bankId,
  Value<String?> testId,
  required String title,
  required DateTime createdAt,
  Value<int> elapsedMs,
  Value<DateTime?> runningSince,
  Value<int?> limitSeconds,
  Value<int?> passMarkPercent,
  required String status,
  Value<int> currentIndex,
  Value<DateTime?> finishedAt,
  Value<double?> scorePercent,
  Value<bool?> passed,
  Value<bool?> endedEarly,
  Value<int> rowid,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> id,
  Value<String> mode,
  Value<String> bankId,
  Value<String?> testId,
  Value<String> title,
  Value<DateTime> createdAt,
  Value<int> elapsedMs,
  Value<DateTime?> runningSince,
  Value<int?> limitSeconds,
  Value<int?> passMarkPercent,
  Value<String> status,
  Value<int> currentIndex,
  Value<DateTime?> finishedAt,
  Value<double?> scorePercent,
  Value<bool?> passed,
  Value<bool?> endedEarly,
  Value<int> rowid,
});

class $$SessionsTableFilterComposer
    extends Composer<_$ProgressDb, $SessionsTable> {
  $$SessionsTableFilterComposer({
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

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get testId => $composableBuilder(
    column: $table.testId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get runningSince => $composableBuilder(
    column: $table.runningSince,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitSeconds => $composableBuilder(
    column: $table.limitSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get passMarkPercent => $composableBuilder(
    column: $table.passMarkPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get scorePercent => $composableBuilder(
    column: $table.scorePercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get passed => $composableBuilder(
    column: $table.passed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionsTableOrderingComposer
    extends Composer<_$ProgressDb, $SessionsTable> {
  $$SessionsTableOrderingComposer({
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

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get testId => $composableBuilder(
    column: $table.testId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get runningSince => $composableBuilder(
    column: $table.runningSince,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitSeconds => $composableBuilder(
    column: $table.limitSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get passMarkPercent => $composableBuilder(
    column: $table.passMarkPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get scorePercent => $composableBuilder(
    column: $table.scorePercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get passed => $composableBuilder(
    column: $table.passed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$ProgressDb, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get bankId =>
      $composableBuilder(column: $table.bankId, builder: (column) => column);

  GeneratedColumn<String> get testId =>
      $composableBuilder(column: $table.testId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);

  GeneratedColumn<DateTime> get runningSince => $composableBuilder(
    column: $table.runningSince,
    builder: (column) => column,
  );

  GeneratedColumn<int> get limitSeconds => $composableBuilder(
    column: $table.limitSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get passMarkPercent => $composableBuilder(
    column: $table.passMarkPercent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get scorePercent => $composableBuilder(
    column: $table.scorePercent,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get passed =>
      $composableBuilder(column: $table.passed, builder: (column) => column);

  GeneratedColumn<bool> get endedEarly => $composableBuilder(
    column: $table.endedEarly,
    builder: (column) => column,
  );
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$ProgressDb,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, BaseReferences<_$ProgressDb, $SessionsTable, Session>),
          Session,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$ProgressDb db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> bankId = const Value.absent(),
                Value<String?> testId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<DateTime?> runningSince = const Value.absent(),
                Value<int?> limitSeconds = const Value.absent(),
                Value<int?> passMarkPercent = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<double?> scorePercent = const Value.absent(),
                Value<bool?> passed = const Value.absent(),
                Value<bool?> endedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                mode: mode,
                bankId: bankId,
                testId: testId,
                title: title,
                createdAt: createdAt,
                elapsedMs: elapsedMs,
                runningSince: runningSince,
                limitSeconds: limitSeconds,
                passMarkPercent: passMarkPercent,
                status: status,
                currentIndex: currentIndex,
                finishedAt: finishedAt,
                scorePercent: scorePercent,
                passed: passed,
                endedEarly: endedEarly,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String mode,
                required String bankId,
                Value<String?> testId = const Value.absent(),
                required String title,
                required DateTime createdAt,
                Value<int> elapsedMs = const Value.absent(),
                Value<DateTime?> runningSince = const Value.absent(),
                Value<int?> limitSeconds = const Value.absent(),
                Value<int?> passMarkPercent = const Value.absent(),
                required String status,
                Value<int> currentIndex = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<double?> scorePercent = const Value.absent(),
                Value<bool?> passed = const Value.absent(),
                Value<bool?> endedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                mode: mode,
                bankId: bankId,
                testId: testId,
                title: title,
                createdAt: createdAt,
                elapsedMs: elapsedMs,
                runningSince: runningSince,
                limitSeconds: limitSeconds,
                passMarkPercent: passMarkPercent,
                status: status,
                currentIndex: currentIndex,
                finishedAt: finishedAt,
                scorePercent: scorePercent,
                passed: passed,
                endedEarly: endedEarly,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, Session>(table),
                  BaseReferences<_$ProgressDb, $SessionsTable, Session>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDb,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, BaseReferences<_$ProgressDb, $SessionsTable, Session>),
      Session,
      PrefetchHooks Function()
    >;
typedef $$SessionItemsTableCreateCompanionBuilder =
    SessionItemsCompanion Function({
      required String id,
      required String sessionId,
      required int position,
      required String questionId,
      Value<String?> sectionId,
      required String snapshotJson,
      Value<int?> chosenIndex,
      Value<bool?> isCorrect,
      Value<bool> flagged,
      Value<bool> hintUsed,
      Value<int> timeMs,
      Value<DateTime?> answeredAt,
      Value<int?> firstChosenIndex,
      Value<bool> keysChecked,
      Value<String?> chapterChoice,
      Value<String?> sectionChoice,
      Value<int> hintSteps,
      Value<int> rowid,
    });
typedef $$SessionItemsTableUpdateCompanionBuilder =
    SessionItemsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<int> position,
      Value<String> questionId,
      Value<String?> sectionId,
      Value<String> snapshotJson,
      Value<int?> chosenIndex,
      Value<bool?> isCorrect,
      Value<bool> flagged,
      Value<bool> hintUsed,
      Value<int> timeMs,
      Value<DateTime?> answeredAt,
      Value<int?> firstChosenIndex,
      Value<bool> keysChecked,
      Value<String?> chapterChoice,
      Value<String?> sectionChoice,
      Value<int> hintSteps,
      Value<int> rowid,
    });

class $$SessionItemsTableFilterComposer
    extends Composer<_$ProgressDb, $SessionItemsTable> {
  $$SessionItemsTableFilterComposer({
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

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chosenIndex => $composableBuilder(
    column: $table.chosenIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCorrect => $composableBuilder(
    column: $table.isCorrect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get flagged => $composableBuilder(
    column: $table.flagged,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hintUsed => $composableBuilder(
    column: $table.hintUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeMs => $composableBuilder(
    column: $table.timeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstChosenIndex => $composableBuilder(
    column: $table.firstChosenIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get keysChecked => $composableBuilder(
    column: $table.keysChecked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterChoice => $composableBuilder(
    column: $table.chapterChoice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionChoice => $composableBuilder(
    column: $table.sectionChoice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hintSteps => $composableBuilder(
    column: $table.hintSteps,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionItemsTableOrderingComposer
    extends Composer<_$ProgressDb, $SessionItemsTable> {
  $$SessionItemsTableOrderingComposer({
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

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chosenIndex => $composableBuilder(
    column: $table.chosenIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCorrect => $composableBuilder(
    column: $table.isCorrect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get flagged => $composableBuilder(
    column: $table.flagged,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hintUsed => $composableBuilder(
    column: $table.hintUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeMs => $composableBuilder(
    column: $table.timeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstChosenIndex => $composableBuilder(
    column: $table.firstChosenIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get keysChecked => $composableBuilder(
    column: $table.keysChecked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterChoice => $composableBuilder(
    column: $table.chapterChoice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionChoice => $composableBuilder(
    column: $table.sectionChoice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hintSteps => $composableBuilder(
    column: $table.hintSteps,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionItemsTableAnnotationComposer
    extends Composer<_$ProgressDb, $SessionItemsTable> {
  $$SessionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chosenIndex => $composableBuilder(
    column: $table.chosenIndex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isCorrect =>
      $composableBuilder(column: $table.isCorrect, builder: (column) => column);

  GeneratedColumn<bool> get flagged =>
      $composableBuilder(column: $table.flagged, builder: (column) => column);

  GeneratedColumn<bool> get hintUsed =>
      $composableBuilder(column: $table.hintUsed, builder: (column) => column);

  GeneratedColumn<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => column);

  GeneratedColumn<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get firstChosenIndex => $composableBuilder(
    column: $table.firstChosenIndex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get keysChecked => $composableBuilder(
    column: $table.keysChecked,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterChoice => $composableBuilder(
    column: $table.chapterChoice,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sectionChoice => $composableBuilder(
    column: $table.sectionChoice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hintSteps =>
      $composableBuilder(column: $table.hintSteps, builder: (column) => column);
}

class $$SessionItemsTableTableManager
    extends
        RootTableManager<
          _$ProgressDb,
          $SessionItemsTable,
          SessionItem,
          $$SessionItemsTableFilterComposer,
          $$SessionItemsTableOrderingComposer,
          $$SessionItemsTableAnnotationComposer,
          $$SessionItemsTableCreateCompanionBuilder,
          $$SessionItemsTableUpdateCompanionBuilder,
          (
            SessionItem,
            BaseReferences<_$ProgressDb, $SessionItemsTable, SessionItem>,
          ),
          SessionItem,
          PrefetchHooks Function()
        > {
  $$SessionItemsTableTableManager(_$ProgressDb db, $SessionItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> questionId = const Value.absent(),
                Value<String?> sectionId = const Value.absent(),
                Value<String> snapshotJson = const Value.absent(),
                Value<int?> chosenIndex = const Value.absent(),
                Value<bool?> isCorrect = const Value.absent(),
                Value<bool> flagged = const Value.absent(),
                Value<bool> hintUsed = const Value.absent(),
                Value<int> timeMs = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<int?> firstChosenIndex = const Value.absent(),
                Value<bool> keysChecked = const Value.absent(),
                Value<String?> chapterChoice = const Value.absent(),
                Value<String?> sectionChoice = const Value.absent(),
                Value<int> hintSteps = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionItemsCompanion(
                id: id,
                sessionId: sessionId,
                position: position,
                questionId: questionId,
                sectionId: sectionId,
                snapshotJson: snapshotJson,
                chosenIndex: chosenIndex,
                isCorrect: isCorrect,
                flagged: flagged,
                hintUsed: hintUsed,
                timeMs: timeMs,
                answeredAt: answeredAt,
                firstChosenIndex: firstChosenIndex,
                keysChecked: keysChecked,
                chapterChoice: chapterChoice,
                sectionChoice: sectionChoice,
                hintSteps: hintSteps,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required int position,
                required String questionId,
                Value<String?> sectionId = const Value.absent(),
                required String snapshotJson,
                Value<int?> chosenIndex = const Value.absent(),
                Value<bool?> isCorrect = const Value.absent(),
                Value<bool> flagged = const Value.absent(),
                Value<bool> hintUsed = const Value.absent(),
                Value<int> timeMs = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<int?> firstChosenIndex = const Value.absent(),
                Value<bool> keysChecked = const Value.absent(),
                Value<String?> chapterChoice = const Value.absent(),
                Value<String?> sectionChoice = const Value.absent(),
                Value<int> hintSteps = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionItemsCompanion.insert(
                id: id,
                sessionId: sessionId,
                position: position,
                questionId: questionId,
                sectionId: sectionId,
                snapshotJson: snapshotJson,
                chosenIndex: chosenIndex,
                isCorrect: isCorrect,
                flagged: flagged,
                hintUsed: hintUsed,
                timeMs: timeMs,
                answeredAt: answeredAt,
                firstChosenIndex: firstChosenIndex,
                keysChecked: keysChecked,
                chapterChoice: chapterChoice,
                sectionChoice: sectionChoice,
                hintSteps: hintSteps,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionItemsTable, SessionItem>(table),
                  BaseReferences<_$ProgressDb, $SessionItemsTable, SessionItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDb,
      $SessionItemsTable,
      SessionItem,
      $$SessionItemsTableFilterComposer,
      $$SessionItemsTableOrderingComposer,
      $$SessionItemsTableAnnotationComposer,
      $$SessionItemsTableCreateCompanionBuilder,
      $$SessionItemsTableUpdateCompanionBuilder,
      (
        SessionItem,
        BaseReferences<_$ProgressDb, $SessionItemsTable, SessionItem>,
      ),
      SessionItem,
      PrefetchHooks Function()
    >;
typedef $$BookmarksTableCreateCompanionBuilder = BookmarksCompanion Function({
  required String bankId,
  required String questionId,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$BookmarksTableUpdateCompanionBuilder = BookmarksCompanion Function({
  Value<String> bankId,
  Value<String> questionId,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$BookmarksTableFilterComposer
    extends Composer<_$ProgressDb, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$ProgressDb, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$ProgressDb, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bankId =>
      $composableBuilder(column: $table.bankId, builder: (column) => column);

  GeneratedColumn<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$ProgressDb,
          $BookmarksTable,
          Bookmark,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (Bookmark, BaseReferences<_$ProgressDb, $BookmarksTable, Bookmark>),
          Bookmark,
          PrefetchHooks Function()
        > {
  $$BookmarksTableTableManager(_$ProgressDb db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bankId = const Value.absent(),
                Value<String> questionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion(
                bankId: bankId,
                questionId: questionId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bankId,
                required String questionId,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion.insert(
                bankId: bankId,
                questionId: questionId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BookmarksTable, Bookmark>(table),
                  BaseReferences<_$ProgressDb, $BookmarksTable, Bookmark>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDb,
      $BookmarksTable,
      Bookmark,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (Bookmark, BaseReferences<_$ProgressDb, $BookmarksTable, Bookmark>),
      Bookmark,
      PrefetchHooks Function()
    >;
typedef $$ReportsTableCreateCompanionBuilder = ReportsCompanion Function({
  required String id,
  required String bankId,
  required String questionId,
  required String note,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$ReportsTableUpdateCompanionBuilder = ReportsCompanion Function({
  Value<String> id,
  Value<String> bankId,
  Value<String> questionId,
  Value<String> note,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$ReportsTableFilterComposer
    extends Composer<_$ProgressDb, $ReportsTable> {
  $$ReportsTableFilterComposer({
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

  ColumnFilters<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReportsTableOrderingComposer
    extends Composer<_$ProgressDb, $ReportsTable> {
  $$ReportsTableOrderingComposer({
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

  ColumnOrderings<String> get bankId => $composableBuilder(
    column: $table.bankId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReportsTableAnnotationComposer
    extends Composer<_$ProgressDb, $ReportsTable> {
  $$ReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bankId =>
      $composableBuilder(column: $table.bankId, builder: (column) => column);

  GeneratedColumn<String> get questionId => $composableBuilder(
    column: $table.questionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ReportsTableTableManager
    extends
        RootTableManager<
          _$ProgressDb,
          $ReportsTable,
          Report,
          $$ReportsTableFilterComposer,
          $$ReportsTableOrderingComposer,
          $$ReportsTableAnnotationComposer,
          $$ReportsTableCreateCompanionBuilder,
          $$ReportsTableUpdateCompanionBuilder,
          (Report, BaseReferences<_$ProgressDb, $ReportsTable, Report>),
          Report,
          PrefetchHooks Function()
        > {
  $$ReportsTableTableManager(_$ProgressDb db, $ReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bankId = const Value.absent(),
                Value<String> questionId = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReportsCompanion(
                id: id,
                bankId: bankId,
                questionId: questionId,
                note: note,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bankId,
                required String questionId,
                required String note,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ReportsCompanion.insert(
                id: id,
                bankId: bankId,
                questionId: questionId,
                note: note,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReportsTable, Report>(table),
                  BaseReferences<_$ProgressDb, $ReportsTable, Report>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDb,
      $ReportsTable,
      Report,
      $$ReportsTableFilterComposer,
      $$ReportsTableOrderingComposer,
      $$ReportsTableAnnotationComposer,
      $$ReportsTableCreateCompanionBuilder,
      $$ReportsTableUpdateCompanionBuilder,
      (Report, BaseReferences<_$ProgressDb, $ReportsTable, Report>),
      Report,
      PrefetchHooks Function()
    >;

class $ProgressDbManager {
  final _$ProgressDb _db;
  $ProgressDbManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$SessionItemsTableTableManager get sessionItems =>
      $$SessionItemsTableTableManager(_db, _db.sessionItems);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$ReportsTableTableManager get reports =>
      $$ReportsTableTableManager(_db, _db.reports);
}
