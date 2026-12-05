import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:bdt/main.dart';
import 'package:bdt/service/BreakDownService.dart';
import 'package:bdt/service/LocalNotificationService.dart';
import 'package:bdt/service/PreferenceService.dart';
import 'package:bdt/service/SignalService.dart';
import 'package:bdt/ui/time_picker.dart';
import 'package:bdt/ui/utils.dart';
import 'package:battery_optimization_permission/battery_optimization_permission.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_fgbg/flutter_fgbg.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sliding_action_button/sliding_action_button.dart';
import 'package:sound_mode_advanced/sound_mode_advanced.dart';
import 'package:system_clock/system_clock.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/app_localizations.dart';
import '../model/BreakDown.dart';
import '../model/common.dart';
import '../service/ColorService.dart';
import '../util/dates.dart';
import '../util/prefs.dart';
import 'SettingsScreen.dart';
import 'SlidingControl.dart';
import 'VolumeSliderDialog.dart';
import 'dialogs.dart';

class BDTScaffold extends StatefulWidget {

  @override
  State<StatefulWidget> createState() {
    return BDTScaffoldState();
  }
}

final MAX_BREAKS = 20;
final MAX_SLICE = 60;
final CENTER_RADIUS = 60.0;

final String rightArrow = '\u279C';
final String upArrow = '\u21D3';
final String downArrow = '\u21D1';



@pragma('vm:entry-point')
class BDTScaffoldState extends State<BDTScaffold> with SingleTickerProviderStateMixin {

  final HOMEPAGE = 'bdt.jepfa.de';
  final HOMEPAGE_SCHEME = 'https://';
  
  final _BUILD_BREAKDOWN_ITEM = 'build_breakdown_item';

  int _touchedIndex = -1;
  int _passedIndex = -1;
  int _draggingStartIndex = -1;
  int _draggingIndex = -1;

  Duration _duration = kReleaseMode ? const Duration(minutes: 60): const Duration(seconds: 60);
  Duration? _originDuration;
  Duration? _pausedAfterStart = null;
  late DateTime _time;
  DateTime? _originTime;
  DateTime? _startedAt;
  DateTime? _preStartedAt;
  DateTime? _originStartedAt;
  DateTime? _preFinishedAt;

  int _breakDownCount = 3;

  final _selectedSlices = HashSet<int>();
  int? _pinnedBreakDownId;

  TimerMode _timerMode = TimerMode.RELATIVE;
  Direction _direction = Direction.ASC;
  RunMode _runMode = RunMode.NO_REPEAT;
  int _repetition = 0;
  RelativeProgressPresentation _relativeProgressPresentation = RelativeProgressPresentation.ALL;
  AbsoluteProgressPresentation _absoluteProgressPresentation = AbsoluteProgressPresentation.ALL;

  List<BreakDown> _loadedBreakDowns = List.of(predefinedBreakDowns);
  BreakDown? _selectedBreakDown = null;
  bool _hasDurationChangedForCurrentBreakDown = false;
  bool _hasTimeChangedForCurrentBreakDown = false;

  final _notificationService = LocalNotificationService();
  final _preferenceService = PreferenceService();
  Timer? _runTimer;
  int _volume = DEFAULT_VOLUME;
  RingerModeStatus _ringerStatus = RingerModeStatus.unknown;

  late AnimationController _circleAnimationController;
  bool _circleAnimationDirection = false;
  double _circleAnimationLastValue = 0;

  Map<int, DateTime> _pastBreaks = HashMap();

  @pragma('vm:entry-point')
  static Future<void> signal1() async {
    debugPrint('sig 1');

    await notifySignal(1, SIG_1);
  }

  @pragma('vm:entry-point')
  static Future<void> signal2() async {
    debugPrint('sig 2');

    await notifySignal(2, SIG_2);
  }

  @pragma('vm:entry-point')
  static Future<void> signal3() async {
    debugPrint('sig 3');

    await notifySignal(3, SIG_3);
  }

  @pragma('vm:entry-point')
  static Future<void> signal4() async {
    debugPrint('sig 4');

    await notifySignal(4, SIG_4);
  }

  @pragma('vm:entry-point')
  static Future<void> signal5() async {
    debugPrint('sig 5');

    await notifySignal(5, SIG_5);
  }

  @pragma('vm:entry-point')
  static Future<void> signal6() async {
    debugPrint('sig 6');

    await notifySignal(6, SIG_6);
  }

  @pragma('vm:entry-point')
  static Future<void> signal7() async {
    debugPrint('sig 7');

    await notifySignal(7, SIG_7);
  }

  @pragma('vm:entry-point')
  static Future<void> signal8() async {
    debugPrint('sig 8');

    await notifySignal(8, SIG_8);
  }

  @pragma('vm:entry-point')
  static Future<void> signal9() async {
    debugPrint('sig 9');

    await notifySignal(9, SIG_9);
  }

  @pragma('vm:entry-point')
  static Future<void> signal10() async {
    debugPrint('sig 10');

    await notifySignal(10, SIG_10);
  }

  @pragma('vm:entry-point')
  static Future<void> signal11() async {
    debugPrint('sig 11');

    await notifySignal(11, SIG_11);
  }

  @pragma('vm:entry-point')
  static Future<void> signal12() async {
    debugPrint('sig 12');

    await notifySignal(12, SIG_12);
  }

  @pragma('vm:entry-point')
  static Future<void> signal13() async {
    debugPrint('sig 13');

    await notifySignal(13, SIG_13);
  }

  @pragma('vm:entry-point')
  static Future<void> signal14() async {
    debugPrint('sig 14');

    await notifySignal(14, SIG_14);
  }

  @pragma('vm:entry-point')
  static Future<void> signal15() async {
    debugPrint('sig 15');

    await notifySignal(15, SIG_15);
  }

  @pragma('vm:entry-point')
  static Future<void> signal16() async {
    debugPrint('sig 16');

    await notifySignal(16, SIG_16);
  }

  @pragma('vm:entry-point')
  static Future<void> signal17() async {
    debugPrint('sig 17');

    await notifySignal(17, SIG_17);
  }

  @pragma('vm:entry-point')
  static Future<void> signal18() async {
    debugPrint('sig 18');

    await notifySignal(18, SIG_18);
  }

  @pragma('vm:entry-point')
  static Future<void> signal19() async {
    debugPrint('sig 19');

    await notifySignal(19, SIG_19);
  }

  @pragma('vm:entry-point')
  static Future<void> signal20() async {
    debugPrint('sig 20');

    await notifySignal(20, SIG_20);
  }


  @pragma('vm:entry-point')
  static Future<void> signalPreTimerEnd() async {
    debugPrint('sig pre-timer end');

    final runMode = await getRunMode(PreferenceService());
    var repetition = await getRunRepetition(PreferenceService());

    _loadLocalizations().then((l10n) {

      final repeatNote = _getRunNote(runMode, repetition??0, l10n);

      SignalService.makeSignalPattern(START,
        neverSignalTwice: true,
      );

      notify(0, null, l10n.timerStarted + repeatNote,
          fixed: true, showBreakInfo: false, showProgress: true, l10n: l10n);
    });


    //read this from prefs
    Set<int> selectedSlices = HashSet.from(await getProgressPath(PreferenceService()));
    final duration = await getDuration(PreferenceService());
    final startedAt = DateTime.now();
    final direction = await getRunDirection(PreferenceService());

    setStartedAt(PreferenceService(), startedAt);

    await AndroidAlarmManager.initialize();
    scheduleSliceNotifications(
      selectedSlices,
      selectedSlices.length,
      direction!,
      startedAt,
      duration!,
      runMode!,
      repetition!,
    );
  }


  @pragma('vm:entry-point')
  static Future<void> signalEndWithRepetition() async {
    debugPrint('sig end and repeat');

    final runMode = await getRunMode(PreferenceService());
    var repetition = await getRunRepetition(PreferenceService());

    _loadLocalizations().then((l10n) {

      final repeatNote = _getRunNote(runMode, (repetition??0)+1, l10n);

      notify(100, SIG_END, l10n.timerFinishedButRepeating + repeatNote,
          fixed: true, showBreakInfo: false, showProgress: true, l10n: l10n);
    });


    //read this from prefs
    Set<int> selectedSlices = HashSet.from(await getProgressPath(PreferenceService()));
    final duration = await getDuration(PreferenceService());
    final latestStartedAt = await getStartedAt(PreferenceService());
    final direction = await getRunDirection(PreferenceService());


    debugPrint("reschedule: $selectedSlices");
    debugPrint("reschedule: $duration");
    debugPrint("reschedule: $latestStartedAt");
    debugPrint("reschedule: $direction");
    debugPrint("reschedule: $runMode");
    debugPrint("reschedule: $repetition");

    if (duration != null && latestStartedAt != null && direction != null && runMode != null && repetition != null
          && willBeRepeating(runMode, repetition)) {
      repetition++;

      final nextStartedAt = latestStartedAt.add(duration);

      setStartedAt(PreferenceService(), nextStartedAt);
      setRunRepetition(PreferenceService(), repetition);

      await AndroidAlarmManager.initialize();
      scheduleSliceNotifications(
        selectedSlices,
        selectedSlices.length,
        direction,
        nextStartedAt,
        duration,
        runMode,
        repetition,
      );

    }
  }


  @pragma('vm:entry-point')
  static Future<void> signalEnd() async {
    debugPrint('sig end');

    usesHardenedAudio().then((value) {
      if (value == true) FlutterForegroundTask.stopService();
    });

    final l10n = await _loadLocalizations();

    final runMode = await getRunMode(PreferenceService());
    final repetition = await getRunRepetition(PreferenceService());
    final repeatNote = _getRunNote(runMode, repetition??0, l10n);

    await notify(100, SIG_END, l10n.timerFinished + repeatNote,
        showBreakInfo: true, showProgress: true, isFinished: true, l10n: l10n);

  }

  static String _getRunNote(RunMode? runMode, int repetition, AppLocalizations l10n) {
    var repeatNote = '';
    if (runMode == RunMode.REPEAT_ONCE) {
      repeatNote = ' (${l10n.xBreaksLeftAndRunCountRepeatOnce(repetition+1)})';
    }
    else if (runMode == RunMode.REPEAT_FOREVER) {
      repeatNote = ' (${l10n.xBreaksLeftAndRunCountRepeatForever(repetition+1)})';
    }
    return repeatNote;
  }

  static Function _signalFunction(int signal, int signalCount, Direction direction) {
    int s = signal;
    if (direction == Direction.DESC) {
      s = signalCount + 1 - signal;
    }
    debugPrint('signal=$signal s=$s');
    switch (s) {
      case 1: return signal1;
      case 2: return signal2;
      case 3: return signal3;
      case 4: return signal4;
      case 5: return signal5;
      case 6: return signal6;
      case 7: return signal7;
      case 8: return signal8;
      case 9: return signal9;
      case 10: return signal10;
      case 11: return signal11;
      case 12: return signal12;
      case 13: return signal13;
      case 14: return signal14;
      case 15: return signal15;
      case 16: return signal16;
      case 17: return signal17;
      case 18: return signal18;
      case 19: return signal19;
      case 20: return signal20;
    }
    throw Exception('unknown signal $signal');
  }


  static Future<void> notifySignal(int signal, String? signalPattern) async {
    final prefService = PreferenceService();
    final breaksCount = await getBreaksCount(prefService);
    final l10n = await _loadLocalizations();

    final signalAsString = _breakNumberToString(signal);
    await notify(signal, signalPattern, l10n.breakReached(breaksCount?.toString() ?? '?', signalAsString),
        showProgress: true, showBreakInfo: true, fixed: true, l10n: l10n);
  }

  static String _breakNumberToString(int signal) => signal <= 10 ? signal.toString() : '10+${signal-10} ($signal)';

  static Future<AppLocalizations> _loadLocalizations() async {
    final localeParts = Platform.localeName.split('_');
    final locale = Locale(localeParts.first);
    if (AppLocalizations.delegate.isSupported(locale)) {
      return AppLocalizations.delegate.load(locale);
    }
    return AppLocalizations.delegate.load(const Locale('en'));
  }

  static Future<void> notify(int id, String? signalPattern, String msg, {
    PreferenceService? preferenceService, 
    LocalNotificationService? notificationService,
    bool showProgress = false, 
    bool showBreakInfo = false, 
    bool showStartInfo = false,
    bool fixed = false,
    bool isFinished = false,
    required AppLocalizations l10n
  }) async {
    if (await usesHardenedAudio()) {
      if (await FlutterForegroundTask.isRunningService) {
        FlutterForegroundTask.restartService();
      }
      else {
        FlutterForegroundTask.startService(
            serviceId: 110011,
            serviceTypes: [
              ForegroundServiceTypes.mediaPlayback,
            ],
            notificationTitle: APP_NAME,
            notificationText: 'Tap to return to the app',
            notificationIcon: NotificationIcon(
              metaDataName: 'de.jepfa.bdt.LAUNCHER',
              backgroundColor: ColorService()
                  .getCurrentScheme()
                  .button,
            ),
        );
      }
    }
    _showNotification(id, msg,
        showProgress: showProgress,
        showBreakInfo: showBreakInfo,
        showStartInfo: showStartInfo,
        fixed: fixed,
        isFinished: isFinished,
        l10n: l10n);

    if (id > 0 && id < 100) { // only real notifications, not start or end ones
      PreferenceService().setInt(
          PrefDef(
              PreferenceService.STATE_PASSED_BREAKS_PREFIX.key + (id-1).toString(), // -1 because selectedSlices is indexed by 0
              null), DateTime.now().millisecondsSinceEpoch);
    }

    if (signalPattern != null) await SignalService.makeSignalPattern(signalPattern);

  }

  static Future<void> _showNotification(int id, String msg, {
    PreferenceService? preferenceService,
    LocalNotificationService? notificationService,
    required bool showProgress,
    required bool showBreakInfo,
    required bool showStartInfo,
    required bool fixed,
    required bool isFinished,
    required AppLocalizations l10n
  }) async {

    final prefService = preferenceService ?? PreferenceService();
    if (await mayNotify(prefService) != true) {
      debugPrint('notification disabled');
      return;
    }
    final _notificationService = notificationService ?? LocalNotificationService();
    if (notificationService != null) {
      await _notificationService.init();
    }
    _notificationService.cancelAllNotifications();
    var message = msg;
    int? progress = null;
    final now = DateTime.now();
    if (showBreakInfo) {
      progress = await getProgress(prefService, id - 1, isFinished);
      final startedAt = await getStartedAt(prefService);
      if (startedAt != null) {
        final duration = startedAt.difference(now).abs(); //TODO add up all runs
        message = '$msg ' + l10n.afterDuration(formatDuration(duration));
      }
    }
    else if (showStartInfo) {
      final breaksCount = await getBreaksCount(prefService);
      message = '$msg ' + l10n.withBreaks(breaksCount?.toString() ?? '?');
    }

    _notificationService.showNotification('', id, APP_NAME_SHORT, message, CHANNEL_ID_BDT_SIGNALS,
        l10n.notificationChannelNameForBreaks, l10n.notificationChannelDescriptionForBreaks,
        showProgress, fixed, progress, '', ColorService().getCurrentScheme().button);
  }

  @override
  void initState() {
    super.initState();


    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final l10n = AppLocalizations.of(context)!;

      if (await usesHardenedAudio()) {
        FlutterForegroundTask.init(
          androidNotificationOptions: AndroidNotificationOptions(
            channelId: CHANNEL_ID_BDT_FGS,
            channelName: l10n.notificationChannelNameForAppInBackground,
            channelDescription: l10n.notificationChannelDescriptionForAppInBackground,
            onlyAlertOnce: true,
          ),
          iosNotificationOptions: const IOSNotificationOptions(
            showNotification: false,
            playSound: false,
          ),
          foregroundTaskOptions: ForegroundTaskOptions(
            eventAction: ForegroundTaskEventAction.nothing(),
          ),
        );
      }
    });


    _time = _deriveTime();
    _notificationService.init();

    _updateBreakOrder();
    _updateWakeLock();

    getVolume(_preferenceService).then((value) {
      setState(() => _volume = value);
    });
    SoundMode.ringerModeStatus.then((value) => _ringerStatus = value);

    _preferenceService.getInt(PreferenceService.PREF_TIMER_PROGRESS_PRESENTATION).then((value) {
      if (value != null) {
        _relativeProgressPresentation = RelativeProgressPresentation.values.elementAt(value);
      }
    });
    _preferenceService.getInt(PreferenceService.PREF_CLOCK_PROGRESS_PRESENTATION).then((value) {
      if (value != null) {
        _absoluteProgressPresentation = AbsoluteProgressPresentation.values.elementAt(value);
      }
    });

    Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (mounted) {
        setState(() {
          SoundMode.ringerModeStatus.then((value) => _ringerStatus = value);
        });
      }
    });

    _circleAnimationController =
        AnimationController(duration: const Duration(seconds: 1), vsync: this);
    Tween<double>(begin: 0, end: 1).animate(_circleAnimationController)
      ..addListener(() {
        setState(() {
          final circleAnimationCurrentValue = _circleAnimationController.value;
          if (_circleAnimationLastValue > circleAnimationCurrentValue) {
            _circleAnimationDirection = !_circleAnimationDirection;
          }
          _circleAnimationLastValue = circleAnimationCurrentValue;
        });
      });

    getRunState(_preferenceService).then((persistedState) {
      if (persistedState != null) {
        Map<String, dynamic> stateAsJson = jsonDecode(persistedState);
        debugPrint('!!!!!!FOUND persisted state: $stateAsJson');
        final lastBoot = DateTime.now().subtract(SystemClock.elapsedRealtime());
        var startedAtFromJson = stateAsJson['startedAt'];
        var preStartedAtFromJson = stateAsJson['preStartedAt'];

        if (startedAtFromJson != null || preStartedAtFromJson != null) {  // timer is running
          final persistedStateFrom = startedAtFromJson != null
              ? DateTime.fromMillisecondsSinceEpoch(startedAtFromJson)
              : DateTime.fromMillisecondsSinceEpoch(preStartedAtFromJson);
          debugPrint('last boot was $lastBoot, persisted state is from $persistedStateFrom');
          if (lastBoot.isBefore(persistedStateFrom)) {
            debugPrint('State is from this session, using it');
            _setStateFromJson(stateAsJson);
            _startTimer(initAnimation: false); // animation was restored by state
            if (_isPaused()) {
              _circleAnimationController.stop();
            }

            int? preSelectedBreakDownId = stateAsJson['selectedBreakDown'];
            _loadBreakDowns(focusPinned: false, preSelectedBreakDownId: preSelectedBreakDownId);
          }
          else {
            debugPrint('State is outdated, deleting it');
            setRunState(_preferenceService, null);
            int? preSelectedBreakDownId = stateAsJson['selectedBreakDown'];
            _loadBreakDowns(focusPinned: true, preSelectedBreakDownId: preSelectedBreakDownId);
          }
        }
        else {  // no timer running
          _preferenceService.getBool(PreferenceService.PREF_CLEAR_STATE_ON_STARTUP).then((startWithoutStateRecovery) async {
            if (startWithoutStateRecovery == true) {
              final useClockMode = await _preferenceService.getBool(PreferenceService.PREF_CLOCK_MODE_AS_DEFAULT);
              if (useClockMode == true) {
                _timerMode = TimerMode.ABSOLUTE;
              }
              _loadBreakDowns(focusPinned: true);
            }
            else {
              debugPrint('Recover last session');
              _setStateFromJson(stateAsJson);
              int? preSelectedBreakDownId = stateAsJson['selectedBreakDown'];
              _loadBreakDowns(focusPinned: false,
                  preSelectedBreakDownId: preSelectedBreakDownId);
            }
          });
        }
      }
    });


    usesExactAlarmPermission().then((usesExactAlarmPermission) async {

      final exemptFromBatteryOptimization = await BatteryOptimizationPermission.isIgnoringBatteryOptimizations();

      debugPrint('usesExactAlarmPermission=$usesExactAlarmPermission exemptFromBatteryOptimization=$exemptFromBatteryOptimization');

      if (usesExactAlarmPermission) {

        Permission.scheduleExactAlarm.status.then((status) async {
          if (status.isGranted) {
            if (!exemptFromBatteryOptimization) {
              _requireBatteryOptimizationExempt();
            }
          }
          else {
            final status = await Permission.scheduleExactAlarm.request();
            if (status.isGranted) {
              if (!exemptFromBatteryOptimization) {
                if (!exemptFromBatteryOptimization) {
                  _requireBatteryOptimizationExempt();
                }
              }
            }
          }
        });
      }
      else {
        _preferenceService.getBool(PreferenceService.DATA_BATTERY_SAVING_RESTRICTIONS_HINT_DISMISSED)
            .then((dismissed) async {
          if (dismissed != true) {

            if (!exemptFromBatteryOptimization) {
              if (!exemptFromBatteryOptimization) {
                _requireBatteryOptimizationExempt();
              }
            }

          }
        });
      }
    });


  }

  void _requireBatteryOptimizationExempt() {
    _preferenceService.getBool(PreferenceService.DATA_BATTERY_SAVING_RESTRICTIONS_HINT_DISMISSED)
        .then((dismissed) {
      if (dismissed != true) {
        BatteryOptimizationPermission.ensureBatteryWhitelist();
      }
    });
  }

  void _askForNotification() {
    final l10n = AppLocalizations.of(context)!;

    mayNotify(_preferenceService).then((allowedToNotify) {
      if (allowedToNotify) {
        Permission.notification.request().then((status) {
          debugPrint("notification permission = $status");
          if (status != PermissionStatus.granted) {
            toastInfo(context, l10n.errorNoPermissionForNotifications);
          }
        });
      }
    });
  }

  void _loadBreakDowns({required bool focusPinned, int? preSelectedBreakDownId = null}) {
    BreakDownService().getAllBreakDowns(
        userPresetsOnTop: _preferenceService.userPresetsOnTop,
        hidePredefinedPresets:  _preferenceService.hidePredefinedPresets,
    )
        .then((value) {
          setState(() {
            _loadedBreakDowns = value;
            if (preSelectedBreakDownId != null) {
              _selectedBreakDown = value.firstWhere((b) => b.id == preSelectedBreakDownId);
            }

            if (focusPinned) {
              getPinnedBreakDown(_preferenceService).then((pinnedId) {
                _pinnedBreakDownId = pinnedId;
                if (pinnedId != null) {
                  final candidates = value.where((e) => e.id == pinnedId);
                  if (candidates.isNotEmpty) {
                    _updateSelectedSlices(candidates.first);
                  }
                }
              });
            }
            else if ( _preferenceService.hidePredefinedPresets && (_selectedBreakDown?.isPredefined()??false)) {
              // currentSelection is hidden
              _updateSelectedSlices(null);
            }
          });
        });
  }

  Future<void> _updateBreakOrder() async {
    final isDescending = await _preferenceService.getBool(PreferenceService.PREF_BREAK_ORDER_DESCENDING);

    if (isDescending == true) {
      _direction = Direction.DESC;
    }
    else {
      _direction = Direction.ASC;
    }
  }

  Future<void> _updateWakeLock() async {
    final hasWakeLock = await _preferenceService.getBool(PreferenceService.PREF_WAKE_LOCK);

    if (hasWakeLock == true) {
      WakelockPlus.enable();
    }
    else {
      WakelockPlus.disable();
    }

  }

  _startTimer({required bool initAnimation}) {
    _startSpinner(initAnimation);
    bool tick = false;
    _runTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (_isCurrentRunOver()) {
        if (willBeRepeating(_runMode, _repetition)) {
          _repetition++;

          _startedAt = _startedAt!.add(_duration);
          _originStartedAt = _startedAt;
          _time = _time.add(_duration);
          _pastBreaks.clear();
          PreferenceService().removeAll(PreferenceService.STATE_PASSED_BREAKS_PREFIX.key);
          _persistState();
        }
        else {
          timer.cancel();
        }
      }
      else if (_isPaused()) {
        tick = !tick;
        // if paused, it should extend the _startedAt and _time, so _duration keeps the same
        _adjustTimeAccordingToPaused(tick); // to not write every 500ms, but 1s
      }
      if (mounted) {
        _updateRunning();
        //debugPrint('.. timer refresh #${_runTimer?.tick} ..');
      }
    });
  }

  void _adjustTimeAccordingToPaused(bool saveState) {
    if (_pausedAfterStart != null) {
      final pausedSince = DateTime.now().subtract(_pausedAfterStart!);
      _startedAt = pausedSince;
      _time = pausedSince.add(_duration);
      if (saveState) setStartedAt(_preferenceService, _startedAt);
    }
  }

  void _updateRunning() {
    // start wheel if pretimer is over
    if (_preFinishedAt != null && _preStartedAt != null && _startedAt == null && !_preFinishedAt!.isAfter(DateTime.now())) {
      _startedAt = DateTime.now();
      _originStartedAt = _startedAt;
    }

    final delta = _getDelta();
    if (delta != null) {
      final ratio = delta.inSeconds / _duration.inSeconds;
      //debugPrint('delta=$delta, ratio = $ratio');
      setState(() {
        _passedIndex = (MAX_SLICE * ratio).floor() + 1;

        if (_selectedSlices.contains(_passedIndex)) {
          if (_pastBreaks[_passedIndex] == null) {
            // set current break when it happens
            _pastBreaks[_passedIndex] = DateTime.now();
          }
        }

        // update all
      });


    }
  }

  bool _isAllRunsOver() {
    if (_isRunning() && willBeRepeating(_runMode, _repetition)) {
      // in case of repeating and not stopped runs nothing is over
      return false;
    }
    return _isCurrentRunOver();
  }

  bool _isCurrentRunOver() {
    final now = DateTime.now();
    return _startedAt?.add(_duration).isBefore(now) ?? false;
  }

  DateTime? _getFinalTime() => _startedAt?.add(_duration);

  Duration? _getDelta() {
    final now = DateTime.now();
    return _startedAt?.difference(now).abs();
  }

  Duration? _getRemaining() {
    final finalTime = _getFinalTime();
    final now = DateTime.now();
    if (finalTime == null) {
      return null;
    }
    return Duration(seconds: finalTime.difference(now).abs().inSeconds + 1);
  }

  String? _getProgressPath() {
    if (_isRunning()) {
      return _selectedSortedSlices().join(',');
    }
    else {
      return null;
    }
  }

  _stopTimer() {
    _runTimer?.cancel();

    usesHardenedAudio().then((value) {
      if (value == true) FlutterForegroundTask.stopService();
    });

    setState(() {
      _startedAt = null;
      _preStartedAt = null;
      _originStartedAt = null;
      _repetition = 0;
      _passedIndex = -1;
      _pausedAfterStart = null;
      _preFinishedAt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final visitTextParts = l10n.visitAppHomePage('<<<URL>>>').split('<<<URL>>>');

    final mediaHeight = MediaQuery.of(context).size.height;
    final placeBehindFloatingButton = (mediaHeight / 16);


    return FGBGNotifier(
      onEvent: (event) {
        if (event == FGBGType.background) {
          debugPrint('App goes background');
          _persistState();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isLandscape(context) ? APP_NAME : APP_NAME_SHORT),
          elevation: 0,
          actions: [
            IconButton(
                onPressed: () async {
                  final signalTexts = await Future.wait(
                      new List<int>.generate(MAX_BREAKS, (i) => i + 1).map((i) => _getSignalStringForNumber(i)));
                  final finalSignalText = await _getSignalStringForNumber(100);

                  showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        List<Widget> rows = new List<int>.generate(MAX_BREAKS, (i) => i + 1)
                        .map((i) {

                          return GestureDetector(
                              onTap: () {
                                SignalService.makeSignalPattern(_getSignalForNumber(i),
                                    volume: _volume,
                                    neverSignalTwice: true,
                                    preferenceService: _preferenceService);
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
                                    child: _getIconForNumber(i, MAX_BREAKS, forceAsc: true)!,
                                  ),
                                  Text('${l10n.breakName} ${_breakNumberToString(i)}: ',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  Text(signalTexts.elementAt(i-1), style: const TextStyle(fontSize: 10),),
                                ]),
                            );
                            })
                              .toList();

                          rows.add(GestureDetector(
                            onTap: () {
                              SignalService.makeSignalPattern(_getSignalForNumber(100),
                                  volume: _volume,
                                  neverSignalTwice: true,
                                  preferenceService: _preferenceService);
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16),
                                  child: Text(''),
                                ),
                                Text('${l10n.timerFinished}: ',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                Text(finalSignalText, style: const TextStyle(fontSize: 10),),
                              ]),
                          )
                        );

                        rows.add(GestureDetector(
                          child: const Row(
                              children: [Text('')])));

                        rows.add(GestureDetector(
                          child: Row(
                            children: [
                              InkWell(
                                  child: Text.rich(
                                    TextSpan(
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
                                      text: '${visitTextParts.firstOrNull} ',
                                      children: <TextSpan>[
                                        TextSpan(text: HOMEPAGE, style: const TextStyle(decoration: TextDecoration.underline)),
                                        TextSpan(text: ' ${visitTextParts.lastOrNull}'),
                                      ],
                                    ),
                                  ),
                                  onTap: () {
                                    launchUrlString(HOMEPAGE_SCHEME + HOMEPAGE, mode: LaunchMode.externalApplication);
                                  }),
                            ],
                          ),
                        ));

                        return AlertDialog(
                          insetPadding: EdgeInsets.zero,
                          contentPadding: const EdgeInsets.all(16),
                          title: Column(
                            children: [
                              Text(l10n.help),
                              const Text(''),
                              Text(l10n.appSummary,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal)),
                              const Text(''),
                              Text(l10n.appExplanation,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal)),
                            ],
                          ),
                          content: Builder(
                            builder: (context) {
                              var height = MediaQuery.of(context).size.height;
                              var width = MediaQuery.of(context).size.width;

                              return Container(
                                height: height - 100,
                                width: width - 4,
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: rows,
                                  ),
                                ),
                              );
                            },
                          ),
                          actions: [
                            TextButton(
                              child: Text(l10n.close),
                              onPressed:  () {
                                Navigator.pop(context);
                              },
                            )
                          ],
                        );
                      }
                  );
                },
                icon: const Icon(Icons.help_outline)),
            IconButton(
                onPressed: () async {
                  _ringerStatus = await SoundMode.ringerModeStatus;
                  setState((){});
                  if (_isDeviceMuted()) {
                    toastInfo(context, l10n.errorDeviceMuted);
                    return;
                  }

                  final volume = await showVolumeSliderDialog(context,
                    initialSelection: _volume.toDouble(),
                    onChangedEnd: (value) async {
                      await SignalService.setSignalVolume(value.round(), _isDeviceMuted());
                      await SignalService.makeSignal(const Duration(milliseconds: 50));
                    }
                  );
                  if (volume != null) {
                    setState(() {
                      _volume = volume.round();
                      debugPrint('Volume = $_volume');
                      setVolume(_preferenceService, _volume);
                    }); // update
                  }
                  SignalService.setSignalVolume(_volume, _isDeviceMuted());
                },
                icon: _isDeviceMuted() ? const Icon(Icons.volume_off) : createVolumeIcon(_volume)),
            IconButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => SettingsScreen()))
                      .then((value) async {
                        _loadBreakDowns(focusPinned: false);
                        _updateWakeLock();
                        await _updateBreakOrder();
                        setState(() {});
                      });
                },
                icon: const Icon(Icons.settings)),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {

            if (isLandscape(context)) {

              final leftContent = _buildWheelWithSatelliteIcons(
                  context, l10n, true, constraints);

              final rightContent = Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(5, 0, 15, 0),
                      child: _buildPresetSelector(context),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(0, getTimerModeHeight(), 0, 0),
                      child: _buildTimerModeControl(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: _createStatsLine(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: _buildStartStopButton(context),
                    )
                    // behind the Floating Button
                  ]);

              return SafeArea(
                child: Row(
                  children: [
                    Expanded(
                        flex: 55,
                        child: leftContent),
                    Expanded(
                        flex: 45,
                        child: rightContent),
                  ],
                ),
              );
            }
            else {

              final content = Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(5, 0, 5, 0),
                    child: _buildPresetSelector(context),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(0, getTimerModeHeight(), 0, 0),
                    child: _buildTimerModeControl(),
                  ),

                  _buildWheelWithSatelliteIcons(context, l10n, false, constraints),

                  Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32.0),
                        child: _createStatsLine(),
                      )),
                  SizedBox(height: 120 + placeBehindFloatingButton)
                  // behind the Floating Button
                ],
              );
              return Center(child: content);
            }
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: (isLandscape(context)) ? null: Padding(
          padding: EdgeInsets.all(mediaHeight > 750 ? 32 : 8),
          child: _buildStartStopButton(context),
        ),
      ),
    );
  }

  Widget _buildStartStopButton(BuildContext context) {
    return _isRunning() && !_isAllRunsOver()
          ? _createPauseAndSwipeToStopButton(context)
          : _createStartButton(context);
  }

  Row _buildPresetSelector(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
            child: IconButton(
              onPressed: () => _moveBreakDownSelectionToNext(),
              color: _isRunning() ||
                  _isBreakDownSelectionAtStart() ? Colors
                  .grey[700] : ColorService()
                  .getCurrentScheme()
                  .button,
              icon: const Icon(Icons.arrow_back_ios),
            )),
        Expanded(
          flex: 9,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              // Swiping in left direction.
              if (details.velocity.pixelsPerSecond.dx < 0) {
                _moveBreakDownSelectionToPrevious();
              }

              // Swiping in right direction.
              if (details.velocity.pixelsPerSecond.dx > 0) {
                _moveBreakDownSelectionToNext();
              }
            },
            child: _buildBreakDownDropdown(context),
          ),
        ),
        Flexible(child: IconButton(
          color: _isRunning() || _isBreakDownSelectionAtEnd()
              ? Colors.grey[700]
              : ColorService()
              .getCurrentScheme()
              .button,
          onPressed: () => _moveBreakDownSelectionToPrevious(),
          icon: const Icon(Icons.arrow_forward_ios),
        )),
      ],
    );
  }

  Widget _buildWheelWithSatelliteIcons(BuildContext context, AppLocalizations l10n, bool isLandscape, BoxConstraints constraints) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: _switchTimerMode,
      child: AspectRatio(
        aspectRatio: isLandscape ? 1 : 0.97,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                PieChart(
                  PieChartData(
                      pieTouchData: PieTouchData(
                          touchCallback: (FlTouchEvent event, pieTouchResponse) {

                            if (_isRunning()) {
                              return;
                            }
                            if (event is FlTapUpEvent
                                || event is FlPointerExitEvent
                                || event is FlPanEndEvent
                                || event is FlPanCancelEvent
                                || event is FlTapCancelEvent
                            ) {
                              setState(() {
                                _touchedIndex = -1;
                                _draggingIndex = -1;
                                _draggingStartIndex = -1;
                              });
                            }
                            else if (event is FlTapDownEvent) {
                              setState(() {
                                if (pieTouchResponse == null ||
                                    pieTouchResponse.touchedSection == null) {
                                  _touchedIndex = -1;
                                  return;
                                }
                                _touchedIndex =
                                    getSliceIndexFromTouchResponse(pieTouchResponse);
                                debugPrint('_touchedIndex=$_touchedIndex');
                                if (_touchedIndex > 0) {
                                  if (_selectedSlices.contains(
                                      _touchedIndex)) {
                                    _selectedSlices.remove(_touchedIndex);
                                    _persistState();
                                  }
                                  else {
                                    if (_selectedSlices.length < MAX_BREAKS) {
                                      _selectedSlices.add(_touchedIndex);
                                      _persistState();
                                    }
                                    else {
                                      toastError(context,
                                          l10n.errorMaxBreaksReached(MAX_BREAKS));
                                    }
                                  }
                                }
                                debugPrint('_selected=$_selectedSlices');
                              });
                            }
                            else if (event is FlLongPressStart) {
                              if (pieTouchResponse != null &&
                                  pieTouchResponse.touchedSection != null) {
                                debugPrint("drag start ${pieTouchResponse.touchedSection?.touchedSectionIndex}");

                                if (_selectedSlices.length >= MAX_BREAKS) {
                                  toastError(context,
                                      l10n.errorMaxBreaksReached(MAX_BREAKS));
                                }

                                var sliceIndex = getSliceIndexFromTouchResponse(pieTouchResponse);
                                setState(() {
                                  _draggingStartIndex = sliceIndex;
                                  _draggingIndex = _draggingStartIndex;
                                });
                              }
                            }
                            else if (event is FlLongPressMoveUpdate) {
                              if (pieTouchResponse != null &&
                                  pieTouchResponse.touchedSection != null) {
                                debugPrint("drag touch ${pieTouchResponse.touchedSection?.touchedSectionIndex}");

                                if (_draggingStartIndex != -1) {
                                  setState(() {
                                    _draggingIndex =
                                        getSliceIndexFromTouchResponse(
                                            pieTouchResponse);
                                  });
                                }
                              }
                            }
                            else if (event is FlLongPressEnd) {
                              if (pieTouchResponse != null &&
                                  pieTouchResponse.touchedSection != null) {
                                debugPrint("drag end ${pieTouchResponse.touchedSection?.touchedSectionIndex}");

                                setState(() {
                                  if (_draggingStartIndex != -1) {
                                    _selectedSlices.remove(_draggingStartIndex);
                                    if (_draggingIndex > 0 && _selectedSlices.length < MAX_BREAKS) {
                                      _selectedSlices.add(_draggingIndex);
                                    }
                                    _persistState();
                                  }
                                  _draggingIndex = -1;
                                  _draggingStartIndex = -1;
                                  _touchedIndex = -1;
                                });
                              }
                            }
                          }),
                      borderData: FlBorderData(
                          show: false
                      ),
                      sectionsSpace: 1,
                      centerSpaceRadius:CENTER_RADIUS,
                      sections: _createSections(isLandscape, constraints),
                      startDegreeOffset: 270 + 2.5
                  ),
                  swapAnimationDuration: const Duration(milliseconds: 75),
                ),
                Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    child: SizedBox(
                        width: CENTER_RADIUS * 1.8,
                        height: CENTER_RADIUS * 1.8,
                        child: Center(child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_preferenceService.showSpinner && (_isRunning() && !_isAllRunsOver()))
                              Center(
                                child: SizedBox.expand(
                                  child: CircularProgressIndicator(
                                      strokeWidth: _isPreRunning()
                                          ? (_circleAnimationDirection ? 0.75 : 1.5)
                                          : 1,
                                      strokeCap: StrokeCap.round,
                                      color: _circleAnimationDirection && !_isPreRunning() ? ColorService().getCurrentScheme().background : ColorService().getCurrentScheme().button,
                                      backgroundColor: _circleAnimationDirection && !_isPreRunning() ? ColorService().getCurrentScheme().button : ColorService().getCurrentScheme().background,
                                      value: _isPreRunning()
                                          ? 1 - _calcPreRunningRatio()
                                          : _circleAnimationController.value,

                                  ),
                                ),
                              ),
                            Center(child: _createCycleWidget()),
                          ],)
                        )),
                    onTap: () {
                      if (_isRunning()) {
                        setState(() {
                          if (_timerMode == TimerMode.RELATIVE) {
                            final index = _relativeProgressPresentation.index + 1;
                            _relativeProgressPresentation =
                                RelativeProgressPresentation.values.elementAt(index % RelativeProgressPresentation.values.length);
                            _preferenceService.setInt(PreferenceService.PREF_TIMER_PROGRESS_PRESENTATION, _relativeProgressPresentation.index);
                          }
                          else if (_timerMode == TimerMode.ABSOLUTE) {
                            final index = _absoluteProgressPresentation.index + 1;
                            _absoluteProgressPresentation =
                                AbsoluteProgressPresentation.values.elementAt(index % AbsoluteProgressPresentation.values.length);
                            _preferenceService.setInt(PreferenceService.PREF_CLOCK_PROGRESS_PRESENTATION, _absoluteProgressPresentation.index);
                          }
                        });
                      }
                      else {
                        if (_timerMode == TimerMode.RELATIVE) {
                          _changeDuration(context);
                        }
                        else if (_timerMode == TimerMode.ABSOLUTE) {
                          _changeTime(context);
                        }
                      }
                    },
                  ),
                ),
                Visibility(
                  visible: _selectedBreakDown != null,
                  child: Positioned(
                    top: 17,
                    left: 17,
                    child: IconButton(
                      color: _isRunning()  ? Colors.grey[700] : ColorService().getCurrentScheme().button,
                      onPressed: () {
                        if (_isRunning()) {
                          //toastError(context, _stopRunningMessage());
                          return;
                        }
                        if (_selectedBreakDown != null) {
                          setState(() {
                            if (_isPinnedBreakDown()) {
                              _pinnedBreakDownId = null;
                              toastInfo(context, l10n.breakPresetUnpinned(_selectedBreakDown?.getPresetName(context)??'?'));
                            }
                            else {
                              _pinnedBreakDownId = _selectedBreakDown?.id;
                              toastInfo(context, l10n.breakPresetPinned(_selectedBreakDown?.getPresetName(context)??'?'));
                            }
                            setPinnedBreakDown(_preferenceService, _pinnedBreakDownId);
                          });
                        }
                      },
                      icon: _isPinnedBreakDown()
                          ? const Icon(Icons.push_pin)
                          : const Icon(Icons.push_pin_outlined),
                    ),
                  ),
                ),
                Visibility(
                  visible: _canSaveUserPreset() || _canDeleteUserPreset(),
                  child: Positioned(
                      bottom: 17,
                      left: 17,
                      child: IconButton(
                        color: _isRunning()  ? Colors.grey[700] : ColorService().getCurrentScheme().button,
                        onPressed: () {
                          if (_isRunning()) {
                            //toastError(context, _stopRunningMessage());
                            return;
                          }
                          if (_canDeleteUserPreset()) {
                            final breakDownName = _selectedBreakDown?.getPresetName(context)??'?';
                            showConfirmationDialog(context, l10n.removePresetTitle, l10n.removePresetMessage(breakDownName),
                                okPressed: () {
                                  if (_selectedBreakDown != null) {
                                    BreakDownService().deleteBreakDown(_selectedBreakDown!);
                                    if (_isPinnedBreakDown()) {
                                      _pinnedBreakDownId = null;
                                      setPinnedBreakDown(
                                          _preferenceService, _pinnedBreakDownId);
                                    }

                                    _updateSelectedBreakDown(null); // this not in setState
                                    _selectedSlices.clear();
                                    _loadBreakDowns(focusPinned: true);
                                  }
                                  Navigator.pop(context);
                                  toastInfo(context, l10n.removePresetDone(breakDownName));
                                },
                                cancelPressed: () {
                                  Navigator.pop(context);
                                });
                          }
                          else {
                            var newName = _selectedBreakDown?.name;
                            var isPredefined = _selectedBreakDown?.isPredefined() == true;
                            if (isPredefined) {
                              newName = newName != null ? newName + ' (modified)' : null;
                            }
                            final isTimerModeDuration = _timerMode == TimerMode.RELATIVE;
                            final isSwitched = ValueNotifier(
                                _selectedBreakDown?.duration != null || _selectedBreakDown?.time != null);
                            showInputWithSwitchDialog(context,
                                l10n.savePresetTitle, l10n.savePresetMessage,
                                initText: newName,
                                hintText: l10n.savePresetHint,
                                switchText: isTimerModeDuration
                                    ? '${l10n.savePresetIncludeDuration}\n(${formatDuration(_duration)})'
                                    : '${l10n.savePresetIncludeTime}\n(${formatTimeOfDay(context, TimeOfDay.fromDateTime(_time))})',
                                isSwitched: isSwitched,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return l10n.errorSavePresetNameMissing;
                                  }
                                  return null;
                                },
                                cancelPressed: () => Navigator.pop(context),
                                okPressed: (input) async {

                                  final id = isPredefined ? null : _selectedBreakDown?.id;
                                  var newName = input.trim();
                                  final allBreakDowns = await BreakDownService().getAllBreakDowns();
                                  final foundWithSameName = allBreakDowns
                                      .where((e) => e.name == newName && e.id != id)
                                      .isNotEmpty;
                                  if (foundWithSameName) {
                                    Navigator.pop(context);
                                    toastError(context, l10n.errorSavePresetNameInUse);
                                    return;
                                  }

                                  final saveCurrentDuration = isSwitched.value && isTimerModeDuration;
                                  final saveCurrentTime = isSwitched.value && !isTimerModeDuration;

                                  BreakDown newBreakDown;
                                  if (saveCurrentDuration) {
                                    newBreakDown = BreakDown.withDuration(id??0, newName, Set.of(_selectedSlices), _duration);
                                  }
                                  else if (saveCurrentTime) {
                                    newBreakDown = BreakDown.withTime(id??0, newName, Set.of(_selectedSlices), TimeOfDay.fromDateTime(_time));
                                  }
                                  else {
                                    newBreakDown = BreakDown(id??0, newName, Set.of(_selectedSlices));
                                  }
                                  BreakDownService().saveBreakDown(newBreakDown).then((savedBreakDown) {
                                    _updateSelectedBreakDown(savedBreakDown); // this not in setState
                                    _loadBreakDowns(focusPinned: false); // here setState is called

                                    toastInfo(context, l10n.savePresetDone(newName));
                                  });

                                  Navigator.pop(context);
                                });
                          }
                        },
                        icon: _canDeleteUserPreset()
                            ? const Icon(Icons.delete_forever)
                            : const Icon(Icons.save),
                      )),
                ),
                Positioned(
                  top: 17,
                  right: 17,
                  child: IconButton(
                      color: _isRunning()  ? Colors.grey[700] : ColorService().getCurrentScheme().button,
                      onPressed: () async {
                        if (_isRunning()) {
                          //toastError(context, _stopRunningMessage());
                          return;
                        }

                        if (_selectedSlices.isEmpty) {
                          await _updateBreakOrder();
                          final useClockMode = await _preferenceService.getBool(PreferenceService.PREF_CLOCK_MODE_AS_DEFAULT);
                          setState(() {
                            // reset to defaults
                            _timerMode = useClockMode == true ? TimerMode.ABSOLUTE : TimerMode.RELATIVE;
                            _runMode = RunMode.NO_REPEAT;
                            _updateDuration(kReleaseMode ? const Duration(minutes: 60): const Duration(seconds: 60), fromUser: true);
                            _updateTime(_deriveTime(), fromUser: true);
                            _persistState();
                          });
                          toastInfo(context, l10n.errorNoBreaksToReset);
                        }
                        else if (_selectedBreakDown != null &&
                            (_hasBreakDownChanged() || _hasDurationChangedForCurrentBreakDown || _hasTimeChangedForCurrentBreakDown)) {
                          setState(() {
                            _selectedSlices.clear();
                            _selectedSlices.addAll(_selectedBreakDown!.slices);
                            _updateSelectedBreakDown(_selectedBreakDown!);
                          });
                        }
                        else {
                          setState(() {
                            _selectedSlices.clear();
                            _updateSelectedBreakDown(null);
                          });
                        }
                      },
                      icon: const Icon(MdiIcons.restart)),
                ),
                Positioned(
                  bottom: 17,
                  right: 17,
                  child: IconButton(
                      color: _isRunning()  ? Colors.grey[700] : ColorService().getCurrentScheme().button,
                      onPressed: () {
                        if (_isRunning()) {
                          //toastError(context, _stopRunningMessage());
                          return;
                        }
                        setState(() {
                          _direction = (_direction == Direction.ASC ? Direction.DESC : Direction.ASC);
                          toastInfo(context, _direction == Direction.ASC
                              ? l10n.breakOrderSwitchedToAscending
                              : l10n.breakOrderSwitchedToDescending);
                          _persistState();
                        });
                      },
                      icon: Icon(_direction == Direction.ASC ? Icons.north : _direction == Direction.DESC ? Icons.south : Icons.swap_vert)),
                ),
              ],
            );
          }
        ),
      ),
    );
  }

  int getSliceIndexFromTouchResponse(PieTouchResponse pieTouchResponse) {
    return (pieTouchResponse.touchedSection!.touchedSectionIndex + 1) % MAX_SLICE;
  }


  Widget _buildBreakDownDropdown(BuildContext context, {bool landscape = false}) {
    final scheme = ColorService().getCurrentScheme();
    final canEdit = !_isRunning();
    return DropdownButtonFormField<Object?>(
      isDense: true,
      isExpanded: true,
      focusColor: landscape ? null : scheme.accent,
      onTap: landscape ? null : () => FocusScope.of(context).unfocus(),
      initialValue: _loadedBreakDowns.contains(_selectedBreakDown)
          ? _selectedBreakDown : null,
      hint: Text(AppLocalizations.of(context)!.breakPresets),
      iconEnabledColor: landscape ? null : scheme.button,
      icon: landscape ? null : Padding(
        padding: const EdgeInsets.all(12.0),
        child: GestureDetector(
          onTap: () => _showBreakDownDialog(context),
          child: const ImageIcon(AssetImage('assets/launcher_bdt_adaptive_fore.png')),
        ),
      ),
      onChanged: canEdit ? (value) {
        if (value is BreakDown) {
          _updateSelectedSlices(value);
        }
        else if (value == _BUILD_BREAKDOWN_ITEM) {
          if (!landscape) {
            debugPrint('_BUILD_BREAKDOWN_ITEM selected');
            setState(() {
              _selectedBreakDown = null; //TODO doesnt work
            });
          }
          _showBreakDownDialog(context);
        }
      } : null,
      items: _getBreakDownItems(),
    );
  }

  Widget _buildTimerModeControl() {
    final scheme = ColorService().getCurrentScheme();
    final height = getTimerModeHeight();
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: _switchTimerMode,
      child: SlidingControl<TimerMode>(
        backgroundColor: scheme.background,
        thumbColor: scheme.button,
        padding: EdgeInsets.fromLTRB(8, 8, 8, height),
        cornerRadius: Radius.circular(9 + height),
        children: <TimerMode, Widget>{
          TimerMode.RELATIVE: Padding(
                  padding: EdgeInsets.all(height),
                  child: Icon(Icons.timer_outlined,
                      color: _timerMode == TimerMode.RELATIVE ? scheme.accent : scheme.button),
                ),
          TimerMode.ABSOLUTE:Padding(
                  padding: EdgeInsets.all(height),
                  child: Icon(Icons.alarm,
                      color: _timerMode == TimerMode.ABSOLUTE ? scheme.accent : scheme.button),
                ),
        },
        groupValue: _timerMode,
        onValueChanged: (value) {
          if (value != null) {
            setState(() => _setTimerMode(value));
          }
        },
      ),
    );
  }

  void _showBreakDownDialog(BuildContext context) {
    showBreakDownDialog(
        context: context,
        initialValue: _breakDownCount,
        duration: _duration
      ).then((value) {
        if (value != null) {
          setState(() {
            _breakDownCount = value;
            _selectedSlices.clear();
            _selectedSlices.addAll(_calculateDistributedSlices(value));
          });
        }
    });
  }

  @override
  Future<void> dispose() async {
    debugPrint('App killed');
    _circleAnimationController.dispose();
    await _persistState(); //This might not work since App is killed before persist is done
    super.dispose();
  }

  bool _canDeleteUserPreset() => _selectedBreakDown != null
      && _selectedBreakDown?.isPredefined() == false
      && !_hasBreakDownChanged()
      && !_hasDurationChangedForCurrentBreakDown
      && !_hasTimeChangedForCurrentBreakDown;

  bool _canSaveUserPreset() => _hasBreakDownChanged() || _hasBreakDownDurationChanged() || _hasBreakDownTimeChanged();

  bool _hasBreakDownChanged() {
    return _selectedBreakDown?.getSlicesAsString() != _selectedSortedSlicesToString();
  }

  bool _hasBreakDownDurationChanged() {
    return _timerMode == TimerMode.RELATIVE && _selectedBreakDown?.duration != _duration;
  }

  bool _hasBreakDownTimeChanged() {
    return _timerMode == TimerMode.ABSOLUTE && _selectedBreakDown?.time != _time;
  }

  bool _isDeviceMuted() {
    final muteVolumeIfDeviceIsMuted = PreferenceService().muteVolumeIfDeviceIsMuted;
    return muteVolumeIfDeviceIsMuted &&
        (_ringerStatus == RingerModeStatus.silent || _ringerStatus == RingerModeStatus.vibrate);
  }

  void _switchTimerMode(DragEndDetails details) {
    // Swiping in right direction.
    if (details.velocity.pixelsPerSecond.dx > 0) {
      setState(() => _setTimerMode(TimerMode.RELATIVE));
    }

    // Swiping in left direction.
    if (details.velocity.pixelsPerSecond.dx < 0) {
      setState(() => _timerMode = TimerMode.ABSOLUTE);
    }
  }

  void _setTimerMode(TimerMode mode) {
    _timerMode = mode;
    _persistState();
  }

  bool _isBreakDownSelectionAtStart() {
    if (_loadedBreakDowns.isNotEmpty) {
      var currIndex = _selectedBreakDown == null ? -1 : _loadedBreakDowns
          .indexOf(_selectedBreakDown!);

      return currIndex <= 0;
    }
    return false;
  }

  bool _isBreakDownSelectionAtEnd() {
    if (_loadedBreakDowns.isNotEmpty) {
      var currIndex = _selectedBreakDown == null ? -1 : _loadedBreakDowns
          .indexOf(_selectedBreakDown!);

      return currIndex == _loadedBreakDowns.length - 1;
    }
    return false;
  }

  void _moveBreakDownSelectionToPrevious() {
    if (!_isRunning() && _loadedBreakDowns.isNotEmpty) {
      var currIndex = _selectedBreakDown == null ? -1 : _loadedBreakDowns
          .indexOf(_selectedBreakDown!);

      if (currIndex != -1) {
        currIndex = min(currIndex + 1, _loadedBreakDowns.length - 1);
      }
      else {
        currIndex = 0;
      }
      _updateSelectedSlices(_loadedBreakDowns[currIndex]);
    }
  }

  void _moveBreakDownSelectionToNext() {
    if (!_isRunning() && _loadedBreakDowns.isNotEmpty) {
      var currIndex = _selectedBreakDown == null ? -1 : _loadedBreakDowns
          .indexOf(_selectedBreakDown!);

      if (currIndex != -1) {
        currIndex = max(currIndex - 1, 0);
        _updateSelectedSlices(_loadedBreakDowns[currIndex]);
      }
    }
  }

  void _updateSelectedSlices(BreakDown? value) {
    setState(() {
      _updateSelectedBreakDown(value);
      _selectedSlices.clear();
      if (value != null) {
        _selectedSlices.addAll(value.slices.toList());
      }
      _persistState();
    });
  }

  void _updateSelectedBreakDown(BreakDown? value) {
    _hasDurationChangedForCurrentBreakDown = false;
    _hasTimeChangedForCurrentBreakDown = false;
    _selectedBreakDown = value;
    if (value != null) {
      setState(() {
        if (value.duration != null) {
          _updateDuration(value.duration!, fromUser: false);
          _timerMode = TimerMode.RELATIVE;
        }
        else {
          _restoreDuration();
        }

        if (value.time != null) {
            if (_originTime == null) {
              _originTime = _time;
            }
            _updateAndAdjustTime(value.time!, fromUser: false);
            _timerMode = TimerMode.ABSOLUTE;
        }
        else {
          _restoreTime();
        }

        _persistState();
      });
    }
    else {
      setState(() {
        _restoreDuration();
        _restoreTime();
      });
    }
  }

  void _restoreDuration() {
    if (_originDuration != null) {
      _duration = _originDuration!;
      _originDuration = null;
    }
  }

  void _restoreTime() {
    if (_originTime != null) {
      _time = _originTime!;
      _originTime = null;
    }
  }

  Widget _createPauseAndSwipeToStopButton(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final deviceWidth = MediaQuery.of(context).size.width;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_isBeforePreRunning() && !_isPaused())
          OutlinedButton(
              style: OutlinedButton.styleFrom(
                fixedSize: const Size.square(48),
                side: BorderSide(
                  color: ColorService().getCurrentScheme().button,
                  width: 1.1,
                ),
                shape: const CircleBorder(),
              ),
              onPressed: () {
                setState(() {
                  _pausedAfterStart = DateTime.now().difference(_startedAt!);
                  _circleAnimationController.stop();
                  _persistState();
                  _cancelAllBreakNotifications();
                });
              },
              child: Icon(Icons.pause, color: ColorService().getCurrentScheme().accent)),
        if (!_isBeforePreRunning() && _isPaused())
          OutlinedButton(
              style: OutlinedButton.styleFrom(
                fixedSize: const Size.square(48),
                side: BorderSide(
                  color: ColorService().getCurrentScheme().button,
                  width: 5.0,
                ),
                shape: const CircleBorder(),
              ),
              onPressed: () {
                final selectedSortedSlices = _selectedSortedSlices();
                final alreadyFired = selectedSortedSlices.takeWhile((e) => e <= _passedIndex);
                debugPrint('_passedIndex=$_passedIndex alreadyFired=$alreadyFired ' + alreadyFired.length.toString());

                _adjustTimeAccordingToPaused(true);

                scheduleSliceNotifications(
                  selectedSortedSlices.toList().toSet(),
                  selectedSortedSlices.length,
                  _direction,
                  _startedAt!,
                  _duration,
                  _runMode,
                  _repetition,
                  offset: alreadyFired.length
                );
                setState(() {
                  _pausedAfterStart = null;
                  _persistState();
                  _circleAnimationController.repeat();
                });
              },
              child: Icon(MdiIcons.play, color: ColorService().getCurrentScheme().accent)),
        SlideToActionButton(
          initialSlidingActionLabel: '      \u27A0 ${l10n.swipeToStop}',
          initialSlidingActionLabelTextStyle: TextStyle(letterSpacing: 0.7, fontWeight: FontWeight.w500, color: ColorService().getContrastColorForBrightScheme(context) ?? ColorService().getCurrentScheme().accent),
          thumbSize: 48,
          height: 48,
          width: 260,
          thumbIcon: Icon(Icons.stop, color: ColorService().getCurrentScheme().button),
          thumbEnabledColor: PreferenceService().darkTheme ? Colors.white : darker(ColorService().getCurrentScheme().foreground, 32),
          enabledTrackDecoration: SlideTrackDecoration.fromColor(ColorService().getCurrentScheme().button),
          animationDuration: const Duration(milliseconds: 400),
          enableHapticFeedback: false,
          leftEdgeSpacing: 0,
          rightEdgeSpacing: 0,
          completionThreshold: deviceWidth < 700 && isLandscape(context) ? 0.75 : 0.99, // the slide button would else move out to the right
          onSlideActionCompleted: () {
            _stopRun(context);
          },
        ),
      ],
    );

  }

  Widget _createStartButton(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      children: [
        if (!_isAllRunsOver())
          PopupMenuButton<RunMode>(
            constraints: const BoxConstraints(),
            icon: _getRunModeIcon(_runMode, null),
            enabled: !_isRunning(),
            initialValue: _runMode,
            itemBuilder: (context) => <PopupMenuItem<RunMode>> [
              PopupMenuItem<RunMode>(
                  value: RunMode.REPEAT_ONCE,
                  child: _createMenuItem(RunMode.REPEAT_ONCE, l10n.repeatOnce)),
              PopupMenuItem<RunMode>(
                  value: RunMode.REPEAT_FOREVER,
                  child: _createMenuItem(RunMode.REPEAT_FOREVER, l10n.repeatForever)),
              PopupMenuItem<RunMode>(
                  value: RunMode.NO_REPEAT,
                  child: _createMenuItem(RunMode.NO_REPEAT, l10n.noRepeat)),
            ],
          onSelected: (runMode) {
            setState(() {
              _runMode = runMode;
              _persistState();
            });
          },
        ),
        FloatingActionButton.extended(
          backgroundColor: ColorService().getCurrentScheme().button,
          splashColor: ColorService().getCurrentScheme().foreground,
          foregroundColor: ColorService().getCurrentScheme().accent,
          elevation: 1,
          icon: Icon(_isAllRunsOver() ? MdiIcons.restart : _isRunning() ? Icons.stop : Icons.play_arrow,
            color: ColorService().getContrastColorForBrightScheme(context)),
          label: Text(_isAllRunsOver() ? l10n.reset : _isRunning() ? l10n.stopTimer : l10n.startTimer,
            style: TextStyle(color: ColorService().getContrastColorForBrightScheme(context))),
          onPressed: () {
            if (_isRunning()) {
              _stopRun(context);
            }
            else if (_checkStartConditions(context)) {
              if (_preFinishedAt != null && _preFinishedAt!.isBefore(DateTime.now())) {
                toastError(context, l10n.preTimerSetFailure);
                return;
              }
              else {
                _startRun(context);
              }
            }
          },
        ),
        const SizedBox(width: 2),
        if (!_isAllRunsOver())
          IconButton(
            onPressed: () {

              final Widget dialog = TimePickerWithCancelHandlerDialog(
                initialTime: TimeOfDay.fromDateTime(_preFinishedAt ?? roundToHour(DateTime.now())),
                helpText: l10n.preTimerExplanation,
                cancelText: l10n.unsetPreTimer,
                cancelHandler: () {
                  setState(() {
                    if (_preFinishedAt != null) {
                      _preFinishedAt = null;
                      toastInfo(context, l10n.preTimerUnset);
                      _persistState();
                    }
                  });
                },
              );
              showDialog<TimeOfDay>(
                context: context,
                builder: (BuildContext context) {
                  return dialog;
                },
              ).then((selectedTime) {

                setState(() {
                  if (selectedTime != null) {

                    final newPreFinishedAt = ensureDateTimeInTheFuture(DateTime.now(), selectedTime);

                    if (_timerMode == TimerMode.ABSOLUTE && !newPreFinishedAt.isBefore(_time)) {
                      toastError(context, l10n.preTimerSetFailure);
                      return;
                    }

                    _preFinishedAt = newPreFinishedAt;
                    toastInfo(context, l10n.preTimerSet(formatDateTime(_getCurrentLangCode(), _preFinishedAt!, useTomorrowString: l10n.tomorrow)));
                    _persistState();
                  }
                });
              });
            },
            icon: Icon(_preFinishedAt != null ? MdiIcons.timerPlay : MdiIcons.timerPlayOutline,
                color: ColorService().getCurrentScheme().button)),
      ],
    );
  }

  Widget _createMenuItem(RunMode runMode, String text) {
    final isSelected = _runMode == runMode;
    return ListTile(
      leading: _getRunModeIcon(runMode, isSelected),
      title: Text(text, style: TextStyle(color: isSelected
          ? ColorService().getCurrentScheme().accent
          : ColorService().getCurrentScheme().foreground)),
    );
  }

  Widget _getRunModeIcon(RunMode runMode, bool? isSelected) {
    final color = _isRunning()
        ? Colors.grey[700]
        : (isSelected != null
          ? (isSelected
            ? ColorService().getCurrentScheme().accent
            : ColorService().getCurrentScheme().foreground)
          : ColorService().getCurrentScheme().button);
    switch (runMode) {
      case RunMode.NO_REPEAT: return Icon(isSelected != null ? MdiIcons.repeatOff : Icons.arrow_drop_down, color: color);
      case RunMode.REPEAT_ONCE: return Icon(Icons.repeat_one, color: color);
      case RunMode.REPEAT_FOREVER: return Icon(Icons.repeat, color: color);
    }
  }

  Widget _createStatsLine() {
    final l10n = AppLocalizations.of(context)!;

    if (_isAllRunsOver()) {
      if (_runMode == RunMode.NO_REPEAT) {
        return Text(l10n.timerFinished);
      }
      else {
        return Text('${l10n.timerFinished} ${l10n.afterXRuns(_repetition+1)}');
      }
    }
    else if (_isPaused()) {
      final totalPauseDuration = DateTime.now()
          .add(const Duration(seconds: 1))
          .difference(_originStartedAt!.add(_pausedAfterStart!));

      return Text(' - ${l10n.timerPaused(formatDuration(totalPauseDuration))} - ',
        style: const TextStyle(fontWeight: FontWeight.w400));
    }
    else if (_isRunning()) {
      if (_preFinishedAt != null && _isPreRunning()) {
        final now = DateTime.now();
        final durationToStart = _preFinishedAt!.difference(now);
        return Column(
          children: [
            _createStatsLineForRunning(l10n),
            const Text(''),
            Text(l10n.preTimerStarted(formatDuration(durationToStart))),
          ],
        );

      }
      else {
        return _createStatsLineForRunning(l10n);
      }
    }
    else {
      if (_isBeforePreRunning()) {
        return Column(
          children: [
            _createStatsLineForStart(l10n),
            const Text(''),
            Text(l10n.preTimerSet(formatDateTime(_getCurrentLangCode(), _preFinishedAt!, useTomorrowString: l10n.tomorrow))),
          ],
        );
      }
      else {
        return _createStatsLineForStart(l10n);
      }
    }
  }

  Widget _createStatsLineForRunning(AppLocalizations l10n) {
    final remainingBreaks = _selectedSlices
        .where((index) => index >= _passedIndex)
        .toList()
        .length;
    if (_runMode == RunMode.REPEAT_ONCE) {
      return Column(
        children: [
          Text(l10n.xBreaksLeftRepeatOnce(_selectedSlices.length, remainingBreaks)),
          Text('(${l10n.xBreaksLeftAndRunCountRepeatOnce(_repetition+1)})'),
        ],
      );
    }
    else if (_runMode == RunMode.REPEAT_FOREVER) {
      return Column(
        children: [
          Text(l10n.xBreaksLeftRepeatForever(_selectedSlices.length, remainingBreaks)),
          Text('(${l10n.xBreaksLeftAndRunCountRepeatForever(_repetition+1)})'),
        ],
      );
    }
    else {
      return Text(l10n.xBreaksLeft(_selectedSlices.length, remainingBreaks));
    }
  }

  Text _createStatsLineForStart(AppLocalizations l10n) {
    if (_runMode == RunMode.REPEAT_FOREVER) {
      return Text(l10n.xBreaksPlacedRepeatForever(_selectedSlices.length));
    }
    else if (_runMode == RunMode.REPEAT_ONCE) {
      return Text(l10n.xBreaksPlacedRepeatOnce(_selectedSlices.length));
    }
    else {
      return Text(l10n.xBreaksPlaced(_selectedSlices.length));
    }
  }

  Widget _createCycleWidget() {
    if (_timerMode == TimerMode.RELATIVE) {
      return _createCycleWidgetForRelativeMode(_relativeProgressPresentation);
    }
    else if (_timerMode == TimerMode.ABSOLUTE) {
      return _createCycleWidgetForAbsoluteMode(_absoluteProgressPresentation);
    }
    else {
      throw Exception('unknown timerMode ' + _timerMode.toString());
    }
  }


  Widget _createCycleWidgetForRelativeMode(RelativeProgressPresentation presentation) {
    if (_isRunning() || _isAllRunsOver()) {
      final showArrows = PreferenceService().showArrows;

      final value1 = formatDuration(_isAllRunsOver() ? _duration : _getDelta() ?? Duration.zero) + (showArrows ? ' $downArrow' : '');
      final value2 = formatDuration(_isAllRunsOver() ? Duration.zero : _getRemaining() ?? Duration.zero) + (showArrows ? ' $upArrow' : '');
      final value3 = (showArrows ? '$rightArrow ' : '') + formatDuration(_duration);

      if (presentation == RelativeProgressPresentation.REMAINING) {
        return Text(value2);
      }
      else if (presentation == RelativeProgressPresentation.PROGRESSING) {
        return Text(value1);
      }
      else if (presentation == RelativeProgressPresentation.REMAINING_PRORESSING) {
        return _createTwoRowsCircle(value1, value2);
      }
      else {
        return _createTreeRowsCircle(value1, value2, value3);
      }
    }
    else {
      return Text(formatDuration(_duration));
    }
  }


  Widget _createCycleWidgetForAbsoluteMode(AbsoluteProgressPresentation presentation) {
    final langCode = _getCurrentLangCode();
    
    if (_isRunning() || _isAllRunsOver()) {
      final showArrows = PreferenceService().showArrows;

      var fromDateTime = _originStartedAt ?? _preStartedAt ?? DateTime.now();
      var toDateTime = _time;
      if (_isPreRunning() && _preFinishedAt != null) {
        fromDateTime = _preFinishedAt!;
        toDateTime = _preFinishedAt!.add(_duration);
      }
      final value1 = formatDateTime(langCode, fromDateTime, withSeconds: true) + (showArrows ? ' $rightArrow' : '');
      final value2 = formatDateTime(langCode, _isAllRunsOver() ? _time : DateTime.now(), withSeconds: true) + (showArrows ? ' $downArrow' : '');
      final value3 = (showArrows ? '$rightArrow ' : '') + formatDateTime(langCode, toDateTime, withSeconds: true);

      if (presentation == AbsoluteProgressPresentation.START_CURRENT) {
        return _createTwoRowsCircle(value1, value2, smallValue1: true);
      }
      else if (presentation == AbsoluteProgressPresentation.CURRENT_END) {
        return _createTwoRowsCircle(value2, value3, smallValue2: true);
      }
      else {
        return _createTreeRowsCircle(value1, value2, value3);
      }
    }
    else {
      return Text(formatDateTime(langCode, _time));
    }
  }

  String _getCurrentLangCode() => AppLocalizations.of(context)!.localeName;

  Widget _createTwoRowsCircle(String value1, String value2, {bool smallValue1 = false, bool smallValue2 = false}) {
    return Column(
      children: [
        Text(value1,
          textAlign: TextAlign.center,
          style: smallValue1 ? const TextStyle(fontSize: 10) : null,
        ),
        SizedBox(
            width: 80,
            child: Divider(thickness: 0.5, color: ColorService().getCurrentScheme().accent, height: 5)
        ),
        Text(value2,
            textAlign: TextAlign.center,
            style: smallValue2 ? const TextStyle(fontSize: 10) : null,
        ),
      ],
      mainAxisAlignment: MainAxisAlignment.center,
    );
  }

  Widget _createTreeRowsCircle(String value1, String value2, String value3) {
    return Column(
      children: [
        Text(
            value1,
            style: const TextStyle(fontSize: 10),
            textAlign: TextAlign.center
        ),
        SizedBox(
            width: 80,
            child: Divider(thickness: 0.5, color: ColorService().getCurrentScheme().accent, height: 5)
        ),
        Text(value2, textAlign: TextAlign.center),
        SizedBox(
            width: 80,
            child: Divider(thickness: 0.5, color: ColorService().getCurrentScheme().accent, height: 5)
        ),
        Text(
            value3,
            style: const TextStyle(fontSize: 10),
            textAlign: TextAlign.center
        ),
      ],
      mainAxisAlignment: MainAxisAlignment.center,
    );
  }

  void _changeDuration(BuildContext context) {
    final initialDuration = _duration;
    Duration? _tempSelectedDuration;
    showDurationPickerDialog(
      context: context,
      initialDuration: initialDuration,
      onChanged: (duration) => _tempSelectedDuration = duration,
    ).then((okPressed) {
      if (okPressed ?? false) {
        setState(() {
          final duration = _tempSelectedDuration ?? initialDuration;
          _updateDuration(duration, fromUser: true);
          _persistState();
        });
      }
    });
  }

  void _changeTime(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final initialTime = TimeOfDay.fromDateTime(_deriveTime());
    showTimePicker(
      initialTime: initialTime,
      context: context,
    ).then((selectedTime) {
      if (selectedTime != null) {
        setState(() {
          final adjusted = _updateAndAdjustTime(selectedTime, fromUser: true);
          _originDuration = null;
          _originTime = null;
          _persistState();
          if (adjusted) {
            toastInfo(context, l10n.errorClockTimeToClose);
          }
        });
      }
    });
  }

  bool _updateAndAdjustTime(TimeOfDay timeOfDay, {required bool fromUser}) {
    final now = DateTime.now();
    final time = ensureDateTimeInTheFuture(now, timeOfDay);
    _updateTime(time, fromUser: fromUser);

    Duration duration = now.difference(_time).abs();
    bool adjusted = false;
    if (duration.inMinutes < 1) {
      duration = const Duration(minutes: 1);
      adjusted = true;
    }
    if (duration.inHours >= 1) { // remove seconds
      duration = Duration(minutes: duration.inMinutes);
      // adjusted = true;
    }
    _updateDuration(duration, fromUser: fromUser);
    return adjusted;
  }


  List<int> _selectedSortedSlices() => _selectedSlices.toList()..sort();

  Duration _getDelay(int slice) => getDelay(_duration, slice);
  static Duration getDelay(Duration duration, int slice) => Duration(milliseconds: (duration.inMilliseconds * slice / MAX_SLICE).round());

  List<PieChartSectionData> _createSections(bool isLandscape, BoxConstraints constraints) {
    final slices = new List<int>.generate(MAX_SLICE, (i) => i + 1);
    final width = constraints.minWidth;
    final height = constraints.minHeight;
    double r = (min(width, height) / 2) -
        CENTER_RADIUS - 23 * 2;
    final sliceSeconds = _duration.inSeconds / MAX_SLICE;

    return slices.indexed.map((indexed) {
      final index = indexed.$1;
      final slice = indexed.$2;

      final isDragging = slice ==_draggingIndex;
      final isTouched = slice == _touchedIndex || slice ==_draggingStartIndex || slice ==_draggingIndex;
      final isPassed = slice < _passedIndex;
      final isInTransition = slice == _passedIndex;
      var isSelected = _selectedSlices.contains(slice) || slice == _draggingIndex;
      if (slice == _draggingStartIndex && _draggingIndex != _draggingStartIndex) {
        isSelected = false;
      }
      final isLeftSelected = slice == 1 || _selectedSlices.contains(slice - 1);
      final isRightSelected = slice == MAX_SLICE - 1 || _selectedSlices.contains(slice + 1);
      final shouldAlternate = (isLeftSelected || isRightSelected) && index.isEven;

      final isFinalSlice = slice == MAX_SLICE;
      final list = _selectedSortedSlices();
      final indexOfSelected = list.indexOf(slice) + 1;
      var radius = isTouched ? r * 1.3 : r;
      if (isInTransition) {
        final deltaSeconds = _getDelta()?.inSeconds ?? 0;
        final transitionSeconds = deltaSeconds % sliceSeconds;
        //debugPrint('transSec=$transitionSeconds / sliceSec=$sliceSeconds');
        radius = radius + (radius * (transitionSeconds / sliceSeconds * 0.1));
      }
      else if (isPassed) {
        radius = radius * 1.1;
      }

      final value = 1.0;

      final titlePositionPercentageOffset = isTouched
          ? 1.22
          : !isInTransition && shouldAlternate && _isTopOrBottomSlice(slice) // if nearby slice has also a title, try to use a different offset to not collide
          ? 1.55
          : 1.25;

      return PieChartSectionData(
        color: isFinalSlice
            ? ColorService().getCurrentScheme().accent
            : (isPassed || isInTransition ? ColorService().getCurrentScheme().foreground : ColorService().getCurrentScheme().button).withOpacity(
            isSelected
                ? (isPassed ? 1 : 0.9)
                : (isPassed ? 0.7 : (isInTransition ? 0.5 : 0.4))
        ),
        value: value,
        radius: radius,
        showTitle: isTouched || isSelected || isFinalSlice || isInTransition,
        title: _showSliceTitle(slice, isInTransition, isFinalSlice),
        titleStyle:
          isFinalSlice
              ? const TextStyle(fontSize: 14.5)
              : isInTransition
                ? const TextStyle(fontSize: 9)
                : const TextStyle(fontSize: 11),
        titlePositionPercentageOffset: titlePositionPercentageOffset * (isLandscape ? 1.15 : 1),
        badgeWidget: isSelected && !isDragging ? _getIconForNumber(indexOfSelected, _selectedSlices.length) : null,
        badgePositionPercentageOffset: shouldAlternate ? 0.8 : null
      );
    }).toList();
  }

  String _showSliceTitle(int slice, bool showCurrent, bool isFinalSlice) {
    final langCode = _getCurrentLangCode();

        if (_timerMode == TimerMode.RELATIVE) {
      final sliceDuration = isFinalSlice ? _duration : _getDelay(slice);
      return formatDuration(
          showCurrent ? _getDelta()??sliceDuration : sliceDuration,
          withLineBreak: true,
          noSeconds: _duration.inMinutes >= 60);
    }
    else if (_timerMode == TimerMode.ABSOLUTE) {

      final timeOfBreak = _pastBreaks[slice];

      // debugPrint('XXX $slice $timeOfBreak');
      final nowOrStartedAt = _startedAt ?? DateTime.now();
      final delta = nowOrStartedAt.difference(_time).abs();
      final sliceDuration = Duration(seconds: delta.inSeconds * slice ~/ MAX_SLICE);
      //debugPrint('nowOrStartedAt=$nowOrStartedAt delta=${delta.inMinutes} sl=$slice sliceDur=$sliceDuration');
      final sliceTime = isFinalSlice ? _time : nowOrStartedAt.add(sliceDuration);
      return formatDateTime(
          langCode,
          showCurrent ? DateTime.now() : slice < _passedIndex && timeOfBreak != null ? truncToSeconds(timeOfBreak) : sliceTime,
          withLineBreak: true,
          withSeconds: delta.inMinutes < 10);
    }
    else {
      throw Exception('unknown timerMode ' + _timerMode.toString());
    }
  }

  Icon? _getIconForNumber(int number, int count, {bool forceAsc = false}) {
    int n = number;
    if (!forceAsc && _direction == Direction.DESC && number != 0) {
      n = count + 1 - number;
    }
    switch (n) {
      case 0: return Icon(MdiIcons.numeric0BoxOutline);
      case 1: return Icon(MdiIcons.numeric1BoxOutline);
      case 2: return Icon(MdiIcons.numeric2BoxOutline);
      case 3: return Icon(MdiIcons.numeric3BoxOutline);
      case 4: return Icon(MdiIcons.numeric4BoxOutline);
      case 5: return Icon(MdiIcons.numeric5BoxOutline);
      case 6: return Icon(MdiIcons.numeric6BoxOutline);
      case 7: return Icon(MdiIcons.numeric7BoxOutline);
      case 8: return Icon(MdiIcons.numeric8BoxOutline);
      case 9: return Icon(MdiIcons.numeric9BoxOutline);
      case 10: return Icon(MdiIcons.numeric10BoxOutline);
      case 11: return Icon(MdiIcons.numeric1BoxMultipleOutline);
      case 12: return Icon(MdiIcons.numeric2BoxMultipleOutline);
      case 13: return Icon(MdiIcons.numeric3BoxMultipleOutline);
      case 14: return Icon(MdiIcons.numeric4BoxMultipleOutline);
      case 15: return Icon(MdiIcons.numeric5BoxMultipleOutline);
      case 16: return Icon(MdiIcons.numeric6BoxMultipleOutline);
      case 17: return Icon(MdiIcons.numeric7BoxMultipleOutline);
      case 18: return Icon(MdiIcons.numeric8BoxMultipleOutline);
      case 19: return Icon(MdiIcons.numeric9BoxMultipleOutline);
      case 20: return Icon(MdiIcons.numeric10BoxMultipleOutline);
    }
    return null;
  }

  bool _isBeforePreRunning() => _preFinishedAt != null && _startedAt == null;

  bool _isPreRunning() => _preStartedAt != null && _startedAt == null;

  bool _isRunning() => _preStartedAt != null || _startedAt != null;

  bool _isPaused() => _pausedAfterStart != null;

  bool _checkStartConditions(BuildContext context) {

    final l10n = AppLocalizations.of(context)!;

    if (_duration.inSeconds == 0) {
      toastError(context, l10n.errorDurationIsZero);
      return false;
    }
    if (_isRunning()) {
      return false;
    }
    if (_timerMode == TimerMode.ABSOLUTE && _isTimeElapsed()) {
      toastError(context, l10n.errorTimeAlreadyElapsed);
      return false;
    }

    return true;
  }


  void _startRun(BuildContext context) {

    final l10n = AppLocalizations.of(context)!;

    if (_preFinishedAt != null) {
      _preStartedAt = DateTime.now();
    }
    else {
      _startedAt = DateTime.now();
      _originStartedAt = _startedAt;
    }

    _pastBreaks.clear();
    PreferenceService().removeAll(PreferenceService.STATE_PASSED_BREAKS_PREFIX.key);

    // store states for bg alarm tasks
    final progressPath = _getProgressPath();
    setProgressPath(_preferenceService, progressPath);
    setStartedAt(_preferenceService, _startedAt);
    setBreaksCount(_preferenceService, _selectedSlices.length);
    setRunDirection(_preferenceService, _direction);
    setRunMode(_preferenceService, _runMode);
    setRunRepetition(_preferenceService, _repetition);
    setDuration(_preferenceService, _duration);

    _startTimer(initAnimation: true);
    _updateRunning();

    _persistState();

    _askForNotification();

    //TODO this should also happen in signalPreTimerEnd !! Why?
    final startRef = _preFinishedAt ?? _startedAt!;
    if (_timerMode == TimerMode.RELATIVE) {
      setState(() {
        final time = startRef.add(_duration);
        _updateTime(time, fromUser: false);
      });
    }
    else if (_timerMode == TimerMode.ABSOLUTE) {
      setState(() {
        final duration = startRef.difference(_time).abs();
        _updateDuration(duration, fromUser: false);
      });
    }

    if (_preFinishedAt != null) {

      SignalService.makeSignalPattern(PRE_START,
        volume: _volume,
        neverSignalTwice: true,
        preferenceService: _preferenceService,
      );

      notify(-1, null, l10n.preTimerStartedNotification(formatDateTime(_getCurrentLangCode(), _preFinishedAt!, useTomorrowString: l10n.tomorrow)),
          preferenceService: _preferenceService,
          notificationService: _notificationService,
          showProgress: true,
          showStartInfo: true,
          fixed: true,
          l10n: l10n
      );

      AndroidAlarmManager.oneShotAt(
          alarmClock: true, wakeup: true, allowWhileIdle: true, exact: true,
          _preFinishedAt!, 1000, signalPreTimerEnd)
          .then((value) => debugPrint('shot pre end: $value'));
    }
    else {
      SignalService.makeSignalPattern(START,
        volume: _volume,
        neverSignalTwice: true,
        preferenceService: _preferenceService,
      );

      final repeatNote = _getRunNote(_runMode, _repetition, l10n);

      notify(0, null, l10n.timerStarted + repeatNote,
          preferenceService: _preferenceService,
          notificationService: _notificationService,
          showProgress: true,
          showStartInfo: true,
          fixed: true,
          l10n: l10n
      );

      scheduleSliceNotifications(
        _selectedSortedSlices().toList().toSet(),
        _selectedSortedSlices().length,
        _direction,
        _startedAt!,
        _duration,
        _runMode,
        _repetition,
      );
    }
  }

  void _startSpinner(bool initAnimation) {
    if (initAnimation) {
      _circleAnimationLastValue = 0;
      _circleAnimationController.value = 0;
      _circleAnimationDirection = false;
    }
    _circleAnimationController.repeat();
  }

  void _updateDuration(Duration duration, {required bool fromUser}) {
    if (fromUser) {
      _originDuration = null;
      _hasDurationChangedForCurrentBreakDown = true;
    }
    else if (_originDuration == null) {
      _originDuration = _duration;
    }
    _duration = duration;
  }

  void _updateTime(DateTime time, {required bool fromUser}) {
    if (fromUser) {
      _originTime = null;
      _hasTimeChangedForCurrentBreakDown = true;
    }
    else if (_originTime == null) {
      _originTime = _time;
    }
    _time = time;
  }

  Future<void> _persistState() async {
    final stateAsJson = jsonEncode(this);
    debugPrint('!!!!State to persist: $stateAsJson');
    await setRunState(_preferenceService, stateAsJson);
  }

  static void scheduleSliceNotifications(
      Set<int> selectedSlices,
      int signalCount,
      Direction direction,
      DateTime startedAt,
      Duration duration,
      RunMode runMode,
      int repetition,
      {int offset = 0}
      ) {
    final list = selectedSlices.toList()..sort();
    debugPrint('schedule alarm for $list');
    for (int i = offset; i < list.length; i++) {
      final signal = i + 1;
      final slice = list[i];
      Function f = _signalFunction(signal, signalCount, direction);
    
      AndroidAlarmManager.oneShotAt(alarmClock: true, wakeup: true, allowWhileIdle: true, exact: true,
          startedAt.add(getDelay(duration, slice)), signal, f)
          .then((value) => debugPrint('shot $signal on $slice: $value'));
    }

    if (willBeRepeating(runMode, repetition)) {
      AndroidAlarmManager.oneShotAt(
          alarmClock: true, wakeup: true, allowWhileIdle: true, exact: true,
          startedAt.add(duration), 1000, signalEndWithRepetition)
          .then((value) => debugPrint('shot end with repeat: $value'));
    }
    else {
      AndroidAlarmManager.oneShotAt(
          alarmClock: true, wakeup: true, allowWhileIdle: true, exact: true,
          startedAt.add(duration), 1000, signalEnd)
          .then((value) => debugPrint('shot end: $value'));
    }
  }

  bool _isTimeElapsed() => !truncToMinutes(_time).isAfter(truncToMinutes(DateTime.now()));

  void _stopRun(BuildContext context) {
    debugPrint('stopped');
    _stopTimer();
    _circleAnimationController.stop();

    SignalService.makeSignalPattern(CANCEL,
        volume: _volume,
        neverSignalTwice: true,
        preferenceService: _preferenceService);
    _persistState();

    _cancelAllBreakNotifications();
  }

  void _cancelAllBreakNotifications() {
    SignalService().stopAll();
    _notificationService.cancelAllNotifications();
        for (int slice = 1; slice <= MAX_SLICE; slice++) {
      AndroidAlarmManager.cancel(slice);
    }
    AndroidAlarmManager.cancel(1000);
  }

  DateTime _deriveTime() => roundToHour(DateTime.now().add(_duration));

  Map<String, dynamic> toJson() {

    return {
    'duration' : _duration.inSeconds,
    'time': _time.millisecondsSinceEpoch,
    'originDuration' : _originDuration?.inSeconds,
    'originTime': _originTime?.millisecondsSinceEpoch,
    'hasDurationChanged': _hasDurationChangedForCurrentBreakDown,
    'hasTimeChanged': _hasTimeChangedForCurrentBreakDown,
    'timerMode': _timerMode.index,
    'direction': _direction.index,
    'startedAt': _startedAt?.millisecondsSinceEpoch,
    'preStartedAt': _preStartedAt?.millisecondsSinceEpoch,
    'originStartedAt': _originStartedAt?.millisecondsSinceEpoch,
    'preFinishedAt': _preFinishedAt?.millisecondsSinceEpoch,
    'selectedSlices': _selectedSortedSlicesToString(),
    'selectedBreakDown': _selectedBreakDown?.id,
    'pinnedBreakDownId': _pinnedBreakDownId,
    'runMode': _runMode.index,
    'repetition': _repetition,
    'pausedAfterStart': _pausedAfterStart?.inSeconds,
    'circleAnimationValue': _circleAnimationController.value,
    'circleAnimationLastValue': _circleAnimationLastValue,
    'circleAnimationDirection': _circleAnimationDirection,
    'passedIndex': _passedIndex,
  };

  }

  String _selectedSortedSlicesToString() => _selectedSortedSlices().join(',');

  Future<void> _setStateFromJson(Map<String, dynamic> jsonMap) async {
    _duration = Duration(seconds: jsonMap['duration']);
    _time = DateTime.fromMillisecondsSinceEpoch(jsonMap['time']);

    if (jsonMap['originDuration'] != null) {
      _originDuration = Duration(seconds: jsonMap['originDuration']);
    }
    if (jsonMap['originTime'] != null) {
      _originTime = DateTime.fromMillisecondsSinceEpoch(jsonMap['originTime']);
    }

    if (jsonMap['hasDurationChanged'] != null) {
      _hasDurationChangedForCurrentBreakDown = jsonMap['hasDurationChanged'];
    }
    if (jsonMap['hasTimeChanged'] != null) {
      _hasTimeChangedForCurrentBreakDown = jsonMap['hasTimeChanged'];
    }

    _timerMode = TimerMode.values.elementAt(jsonMap['timerMode']);
    _direction = Direction.values.elementAt(jsonMap['direction']);

    if (jsonMap['startedAt'] != null) {
      _startedAt = DateTime.fromMillisecondsSinceEpoch(jsonMap['startedAt']);
    }
    if (jsonMap['preStartedAt'] != null) {
      _preStartedAt = DateTime.fromMillisecondsSinceEpoch(jsonMap['preStartedAt']);
    }
    if (jsonMap['originStartedAt'] != null) {
      _originStartedAt = DateTime.fromMillisecondsSinceEpoch(jsonMap['originStartedAt']);
    }
    if (jsonMap['preFinishedAt'] != null) {
      _preFinishedAt = DateTime.fromMillisecondsSinceEpoch(jsonMap['preFinishedAt']);
    }
    if (jsonMap['pausedAfterStart'] != null) {
      _pausedAfterStart = Duration(seconds: jsonMap['pausedAfterStart']);
    }


    _selectedSlices.clear();
    jsonMap['selectedSlices'].toString().split(',')
        .map((e) => int.tryParse(e))
        .whereType<int>()
        .forEach((e) => _selectedSlices.add(e));

    _pinnedBreakDownId = jsonMap['pinnedBreakDownId'];

    if (jsonMap['runMode'] != null) {
      _runMode = RunMode.values.elementAt(jsonMap['runMode']);
    }
    if (jsonMap['repetition'] != null) {
      _repetition = jsonMap['repetition'];
    }

    if (jsonMap['circleAnimationValue'] != null) {
      _circleAnimationController.value = jsonMap['circleAnimationValue'];
    }

    if (jsonMap['circleAnimationLastValue'] != null) {
      _circleAnimationLastValue = jsonMap['circleAnimationLastValue'];
    }

    if (jsonMap['circleAnimationDirection'] != null) {
      _circleAnimationDirection = jsonMap['circleAnimationDirection'];
    }
    if (jsonMap['passedIndex'] != null) {
      _passedIndex = jsonMap['passedIndex'];
    }

    final keys = await PreferenceService().getKeys(PreferenceService.STATE_PASSED_BREAKS_PREFIX.key);
    keys.sort();
    debugPrint('passed breaks keys: $keys');
    final sortedSlices =  _selectedSortedSlices();
    for (var key in keys) {
      final millisSinceEpoch = await PreferenceService().getInt(PrefDef(key, null));

      final breakParsed = key.split('_').lastOrNull;
      final breakId = breakParsed != null ? int.tryParse(breakParsed) : null;
      debugPrint('passed break key: $key=$millisSinceEpoch breakId=$breakId');

      if (millisSinceEpoch != null && breakId != null) {
        final pastBreak = DateTime.fromMillisecondsSinceEpoch(millisSinceEpoch);
        if (sortedSlices.length > breakId) {
          final slice = sortedSlices[breakId];
          _pastBreaks[slice] = pastBreak;
        }
      }
    }
    debugPrint('restored passed breaks: $_pastBreaks');



    if (!_isRunning()) {
      _time = adjustToTodayIfInThePast(_time);
    }
    else if (_isRepeating()) {
      // If isRepeating, the process is also updated in the background task, triggered by the alarm.
      // In case the app went into background during the repeat-run, the only up-to-date state is this,
      // so we use it to overwrite the JSON state.
      final latestStartedAt = await getStartedAt(PreferenceService());
      var repetition = await getRunRepetition(PreferenceService());
      if (latestStartedAt != null && repetition != null) {
        _startedAt = latestStartedAt;
        _originStartedAt = _startedAt;
        _time = latestStartedAt.add(_duration);
        _repetition = repetition;
      }
    }

    if (_isPaused()) {
      _adjustTimeAccordingToPaused(true);
    }
  }

  Future<String> _getSignalStringForNumber(int signal) {
    switch (signal) {
      case 1: return SignalService.signalPatternToString(SIG_1);
      case 2: return SignalService.signalPatternToString(SIG_2);
      case 3: return SignalService.signalPatternToString(SIG_3);
      case 4: return SignalService.signalPatternToString(SIG_4);
      case 5: return SignalService.signalPatternToString(SIG_5);
      case 6: return SignalService.signalPatternToString(SIG_6);
      case 7: return SignalService.signalPatternToString(SIG_7);
      case 8: return SignalService.signalPatternToString(SIG_8);
      case 9: return SignalService.signalPatternToString(SIG_9);
      case 10: return SignalService.signalPatternToString(SIG_10);
      case 11: return SignalService.signalPatternToString(SIG_11);
      case 12: return SignalService.signalPatternToString(SIG_12);
      case 13: return SignalService.signalPatternToString(SIG_13);
      case 14: return SignalService.signalPatternToString(SIG_14);
      case 15: return SignalService.signalPatternToString(SIG_15);
      case 16: return SignalService.signalPatternToString(SIG_16);
      case 17: return SignalService.signalPatternToString(SIG_17);
      case 18: return SignalService.signalPatternToString(SIG_18);
      case 19: return SignalService.signalPatternToString(SIG_19);
      case 20: return SignalService.signalPatternToString(SIG_20);
      case 100: return SignalService.signalPatternToString(SIG_END);
    }
    throw Exception('unknown signal $signal');
  }

  String _getSignalForNumber(int signal) {
    switch (signal) {
      case 1: return SIG_1;
      case 2: return SIG_2;
      case 3: return SIG_3;
      case 4: return SIG_4;
      case 5: return SIG_5;
      case 6: return SIG_6;
      case 7: return SIG_7;
      case 8: return SIG_8;
      case 9: return SIG_9;
      case 10: return SIG_10;
      case 11: return SIG_11;
      case 12: return SIG_12;
      case 13: return SIG_13;
      case 14: return SIG_14;
      case 15: return SIG_15;
      case 16: return SIG_16;
      case 17: return SIG_17;
      case 18: return SIG_18;
      case 19: return SIG_19;
      case 20: return SIG_20;
      case 100: return SIG_END;
    }
    throw Exception('unknown signal $signal');
  }

  bool _isPinnedBreakDown() => _selectedBreakDown != null && _selectedBreakDown?.id == _pinnedBreakDownId;

  bool _isRepeating() {
    if (_runMode == RunMode.REPEAT_FOREVER) {
      return true;
    }
    return _runMode == RunMode.REPEAT_ONCE && _repetition <= 1;

  }

  static bool willBeRepeating(RunMode runMode, int repetition) {
    if (runMode == RunMode.REPEAT_FOREVER) {
      return true;
    }

    return runMode == RunMode.REPEAT_ONCE && repetition == 0;
  }

  Iterable<int> _calculateDistributedSlices(int value) {
    value++;
    double perSlice = MAX_SLICE / value;
    double slice = perSlice;
    final breaks = HashSet<int>();
    for (int i = 1; i <= value; i++) {
      final fSlice = slice.round();
      if (fSlice > 0 && fSlice < MAX_SLICE) breaks.add(fSlice);
      slice += perSlice;
    }
    return breaks;
  }

  List<DropdownMenuItem<Object?>> _getBreakDownItems() {
    final l10n = AppLocalizations.of(context)!;

    final breakDownItems =  _loadedBreakDowns.map((BreakDown breakDown) {
      return DropdownMenuItem(
        value: breakDown,
        child: breakDown.id == _pinnedBreakDownId
            ? Row(children: [
          Icon(Icons.push_pin, color: _isRunning() ? Colors.grey : null,),
          Text(breakDown.getPresetName(context))
        ])
            : Text(breakDown.getPresetName(context)),
      );
    }).cast<DropdownMenuItem<Object?>>().toList();

    breakDownItems.insert(0, DropdownMenuItem<Object?>(
          value: _BUILD_BREAKDOWN_ITEM,
          child: Text(l10n.splitBreaks + " ...")));

    return breakDownItems;
  }

  double getTimerModeHeight() {
    final deviceHeight = MediaQuery.of(context).size.height;
    return deviceHeight >= 750 ? 8 : 0;
  }

  bool _isTopOrBottomSlice(int slice) => slice >= 50 || slice <=10 || (slice >= 20 && slice <=40);

  double _calcPreRunningRatio() {
    final start = _preStartedAt!.millisecondsSinceEpoch;

    final num = DateTime.now().millisecondsSinceEpoch - start;
    final den = _preFinishedAt!.millisecondsSinceEpoch - start;

    return num / den;
  }


}
