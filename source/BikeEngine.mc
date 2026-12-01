import Toybox.Lang;

// Alert codes returned by BikeEngine.tick(). At most one per tick.
const ALERT_NONE = 0;
const ALERT_SPIN = 1;   // cadence under target
const ALERT_EASY = 2;   // heart rate over the ceiling
const ALERT_COUNT = 3;

// Pure coaching logic: no sensors, no sounds. The data field feeds it one
// sample per second; the unit tests feed it scripted rides.
class BikeEngine {

    const WARMUP = 180;      // s with no alerts at the start
    const STOPPED = 30;      // rpm; below this you're stopped or coasting
    const CAD_GRACE = 15;    // s under target before SPIN
    const HR_GRACE = 20;     // s over ceiling before EASY
    const REPEAT = 60;       // s between repeats of the same alert

    var cadTarget as Number = 80;
    var hrCeiling as Number = 132;

    private var _cadLow as Number = 0;
    private var _lastSpin as Number = -100000;
    private var _hrOver as Number = 0;
    private var _lastEasy as Number = -100000;

    function reset() as Void {
        _cadLow = 0;
        _lastSpin = -100000;
        _hrOver = 0;
        _lastEasy = -100000;
    }

    // One sample per second. t = timer seconds, hr in bpm, cadence in rpm.
    function tick(t as Number, hr as Number?, cadence as Number?) as Number {
        if (t < WARMUP) {
            return ALERT_NONE;
        }
        var alert = ALERT_NONE;

        // Heart rate first: too hard matters more than spinning slowly.
        _hrOver = (hr != null && hr > hrCeiling) ? _hrOver + 1 : 0;
        if (_hrOver >= HR_GRACE && t - _lastEasy >= REPEAT) {
            _lastEasy = t;
            alert = ALERT_EASY;
        }

        var low = cadence != null && cadence >= STOPPED && cadence < cadTarget;
        _cadLow = low ? _cadLow + 1 : 0;
        if (alert == ALERT_NONE && _cadLow >= CAD_GRACE && t - _lastSpin >= REPEAT) {
            _lastSpin = t;
            alert = ALERT_SPIN;
        }
        return alert;
    }
}

// Weekly cadence target: start + step per full week since the first ride, capped.
function weeklyTarget(start as Number, step as Number, cap as Number, weeks as Number) as Number {
    var t = start + step * weeks;
    return (t > cap) ? cap : t;
}
