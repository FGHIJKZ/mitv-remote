enum IrAction {
  power,
  volumeUp,
  volumeDown,
  dpadUp,
  dpadDown,
  dpadLeft,
  dpadRight,
  ok,
  back,
  home,
  menu,
}

class IrPattern {
  const IrPattern({required this.frequencyHz, required this.timingsUs});
  final int frequencyHz;
  final List<int> timingsUs;
}

/// Verified 38 kHz Xiaomi TV IR pulse timings (derived from Flipper-IRDB Xiaomi_TV.ir).
abstract final class IrPatterns {
  static const int _xiaomiFreq = 38000;

  static List<int> _repeatFrame(List<int> frame, {int repeats = 3}) {
    final out = <int>[];
    for (var i = 0; i < repeats; i++) {
      out.addAll(frame);
    }
    return out;
  }

  // Xiaomi 2-bit symbol encoding: header 987/608, 11 mark(587)+space pairs, ending in frame gap.
  static const Map<IrAction, List<int>> _xiaomiFrames = {
    IrAction.power: [
      985, 605, 587, 589, 587, 1470, 587, 1472, 586, 589, 587, 1471,
      586, 589, 586, 1470, 587, 589, 586, 1472, 586, 1472, 585, 10765,
    ],
    IrAction.home: [
      987, 605, 587, 1177, 587, 587, 588, 883, 587, 1177, 586, 589,
      587, 589, 587, 1470, 587, 883, 587, 589, 587, 1471, 586, 12529,
    ],
    IrAction.menu: [
      987, 606, 586, 1176, 588, 589, 586, 883, 586, 1177, 587, 589,
      587, 589, 587, 883, 586, 588, 587, 1176, 588, 1177, 586, 13117,
    ],
    IrAction.ok: [
      987, 606, 586, 1178, 586, 589, 586, 882, 587, 1176, 588, 589,
      586, 589, 587, 1472, 585, 883, 587, 589, 586, 1471, 586, 12529,
    ],
    IrAction.dpadUp: [
      987, 605, 587, 1177, 587, 588, 587, 882, 587, 1176, 588, 588,
      587, 588, 587, 882, 587, 883, 587, 1177, 586, 1470, 587, 13998,
    ],
    IrAction.dpadDown: [
      988, 606, 586, 1177, 587, 587, 588, 884, 585, 1176, 588, 589,
      586, 588, 587, 883, 586, 1178, 586, 1176, 588, 589, 586, 13116,
    ],
    IrAction.dpadLeft: [
      986, 604, 588, 1177, 587, 589, 586, 883, 586, 1178, 586, 590,
      586, 590, 586, 1177, 587, 1471, 586, 883, 587, 883, 586, 12528,
    ],
    IrAction.dpadRight: [
      989, 605, 587, 1176, 587, 588, 588, 883, 586, 1176, 588, 589,
      587, 589, 587, 1471, 586, 588, 587, 589, 587, 1176, 587, 13117,
    ],
    IrAction.back: [
      987, 606, 586, 1177, 587, 589, 586, 882, 587, 1176, 587, 588,
      588, 589, 587, 882, 587, 1471, 587, 1177, 586, 882, 587, 12528,
    ],
    IrAction.volumeUp: [
      988, 605, 587, 1176, 588, 589, 586, 882, 587, 1178, 585, 588,
      588, 589, 587, 1470, 587, 1175, 589, 588, 587, 590, 586, 13118,
    ],
    IrAction.volumeDown: [
      990, 603, 589, 1175, 589, 587, 588, 882, 587, 1175, 588, 588,
      588, 589, 586, 1470, 587, 1471, 587, 588, 588, 881, 588, 12528,
    ],
  };

  static IrPattern xiaomiTv(IrAction action) {
    final frame = _xiaomiFrames[action]!;
    return IrPattern(
      frequencyHz: _xiaomiFreq,
      timingsUs: _repeatFrame(frame, repeats: action == IrAction.power ? 4 : 3),
    );
  }
}
